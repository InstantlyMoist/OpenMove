const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const HW = load("Handwriting")

// Synthetic variations of the templates, as in rmshell/tools/hw_test.js: jitter, rotation, scale, shear and
// resampling density. Seeded so the accuracy check is repeatable.
function makeRng(seed) {
    let s = seed >>> 0
    const rnd = () => (s = (s * 1664525 + 1013904223) >>> 0) / 4294967296
    const gauss = () => Math.sqrt(-2 * Math.log(rnd() + 1e-12)) * Math.cos(2 * Math.PI * rnd())
    return { rnd, gauss }
}

function densify(st, step) {
    const out = []
    for (let i = 1; i < st.length; i++) {
        const a = st[i - 1], b = st[i], d = Math.hypot(b[0] - a[0], b[1] - a[1]), n = Math.max(1, Math.round(d / step))
        for (let k = 0; k < n; k++) out.push([a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n])
    }
    out.push(st[st.length - 1])
    return out
}

function vary(rng, strokes, noise, rot, scl, shear) {
    const { rnd, gauss } = rng
    const th = (rnd() * 2 - 1) * rot * Math.PI / 180, sx = 1 + (rnd() * 2 - 1) * scl, sy = 1 + (rnd() * 2 - 1) * scl
    const sh = (rnd() * 2 - 1) * shear, S = 300, ox = 200 + rnd() * 100, oy = 100 + rnd() * 100, step = 0.03 + rnd() * 0.05
    return strokes.map(st => densify(st, step).map(([x, y]) => {
        x += gauss() * noise; y += gauss() * noise
        x = (x - 0.3) * sx + (y - 0.5) * sh; y = (y - 0.5) * sy
        const c = Math.cos(th), s = Math.sin(th)
        return { x: ox + S * (x * c - y * s), y: oy + S * (x * s + y * c) }
    }))
}

test("recognize: nothing drawn gives an empty result", () => {
    assert.equal(HW.recognize([], 800, false).ch, "")
    assert.equal(HW.recognize([[]], 800, false).ch, "")
})

test("recognize: a long horizontal swipe is a space, a leftward swipe is backspace", () => {
    assert.equal(HW.recognize([[{ x: 100, y: 500 }, { x: 900, y: 505 }]], 800, false).ch, " ")
    assert.equal(HW.recognize([[{ x: 900, y: 500 }, { x: 100, y: 505 }]], 800, false).ch, "\b")
})

test("recognize: a tap is a full stop", () => {
    assert.equal(HW.recognize([[{ x: 400, y: 400 }, { x: 400, y: 401 }]], 800, false).ch, ".")
})

test("recognize: the clean template of each character is recognised", () => {
    const seen = new Set()
    for (const [ch, strokes] of HW.DEFS) {
        if (seen.has(ch)) continue
        seen.add(ch)
        const cloud = strokes.map(st => st.map(([x, y]) => ({ x: 200 + x * 400, y: 150 + y * 400 })))
        const got = HW.recognize(cloud, 800, ch >= "0" && ch <= "9").ch
        assert.equal(got, ch, `template ${ch} recognised as "${got}"`)
    }
})

test("recognize: accuracy on varied handwriting is at least 93% (fixed seed)", () => {
    const rng = makeRng(1)
    const trialsPerTemplate = 3
    let ok = 0, total = 0
    for (const [ch, strokes] of HW.DEFS) {
        const digits = ch >= "0" && ch <= "9"
        for (let t = 0; t < trialsPerTemplate; t++) {
            const got = HW.recognize(vary(rng, strokes, 0.02, 15, 0.2, 0.15), 800, digits).ch
            total++
            if (got === ch) ok++
        }
    }
    const accuracy = ok / total
    assert.ok(accuracy >= 0.93, `accuracy ${(100 * accuracy).toFixed(1)}% (${ok}/${total})`)
})

// ── context constraints, personal templates, corrections (pure functions) ──
const penSrc = require("node:fs").readFileSync(require("node:path").join(__dirname, "..", "rmshell", "qml", "SudokuPen.js"), "utf8")
    .replace(/^\.pragma.*$/m, "").replace(/^\.import.*$/m, "")
const Pen = new Function("HW", penSrc + "; return { legalDigits: legalDigits, track: track, classify: classify, settleDelay: settleDelay }")(HW)

test("pick: allowed set chooses the best legal candidate among the top ones", () => {
    const ranked = [{ ch: "7", d: 0.05 }, { ch: "1", d: 0.07 }, { ch: "4", d: 0.2 }]
    assert.equal(HW.pick(ranked, {}).ch, "7")
    assert.equal(HW.pick(ranked, { allowed: "1234" }).ch, "1")
    assert.equal(HW.pick(ranked, { allowed: "7" }).ch, "7")
})

test("pick: falls back to the raw best when no top candidate is legal", () => {
    const ranked = [{ ch: "7", d: 0.05 }, { ch: "1", d: 0.07 }, { ch: "4", d: 0.09 }, { ch: "9", d: 0.1 }, { ch: "2", d: 0.11 }]
    assert.equal(HW.pick(ranked, { allowed: "2" }).ch, "7")
    assert.equal(HW.pick(ranked, { allowed: "" }).ch, "7")
    assert.equal(HW.pick([{ ch: "7", d: 0.05 }, { ch: "1", d: 0.4 }], { allowed: "1" }).ch, "7")   // legal one is far worse
})

test("pick: priors bias close calls", () => {
    const ranked = [{ ch: "7", d: 0.05 }, { ch: "1", d: 0.06 }]
    assert.equal(HW.pick(ranked, { priors: { "1": 3 } }).ch, "1")
})

