const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const HP = load("HandwritingPractice")
const DATA = load("HandwritingPracticeData")
HP.useData(DATA)

// Writes a model the way a child might: the same strokes, jittered, scaled, shifted and resampled.
function wobble(strokes, amt, scale, dx, dy, seed) {
    let s = seed
    const r = () => (s = (s * 16807) % 2147483647) / 2147483647 - 0.5
    return strokes.map(st => st.map(([x, y]) => [x * scale + dx + r() * amt, y * scale + dy + r() * amt]))
}
const model = (mode, id) => HP.itemFor(mode, id).strokes

test("every mode has the right number of characters", () => {
    assert.equal(HP.items("lower").length, 26)
    assert.equal(HP.items("upper").length, 26)
    assert.equal(HP.items("digits").length, 10)
    assert.equal(HP.items("hiragana").length, 46)
    assert.equal(HP.items("katakana").length, 46)
    assert.equal(HP.items("cursive").length, DATA.CURSIVE_PAIRS.length)
    assert.equal(HP.items("calligraphy").length, 26)
})

test("every model glyph is valid: strokes with points, all inside the box with a small margin", () => {
    for (const m of HP.MODES) {
        for (const it of HP.items(m.id)) {
            assert.ok(it.strokes.length >= 1, `${m.id} ${it.id} has no strokes`)
            for (const st of it.strokes) {
                assert.ok(st.length >= 2, `${m.id} ${it.id} has a stroke with fewer than 2 points`)
                for (const [x, y] of st) {
                    assert.ok(Number.isFinite(x) && Number.isFinite(y), `${m.id} ${it.id} non-finite point`)
                    assert.ok(x > -0.3 && x < 1.3, `${m.id} ${it.id} x ${x} outside box`)
                    assert.ok(y > -0.1 && y <= 1.3, `${m.id} ${it.id} y ${y} outside box`)
                }
            }
        }
    }
})

test("kana and letters have the stroke counts of the usual school order", () => {
    assert.equal(HP.itemFor("lower", "t").strokes.length, 2)
    assert.equal(HP.itemFor("upper", "E").strokes.length, 2)
    assert.equal(HP.itemFor("lower", "i").strokes.length, 2)
    assert.equal(DATA.HIRAGANA["く"].length, 1)
    assert.equal(DATA.KATAKANA["ノ"].length, 1)
    assert.equal(DATA.KATAKANA["ン"].length, 1)
    assert.equal(DATA.HIRAGANA["ん"].length, 2)
})

test("a copy of the model scores very high", () => {
    for (const [mode, id] of [["lower", "a"], ["lower", "g"], ["upper", "R"], ["digits", "3"], ["hiragana", "き"], ["katakana", "ケ"], ["cursive", "ai"]]) {
        const it = HP.itemFor(mode, id)
        const r = HP.score(wobble(it.strokes, 0.005, 1, 0, 0, 7), it.strokes, it.maxY)
        assert.ok(r.score >= 85, `${mode} ${id} copy scored ${r.score}`)
        assert.equal(r.stars, 3)
    }
})

test("a shaky but roughly right attempt still gets a fair score", () => {
    const it = HP.itemFor("lower", "o")
    const r = HP.score(wobble(it.strokes, 0.03, 0.9, 0.05, 0.03, 11), it.strokes, it.maxY)
    assert.ok(r.score >= 65, `shaky o scored ${r.score}`)
})

test("a different letter scores lower than the right one", () => {
    const o = HP.itemFor("lower", "o")
    const c = HP.itemFor("lower", "c")
    const right = HP.score(wobble(o.strokes, 0.01, 1, 0, 0, 3), o.strokes, o.maxY)
    const wrong = HP.score(wobble(c.strokes, 0.01, 1, 0, 0, 3), o.strokes, o.maxY)
    assert.ok(right.parts.shape > wrong.parts.shape + 0.2, `shape ${right.parts.shape} vs ${wrong.parts.shape}`)
    assert.ok(right.score > wrong.score)
})

test("stroke count is penalised", () => {
    const h = model("upper", "H")
    const one = [h.flat()]
    assert.equal(HP.countScore(2, 2), 1)
    assert.ok(HP.countScore(4, 2) < HP.countScore(3, 2))
    assert.equal(HP.score(one, h, 1.04).userStrokes, 1)
    assert.ok(HP.score(one, h, 1.04).tips.some(t => t.includes("strokes")))
})

test("reversed strokes lower the direction score", () => {
    const l = model("upper", "L")
    const good = HP.directionScore(l, l)
    const back = HP.directionScore(l.map(st => st.slice().reverse()), l)
    assert.equal(good, 1)
    assert.ok(back < 0.6, `reversed direction ${back}`)
    const o = model("lower", "o")
    const ccw = o.map(st => st.slice().reverse())
    assert.equal(HP.directionScore(o, o), 1)
    assert.equal(HP.directionScore(ccw, o), 0)
})

