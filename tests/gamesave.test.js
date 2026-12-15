const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const G = load("GameSave")

test("parse accepts good objects and rejects empty, broken and rejected data", () => {
    assert.deepEqual(G.parse('{"a":1}'), { a: 1 })
    assert.equal(G.parse(""), null)
    assert.equal(G.parse(undefined), null)
    assert.equal(G.parse("{oops"), null)
    assert.equal(G.parse("[1,2]"), null)
    assert.equal(G.parse("5"), null)
    assert.equal(G.parse('{"n":5}', o => o.n === 4), null)
    assert.deepEqual(G.parse('{"n":4}', o => o.n === 4), { n: 4 })
    assert.equal(G.parse('{"n":4}', o => o.x.y), null)         // a throwing check counts as rejected
})

test("isArr and isInt check shapes", () => {
    assert.ok(G.isArr([1, 2], 2)); assert.ok(!G.isArr([1], 2)); assert.ok(!G.isArr("ab", 2)); assert.ok(G.isArr([]))
    assert.ok(G.isInt(3, 0, 5)); assert.ok(!G.isInt(6, 0, 5)); assert.ok(!G.isInt(1.5, 0, 5)); assert.ok(!G.isInt("1", 0, 5))
})

test("timer helpers round trip", () => {
    const now = 1000000
    assert.equal(G.elapsedSec(now, G.startFor(now, 95)), 95)
    assert.equal(G.elapsedSec(now, now + 5000), 0)
    assert.equal(G.startFor(now, "x"), now)
})
