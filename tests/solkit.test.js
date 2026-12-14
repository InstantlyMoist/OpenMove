const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const K = load("SolKit"), ST = load("Stuck")

test("time text", () => { assert.equal(K.fmtTime(0), "0:00"); assert.equal(K.fmtTime(65), "1:05"); assert.equal(K.fmtTime(3725), "62:05") })

test("record: a game counts as played when it starts, won with its time; the best time only improves", () => {
    let r = K.newRec()
    r = K.recStarted(r); assert.deepEqual(r, { played: 1, won: 0, best: 0 })
    r = K.recWon(r, 300); assert.deepEqual(r, { played: 1, won: 1, best: 300 })
    r = K.recWon(K.recStarted(r), 400); assert.equal(r.best, 300); assert.equal(r.won, 2)
    r = K.recWon(K.recStarted(r), 200); assert.equal(r.best, 200)
})

test("validRec rejects junk", () => {
    assert.ok(K.validRec({ played: 3, won: 2, best: 90 }))
    for (const bad of [null, {}, { played: 1, won: 2, best: 0 }, { played: -1, won: 0, best: 0 }, { played: 1, won: 0, best: "x" }, { played: 1.5, won: 0, best: 0 }])
        assert.ok(!K.validRec(bad), JSON.stringify(bad))
})

// The sliced search of Stuck.js (the games run it 25 ms at a time).
// a small graph: 0 -slow-> 1 -> 2 -> 3 (progress), 0 -fast-> 9 -> 10 (progress)
const edges = { 0: [[1, "slow"], [9, "fast"]], 1: [[2, "x"]], 2: [[3, "x"]], 9: [[10, "x"]], 3: [], 10: [] }
const expand = (n, emit) => { for (const [to, name] of edges[n.v]) emit({ v: to, p: to === 3 || to === 10, first: null }, { name, pr: 2 }) }
test("search: finds the first move of the shortest way to progress, in slices", () => {
    const s = ST.search({ v: 0, p: false, first: null }, expand, (n) => String(n.v))
    let slices = 0
    while (!s.run(0)) slices++
    assert.ok(slices >= 1, "a zero-millisecond slice stops after each position")
    assert.equal(s.result.stuck, false); assert.equal(s.result.move.name, "fast")
})
test("search: run to the end in one go gives what explore() gives", () => {
    const a = ST.search({ v: 0, p: false, first: null }, expand, (n) => String(n.v)); a.run()
    const b = ST.explore({ v: 0, p: false, first: null }, expand, (n) => String(n.v))
    assert.deepEqual(a.result, b)
})
test("search: lowest pr wins among the progress moves at the start", () => {
    const ex = (n, emit) => { emit({ v: 1, p: true, first: null }, { name: "late", pr: 3 }); emit({ v: 2, p: true, first: null }, { name: "soon", pr: 0 }) }
    const s = ST.search({ v: 0, p: false, first: null }, ex, (n) => String(n.v))
    assert.ok(s.run(50)); assert.equal(s.result.move.name, "soon")
})
test("search: no way to progress is stuck; too big a search is capped, never stuck", () => {
    const flat = (n, emit) => { emit({ v: (n.v + 1) % 3, p: false, first: null }, { pr: 2 }) }
    const s = ST.search({ v: 0, p: false, first: null }, flat, (n) => String(n.v))
    assert.ok(s.run(50)); assert.equal(s.result.stuck, true); assert.equal(s.result.capped, false)
    const wide = (n, emit) => { emit({ v: n.v * 2 + 1, p: false, first: null }, { pr: 2 }); emit({ v: n.v * 2 + 2, p: false, first: null }, { pr: 2 }) }
    const c = ST.search({ v: 0, p: false, first: null }, wide, (n) => String(n.v), { cap: 50 })
    assert.ok(c.run(50)); assert.equal(c.result.stuck, false); assert.equal(c.result.capped, true)
})

test("the hint line for dealing the Scorpion reserve says reserve", () => {
    const c = (r, s) => s * 13 + r - 1
    const tab = [[c(9, 1)], [c(5, 0)], [c(7, 3)], [c(2, 2)], [], [], []]
    const r = ST.scorpion({ tab, res: [c(8, 1), c(1, 0), c(1, 1)] })
    assert.equal(r.move.deal, true); assert.equal(ST.describe(r.move), "Deal the reserve")
})

test("castle search: moves into an empty column, but a lone card gains nothing there", () => {
    const c = (r, s) => s * 13 + r - 1
    // the 9♠ on the 2♥ blocks it; the only way up is to put the 9♠ into the empty column 2 (the 10♦ has no room)
    const g = { tab: [[c(2, 1), c(9, 0)], [c(10, 2), c(5, 3)], [], [c(7, 0)]], found: [0, 1, 0, 0] }
    const r = ST.castle(g)
    assert.equal(r.move.to.k, "tab"); assert.equal(r.move.from.c, 0); assert.equal(r.move.onto, -1)
    const lone = ST.castle({ tab: [[c(9, 0)], [], [c(12, 2)]], found: [1, 1, 1, 1] })
    assert.equal(lone.stuck, true, "moving the lone 9♠ to the empty column changes nothing")
})