test("size is scored in box units", () => {
    const it = HP.itemFor("upper", "O")
    assert.equal(HP.sizeScore(it.strokes, it.strokes), 1)
    const tiny = wobble(it.strokes, 0, 0.2, 0.4, 0.4, 1)
    assert.ok(HP.sizeScore(tiny, it.strokes) < 0.3)
    const big = wobble(it.strokes, 0, 1.2, -0.1, -0.1, 1)
    assert.equal(HP.sizeScore(big, it.strokes), 1)
})

test("lines: ink far above or below the lines is penalised", () => {
    const it = HP.itemFor("upper", "I")
    assert.equal(HP.linesScore(it.strokes, 1.04), 1)
    const off = [[[0.1, -0.6], [0.2, 1.5]]]
    assert.ok(HP.linesScore(off, 1.04) < 0.5)
})

test("slant: calligraphy model leans right and a straight attempt is told to lean", () => {
    const cal = HP.itemFor("calligraphy", "l")
    const slant = HP.slantOf(cal.strokes)
    assert.ok(slant > 10 && slant < 20, `calligraphy slant ${slant}`)
    const upright = HP.itemFor("lower", "l")
    const r = HP.score(upright.strokes, cal.strokes, cal.maxY)
    assert.ok(r.parts.slant < 0.6)
    assert.ok(r.tips.some(t => /lean/i.test(t)))
})

test("stars and the score thresholds", () => {
    assert.equal(HP.starsOf(0), 0)
    assert.equal(HP.starsOf(40), 1)
    assert.equal(HP.starsOf(65), 2)
    assert.equal(HP.starsOf(85), 3)
    assert.equal(HP.starsOf(100), 3)
})

test("empty attempt scores zero with a clear tip", () => {
    const it = HP.itemFor("lower", "a")
    const r = HP.score([], it.strokes, it.maxY)
    assert.equal(r.score, 0)
    assert.equal(r.tips[0], "Write the character in the box first.")
})

test("cursive pairs join two letters into one connected stroke", () => {
    const j = HP.joinPair("a", "i")
    const la = DATA.LOWER.a.length, li = DATA.LOWER.i.length
    assert.equal(j.length, la + li - 1)
    const left = j.flat().filter(p => p[0] <= 0.5).length, right = j.flat().filter(p => p[0] >= 0.5).length
    assert.ok(left > 0 && right > 0)
})

test("calligraphy is the lowercase set with a 15 degree shear", () => {
    const plain = HP.itemFor("lower", "l").strokes[0]
    const slanted = HP.itemFor("calligraphy", "l").strokes[0]
    assert.ok(slanted[0][0] > plain[0][0], "top of the stroke should move right")
    assert.ok(Math.abs(slanted[0][0] - plain[0][0] - 0.5 * Math.tan(15 * Math.PI / 180)) < 1e-9)
})

test("progress: records best and tries, flags weak characters, cycles through them", () => {
    let p = HP.emptyProgress()
    p = HP.recordAttempt(p, "lower:a", 40)
    p = HP.recordAttempt(p, "lower:a", 90)
    p = HP.recordAttempt(p, "lower:a", 50)
    assert.equal(HP.bestOf(p, "lower:a"), 90)
    assert.equal(p.chars["lower:a"].tries, 3)
    assert.equal(HP.isWeak(p, "lower:a"), false)
    p = HP.recordAttempt(p, "lower:b", 30)
    p = HP.recordAttempt(p, "lower:c", 10)
    const keys = ["lower:a", "lower:b", "lower:c", "lower:d"]
    assert.equal(HP.isWeak(p, "lower:d"), false, "untried is not weak")
    assert.equal(HP.nextWeak(p, keys, "lower:b"), "lower:c")
    assert.equal(HP.nextWeak(p, keys, "lower:c"), "lower:b")
    assert.deepEqual(HP.summary(p, keys), { total: 4, tried: 3, done: 1, weak: 2 })
    assert.equal(HP.nextWeak(HP.emptyProgress(), keys, "lower:a"), null)
})

test("progress survives a round trip through text and tolerates bad text", () => {
    const p = HP.recordAttempt(HP.emptyProgress(), "digits:7", 77)
    const back = HP.parseProgress(JSON.stringify(p))
    assert.equal(HP.bestOf(back, "digits:7"), 77)
    assert.deepEqual(HP.parseProgress("not json").chars, {})
    assert.deepEqual(HP.parseProgress("").chars, {})
})
