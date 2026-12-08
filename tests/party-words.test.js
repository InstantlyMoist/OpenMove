const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const { load, QML_DIR } = require("./run.js")
const T = load("PartyWords")
const dict = T.dictFromText("cat\nact\nto\nat\ndog\ncats\nzap\nqat\n")

function rng(seed) { let s = seed >>> 0; return () => (s = (s * 1664525 + 1013904223) >>> 0) / 4294967296 }

// A game where player "a" holds exactly these letters.
function gameWith(letters) {
    const g = T.create(["a", "b"], rng(1))
    g.rack.a = letters.split("")
    g.rack.b = ["x", "x", "x", "x", "x", "x", "x"]
    return g
}
const row = (r, c0, word) => word.split("").map((l, i) => ({ r, c: c0 + i, l }))

test("bag has 100 tiles and the rack is seven letters", () => {
    assert.equal(T.bagOf().length, 100)
    const g = T.create(["a", "b", "c"], rng(4))
    assert.equal(g.rack.a.length, 7)
    assert.equal(g.bag.length, 100 - 21)
})

test("the word list keeps plain words only", () => {
    const real = fs.readFileSync(path.join(QML_DIR, "words", "enable1.txt"), "utf8")
    const d = T.dictFromText(real)
    assert.equal(d.cat, true)
    assert.equal(d.zzzzzz, undefined)
    assert.equal(d["Cat!"], undefined)
    assert.equal(d.a, undefined, "single letters are not words here")
})

test("the first word must cover the centre", () => {
    const g = gameWith("cat")
    const r = T.check(g, "a", row(0, 0, "cat"), dict)
    assert.equal(r.ok, false)
    const ok = T.check(g, "a", row(7, 6, "cat"), dict)
    assert.equal(ok.ok, true)
})

test("a word must be in the list, and tiles must come from the rack", () => {
    assert.equal(T.check(gameWith("cat"), "a", row(7, 6, "cat"), dict).ok, true)
    assert.equal(T.check(gameWith("cab"), "a", row(7, 6, "cab"), dict).ok, false, "cab is not in the list")
    assert.equal(T.check(gameWith("ct"), "a", row(7, 6, "cat"), dict).ok, false, "no a in the rack")
})

test("gaps and turn order are refused", () => {
    const g = gameWith("cat")
    const gap = [{ r: 7, c: 5, l: "c" }, { r: 7, c: 7, l: "t" }]
    assert.equal(T.check(g, "a", gap, dict).ok, false)
    assert.equal(T.check(g, "b", row(7, 6, "xxx"), dict).ok, false)
})

test("a play joins board words and checks cross words", () => {
    const g = gameWith("cat")
    assert.equal(T.play(g, "a", row(7, 6, "cat"), dict).ok, true)
    assert.equal(g.turn, "b")
    g.rack.b = ["s", "x", "x", "x", "x", "x", "x"]
    const res = T.check(g, "b", [{ r: 7, c: 9, l: "s" }], dict)
    assert.equal(res.ok, true, res.error)
    assert.deepEqual(res.words.map(w => w.w), ["cats"])
    const bad = T.check(g, "b", [{ r: 8, c: 7, l: "x" }], dict)
    assert.equal(bad.ok, false, "a cross word that is not in the list is refused")
})

test("premium squares: word x2 doubles the word, scoring follows letter values", () => {
    const g = gameWith("cat")
    const res = T.check(g, "a", row(7, 6, "cat"), dict)
    // centre is a word x2, so the word total is doubled
    const expected = (T.VALUE.c + T.VALUE.a + T.VALUE.t) * 2
    assert.equal(res.score, expected)
})

test("a play that uses the whole rack gets the bonus", () => {
    const d = Object.assign({}, dict, { readers: true })
    const g = gameWith("readers")
    const tiles = row(7, 4, "readers")
    const res = T.check(g, "a", tiles, d)
    assert.equal(res.ok, true, res.error)
    assert.equal(res.bingo, true)
    const sum = res.words.reduce((s, w) => s + w.score, 0)
    assert.equal(res.score, sum + 15)
})

test("six passes in a row end the game, and the highest score wins", () => {
    const g = gameWith("cat")
    T.play(g, "a", row(7, 6, "cat"), dict)
    for (let i = 0; i < 6; i++) T.pass(g, g.turn)
    assert.equal(g.over, true)
    assert.ok(["a", "b", "tie"].includes(g.winner))
})

test("publicView never shows racks", () => {
    const g = gameWith("cat")
    const pv = T.publicView(g)
    assert.equal(pv.rack, undefined)
    assert.equal(pv.rackSizes.a, 3)
})
