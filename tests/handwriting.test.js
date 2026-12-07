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

test("recognize: accuracy on varied handwriting is at least 85% (fixed seed)", () => {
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
    assert.ok(accuracy >= 0.85, `accuracy ${(100 * accuracy).toFixed(1)}% (${ok}/${total})`)
})
