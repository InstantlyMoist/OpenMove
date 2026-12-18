const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const C = load("CountdownsLib")
const D = (y, m, d) => new Date(y, m - 1, d)
const empty = { custom: [], hidden: [] }

test("parse drops junk, keeps valid entries and fixes ids", () => {
  assert.deepEqual(C.parse(""), empty)
  assert.deepEqual(C.parse("nope"), empty)
  assert.deepEqual(C.parse("[1]"), empty)
  const p = C.parse(JSON.stringify({ custom: [
    { id: 1, name: " Mum ", m: 4, d: 3, yearly: true },
    { id: 1, name: "Trip", m: 6, d: 10, y: 2027 },
    { id: 5, name: "", m: 1, d: 1, y: 2027 },
    { id: 6, name: "Bad month", m: 12, d: 1, yearly: true },
    { id: 7, name: "Bad day", m: 1, d: 30, yearly: true },
    { id: 8, name: "Feb 29 2027", m: 1, d: 29, y: 2027 },
    { id: 9, name: "Leap", m: 1, d: 29, yearly: true }, 7, null], hidden: ["Winter", "Winter", 4] }))
  assert.deepEqual(p.custom.map(c => c.name), ["Mum", "Trip", "Leap"])
  assert.equal(new Set(p.custom.map(c => c.id)).size, 3)
  assert.equal(p.custom[0].y, 0)
  assert.deepEqual(p.hidden, ["Winter"])
})
test("yearly: this year, rolls to next year after the day, today counts as 0", () => {
  const e = { m: 11, d: 20, y: 0, yearly: true }
  assert.deepEqual(C.occurrence(e, D(2026, 12, 18)), D(2026, 12, 20))
  assert.deepEqual(C.occurrence(e, D(2026, 12, 20)), D(2026, 12, 20))
  assert.deepEqual(C.occurrence(e, D(2026, 12, 21)), D(2027, 12, 20))
  assert.equal(C.daysBetween(D(2026, 12, 21), C.occurrence(e, D(2026, 12, 21))), 364)
})
test("leap-day birthday falls on Feb 28 in common years, Feb 29 in leap years", () => {
  const e = { m: 1, d: 29, y: 0, yearly: true }
  assert.deepEqual(C.occurrence(e, D(2026, 3, 1)), D(2027, 2, 28))
  assert.deepEqual(C.occurrence(e, D(2027, 3, 1)), D(2028, 2, 29))
  assert.deepEqual(C.occurrence(e, D(2028, 2, 29)), D(2028, 2, 29))
  assert.deepEqual(C.occurrence(e, D(2028, 3, 1)), D(2029, 2, 28))
  assert.deepEqual(C.occurrence(e, D(2027, 2, 28)), D(2027, 2, 28))
})
test("daysBetween ignores DST and time of day", () => {
  assert.equal(C.daysBetween(new Date(2026, 2, 28, 23, 59), new Date(2026, 2, 30, 0, 1)), 2)
  assert.equal(C.daysBetween(D(2026, 10, 24), D(2026, 10, 26)), 2)
  assert.equal(C.daysBetween(D(2026, 12, 18), D(2026, 12, 17)), -1)
})
test("add, update, remove, validation", () => {
  let d = C.add(empty, "  Anna  ", 4, 3, 0, true)
  assert.equal(d.custom[0].name, "Anna")
  assert.equal(C.add(d, " ", 4, 3, 0, true), null)
  assert.equal(C.add(d, "x", 1, 30, 0, true), null)
  assert.equal(C.add(d, "x", 1, 29, 2027, false), null)
  assert.ok(C.add(d, "x", 1, 29, 2028, false))
  d = C.add(d, "Trip", 6, 1, 2027, false)
  assert.notEqual(d.custom[0].id, d.custom[1].id)
  const u = C.update(d, d.custom[1].id, "Holiday", 7, 2, 2027, false)
  assert.equal(u.custom[1].name, "Holiday"); assert.equal(u.custom[1].m, 7); assert.equal(u.custom.length, 2)
  assert.equal(C.update(d, d.custom[1].id, "", 7, 2, 2027, false), null)
  assert.equal(C.remove(d, d.custom[0].id).custom.length, 1)
  assert.equal(d.custom.length, 2)                    // inputs are not changed
  let full = empty
  for (let i = 0; i < C.MAX; i++) full = C.add(full, "n" + i, 0, 1, 0, true)
  assert.equal(C.add(full, "more", 0, 1, 0, true), null)
})
test("build merges, hides built-ins, sorts by days, done one-offs last", () => {
  const today = D(2026, 12, 18)
  const builtins = [["Weekend", D(2026, 12, 19)], ["Christmas", D(2026, 12, 25)], ["Easter", null], ["Winter", D(2026, 12, 21)]]
  let d = C.add(empty, "Mum", 11, 24, 0, true)
  d = C.add(d, "Trip", 11, 30, 2026, false)
  d = C.add(d, "Old party", 11, 1, 2026, false)
  d = C.add(d, "Older party", 10, 1, 2026, false)
  d = C.add(d, "Dad", 11, 18, 0, true)
  let l = C.build(builtins, d, today)
  assert.deepEqual(l.map(e => e.name), ["Dad", "Weekend", "Winter", "Mum", "Christmas", "Trip", "Old party", "Older party"])
  assert.deepEqual(l.map(e => e.days), [0, 1, 3, 6, 7, 12, -17, -47])
  assert.deepEqual(l.map(e => e.done), [false, false, false, false, false, false, true, true])
  assert.equal(l[0].builtin, false); assert.equal(l[1].builtin, true)
  d = C.hide(d, "Winter"); d = C.hide(d, "Winter")
  assert.equal(d.hidden.length, 1)
  l = C.build(builtins, d, today)
  assert.ok(!l.some(e => e.key === "Winter"))
  l = C.build(builtins, C.restoreAll(d), today)
  assert.ok(l.some(e => e.key === "Winter"))
})
test("build keeps ties in input order and rolls yearly entries forward", () => {
  const today = D(2026, 12, 18)
  let d = C.add(empty, "B", 11, 19, 0, true); d = C.add(d, "A", 11, 19, 0, true); d = C.add(d, "Past bday", 11, 17, 0, true)
  const l = C.build([["Weekend", D(2026, 12, 19)]], d, today)
  assert.deepEqual(l.map(e => e.name), ["Weekend", "B", "A", "Past bday"])
  assert.equal(l[3].days, 364); assert.equal(l[3].done, false)
})