test("legalDigits: excludes row, column and box", () => {
    const b = new Array(81).fill(0)
    b[0] = 1; b[4] = 2; b[9 * 3] = 3; b[10] = 4      // row 0, row 0, column 0, box 0
    assert.equal(Pen.legalDigits(b, 1), "356789")
    assert.equal(Pen.legalDigits(b, 44), "123456789")
})

test("constraints never hurt sloppy 7s when 7 is legal", () => {
    const rng = makeRng(5), seven = HW.DEFS.find(d => d[0] === "7")[1]
    let plain = 0, ctx = 0
    for (let i = 0; i < 60; i++) {
        const st = vary(rng, seven, 0.05, 25, 0.3, 0.3)
        if (HW.recognize(st, 800, true).ch === "7") plain++
        if (HW.recognize(st, 800, true, { allowed: "2357" }).ch === "7") ctx++
    }
    assert.ok(ctx >= plain, `with constraint ${ctx} vs without ${plain}`)
})

test("learnSample: stores normalised clouds, caps per character, forget removes", () => {
    const seven = HW.DEFS.find(d => d[0] === "7")[1].map(st => st.map(([x, y]) => ({ x: x * 100, y: y * 100 })))
    let store = {}
    for (let i = 0; i < 14; i++) store = HW.learnSample(store, "7", seven)
    assert.equal(HW.sampleCount(store, "7"), HW.PERSONAL_CAP)
    assert.equal(store["7"][0].length, 64)
    assert.equal(HW.sampleCount(HW.learnSample(store, "1", seven), "1"), 1)
    assert.equal(HW.sampleCount(store, "1"), 0)                 // pure: input untouched
    assert.deepEqual(HW.forgetChars(store, ["7"]), {})
})

test("personal templates win: a weird shape taught as a 5 is recognised as a 5", () => {
    const weird = [[{ x: 0, y: 0 }, { x: 60, y: 10 }, { x: 70, y: 100 }, { x: 10, y: 90 }, { x: 5, y: 40 }, { x: 40, y: 50 }]]
    HW.setPersonal(HW.learnSample(HW.learnSample({}, "5", weird), "5", weird))
    try { assert.equal(HW.recognize(weird, 800, true).ch, "5") } finally { HW.setPersonal({}) }
})

test("track: deleting then entering another digit within 10 s teaches the original strokes", () => {
    const strokes = [[{ x: 1, y: 1 }]]
    let t = Pen.track(null, { type: "pen", cell: 5, v: 1, t: 1000, strokes })
    assert.equal(t.learn, null)
    t = Pen.track(t.state, { type: "set", cell: 5, v: 0, t: 3000 })
    assert.equal(t.learn, null)
    t = Pen.track(t.state, { type: "set", cell: 5, v: 7, t: 6000 })
    assert.deepEqual(t.learn, { v: 7, strokes })
    assert.equal(t.state, null)
})

test("track: overwrite teaches; same digit, other cell or too late does not", () => {
    const strokes = [[{ x: 1, y: 1 }]]
    const s0 = Pen.track(null, { type: "pen", cell: 5, v: 1, t: 0, strokes }).state
    assert.equal(Pen.track(s0, { type: "set", cell: 5, v: 1, t: 1000 }).learn, null)
    assert.equal(Pen.track(s0, { type: "set", cell: 6, v: 4, t: 1000 }).learn, null)
    assert.equal(Pen.track(s0, { type: "set", cell: 5, v: 4, t: 11000 }).learn, null)
    assert.equal(Pen.track(s0, { type: "set", cell: 5, v: 4, t: 9000 }).learn.v, 4)
    const again = Pen.track(s0, { type: "pen", cell: 5, v: 4, t: 2000, strokes: [[{ x: 2, y: 2 }]] })
    assert.equal(again.learn.v, 4)
    assert.equal(again.state.v, 4)
})

test("settleDelay: 4 and 5 wait for a possible second stroke, a clear one-stroke 1 or 3 is immediate", () => {
    const def = ch => HW.DEFS.find(d => d[0] === ch)[1].map(st => st.map(([x, y]) => ({ x: 10 + x * 60, y: 10 + y * 60 })))
    assert.ok(Pen.settleDelay(def("4"), 94) > 0)
    assert.ok(Pen.settleDelay(def("5"), 94) > 0)
    assert.equal(Pen.settleDelay(def("3"), 94), 0)
    assert.equal(Pen.settleDelay(def("1"), 94), 0)
})

test("an X (two crossing diagonals, any order, steep or overshooting) clears; its first stroke waits for the second", () => {
    const line = (x0, y0, x1, y1) => Array.from({ length: 8 }, (_, i) => ({ x: x0 + (x1 - x0) * i / 7, y: y0 + (y1 - y0) * i / 7 }))
    for (const [a, b] of [[line(20, 20, 74, 74), line(74, 20, 20, 74)], [line(35, 10, 60, 85), line(65, 10, 30, 85)], [line(10, 10, 84, 84), line(80, 6, 14, 90)]]) {
        assert.equal(Pen.classify([a, b], 94, { allowed: "1234" }).kind, "clear")
        assert.equal(Pen.classify([b, a], 94, { allowed: "1234" }).kind, "clear")
        assert.ok(Pen.settleDelay([a], 94, { allowed: "1234" }) >= 350)
    }
    assert.notEqual(Pen.classify([line(47, 10, 47, 84), line(20, 47, 74, 47)], 94, {}).kind, "clear")   // a plus is not an X
})
