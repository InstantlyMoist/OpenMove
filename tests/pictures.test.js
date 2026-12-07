const test = require("node:test")
const assert = require("node:assert")
const { load } = require("./run.js")
const P = load("Pictures")

test("one picture: the chosen one, or the newest when it is gone", () => {
  assert.strictEqual(P.choose("picture", ["a.jpg", "b.png"], "b.png", ""), "b.png")
  assert.strictEqual(P.choose("picture", ["a.jpg", "b.png"], "gone.jpg", ""), "a.jpg")
  assert.strictEqual(P.choose("picture", [], "b.png", ""), "")
  assert.strictEqual(P.choose("picture", undefined, "b.png", ""), "")
})

test("pictures: a different one each time, wrapping round", () => {
  const l = ["a.jpg", "b.jpg", "c.jpg"]
  let last = "", seen = []
  for (let i = 0; i < 4; i++) { last = P.choose("pictures", l, "", last); seen.push(last) }
  assert.deepStrictEqual(seen, ["a.jpg", "b.jpg", "c.jpg", "a.jpg"])
  assert.strictEqual(P.next(l, "deleted.jpg"), "a.jpg")
  assert.strictEqual(P.next(["only.jpg"], "only.jpg"), "only.jpg")
})

test("picker pages", () => {
  assert.strictEqual(P.pageCount(0, 8), 1)
  assert.strictEqual(P.pageCount(8, 8), 1)
  assert.strictEqual(P.pageCount(9, 8), 2)
  const l = Array.from({ length: 10 }, (_, i) => "p" + i + ".jpg")
  assert.deepStrictEqual(P.pageOf(l, 1, 8), ["p8.jpg", "p9.jpg"])
  assert.deepStrictEqual(P.pageOf(l, 5, 8), ["p8.jpg", "p9.jpg"])
  assert.deepStrictEqual(P.pageOf([], 0, 8), [])
})
