const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const R = load("Resume")

test("parse never throws and only returns objects", () => {
    assert.equal(R.parse(""), null); assert.equal(R.parse(undefined), null); assert.equal(R.parse("{bad"), null)
    assert.equal(R.parse("[1,2]"), null); assert.equal(R.parse("5"), null)
    assert.deepEqual(R.parse('{"a":1}'), { a: 1 })
})
test("check validates field types", () => {
    const spec = { hands: "array", turn: "number", msg: "string", over: "boolean", opts: "object" }
    const ok = { hands: [[]], turn: 0, msg: "", over: false, opts: {} }
    assert.ok(R.check(ok, spec))
    assert.ok(!R.check(null, spec))
    assert.ok(!R.check({ ...ok, hands: {} }, spec))
    assert.ok(!R.check({ ...ok, turn: "0" }, spec))
    assert.ok(!R.check({ ...ok, opts: [] }, spec))
    const miss = { ...ok }; delete miss.over
    assert.ok(!R.check(miss, spec))
    assert.ok(!R.check({ ...ok, msg: null }, spec))
})
test("clone detaches objects", () => {
    const a = { x: [{ r: 1, s: 2 }] }, b = R.clone(a)
    assert.deepEqual(a, b); b.x[0].r = 9; assert.equal(a.x[0].r, 1)
})
