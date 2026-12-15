const test = require("node:test")
const assert = require("node:assert")
const R = require("./run.js").load("Rectangles")

// small seeded random so failures repeat
function seeded(seed) { let s = seed; return () => { s = (s * 1664525 + 1013904223) % 4294967296; return s / 4294967296 } }

function coversExactly(n, rects) {
  const seen = new Array(n * n).fill(0)
  rects.forEach(r => R.cellsOf(n, r).forEach(c => seen[c]++))
  return seen.every(v => v === 1)
}

test("generated puzzles: solution tiles the grid, one number per rectangle equal to its area, and the solver finds exactly one solution", () => {
  const rand = seeded(7)
  for (const n of R.SIZES) for (const level of R.LEVELS) for (let k = 0; k < 4; k++) {
    const p = R.generate(n, level, rand)
    assert.ok(coversExactly(n, p.sol))
    assert.ok(p.sol.every(r => R.isDone(n, p.clues, r)))
    assert.strictEqual(p.clues.reduce((a, b) => a + b, 0), n * n)
    const s = R.solve(n, p.clues, 5)
    assert.strictEqual(s.count, 1)
    assert.ok(coversExactly(n, s.first))
    assert.ok(R.isSolved(n, p.clues, s.first))
  }
})

test("difficulty: easy puzzles are solved by propagation alone, hard ones are not (at 8x8)", () => {
  const rand = seeded(3)
  for (let k = 0; k < 6; k++) {
    assert.ok(R.solve(8, R.generate(8, "easy", rand).clues, 2).forced)
    assert.ok(!R.solve(8, R.generate(8, "hard", rand).clues, 2).forced)
  }
})

test("the solver counts two solutions for an ambiguous puzzle and none for an impossible one", () => {
  // solve works on any n: a 2x2 with two 2s can be cut two ways
  const amb = [2, 0, 0, 2]
  assert.strictEqual(R.solve(2, amb, 5).count, 2)
  assert.strictEqual(R.solve(2, [3, 0, 0, 1], 5).count, 0)   // the 3 can only reach the 1's cell or leave a hole
})

test("candidates: right area, contain the cell, no other number inside", () => {
  const clues = new Array(36).fill(0)
  clues[0] = 4; clues[2] = 1
  const c = R.candidatesFor(6, clues, 0)
  assert.ok(c.length > 0)
  c.forEach(r => { assert.strictEqual(R.area(r), 4); assert.ok(r[0] === 0 && r[1] === 0); assert.ok(!(r[1] <= 2 && r[3] >= 2 && r[0] === 0)) })
  assert.ok(c.some(r => R.same(r, [0, 0, 1, 1])) && c.some(r => R.same(r, [0, 0, 3, 0])))
})

test("addRect replaces overlapped rectangles and keeps the others", () => {
  const a = [0, 0, 1, 1], b = [3, 3, 4, 4], c = [1, 1, 2, 2]
  const out = R.addRect([a, b], c)
  assert.strictEqual(out.length, 2)
  assert.ok(out.some(r => R.same(r, b)) && out.some(r => R.same(r, c)) && !out.some(r => R.same(r, a)))
  assert.strictEqual(R.rectAt(out, 2, 2), 1)
  assert.strictEqual(R.rectAt(out, 0, 0), -1)
})

test("isSolved needs full cover with every rectangle finished; a wrong tiling is rejected", () => {
  const p = R.generate(6, "easy", seeded(11))
  assert.ok(R.isSolved(6, p.clues, p.sol))
  assert.ok(!R.isSolved(6, p.clues, p.sol.slice(1)))
  const wrong = R.cluesIn(6, p.clues, [0, 0, 5, 5])
  assert.ok(wrong.length > 1 && !R.isDone(6, p.clues, [0, 0, 5, 5]))
})

test("auto-fill: ones always, forced shapes only when asked, and it never overlaps", () => {
  const rand = seeded(5)
  let single = 0
  for (let k = 0; k < 10; k++) {
    const p = R.generate(8, "easy", rand)
    const ones = R.autoFill(8, p.clues, [], true, false)
    assert.strictEqual(ones.length, p.clues.filter(v => v === 1).length)
    const more = R.autoFill(8, p.clues, [], true, true)
    single += more.length - ones.length
    for (let i = 0; i < more.length; i++) for (let j = i + 1; j < more.length; j++) assert.ok(!R.overlap(more[i], more[j]))
    // every auto rectangle is part of the unique solution
    more.forEach(r => assert.ok(p.sol.some(s => R.same(s, r))))
  }
  assert.ok(single > 0)
})

test("wrongOnes flags exactly the rectangles outside the solution; hint finds them first", () => {
  const p = R.generate(6, "medium", seeded(21))
  const good = p.sol[0]
  const drawn = R.addRect([good], [5, 5, 5, 5])
  const flags = R.wrongOnes(drawn, p.sol)
  assert.strictEqual(flags[0], false)
  assert.strictEqual(flags[1], !p.sol.some(s => R.same(s, [5, 5, 5, 5])))
})

test("hint: a drawn wrong rectangle comes first, then a solution rectangle; none when finished", () => {
  const p = R.generate(6, "medium", seeded(4))
  const wrongRect = [0, 0, 0, 0]
  const sample = p.sol.some(s => R.same(s, wrongRect)) ? [] : [wrongRect]
  if (sample.length) assert.strictEqual(R.hint(6, p.clues, sample, p.sol).kind, "wrong")
  const h = R.hint(6, p.clues, [], p.sol)
  assert.ok(h.kind === "forced" || h.kind === "reveal")
  assert.ok(p.sol.some(s => R.same(s, h.rect)))
  assert.strictEqual(R.hint(6, p.clues, p.sol, p.sol).kind, "none")
})

test("random drawing: addRect never leaves overlaps", () => {
  const rand = seeded(9)
  let rects = []
  for (let k = 0; k < 300; k++) {
    const r = R.rect(Math.floor(rand() * 6), Math.floor(rand() * 6), Math.floor(rand() * 6), Math.floor(rand() * 6))
    rects = R.addRect(rects, r)
    for (let i = 0; i < rects.length; i++) for (let j = i + 1; j < rects.length; j++) assert.ok(!R.overlap(rects[i], rects[j]))
  }
})

test("saved game validation accepts a real game and rejects junk", () => {
  const p = R.generate(6, "easy", seeded(2))
  const ok = { n: 6, level: "easy", clues: p.clues, sol: p.sol, rects: [p.sol[0]] }
  assert.ok(R.valid(ok))
  assert.ok(!R.valid({ ...ok, n: 7 }))
  assert.ok(!R.valid({ ...ok, level: "insane" }))
  assert.ok(!R.valid({ ...ok, clues: p.clues.slice(1) }))
  assert.ok(!R.valid({ ...ok, rects: [[0, 0, 9, 9]] }))
  assert.ok(!R.valid({ ...ok, rects: [[3, 3, 1, 1]] }))
  assert.ok(!R.valid({ ...ok, rects: [p.sol[0], p.sol[0]] }))
  assert.ok(!R.valid({ ...ok, sol: p.sol.slice(1) }))
  assert.ok(!R.valid({ ...ok, clues: p.clues.map(v => (v ? 1 : 0)) }))
})

test("saved undo history is validated", () => {
  const p = R.generate(6, "easy", seeded(2))
  const ok = { n: 6, level: "easy", clues: p.clues, sol: p.sol, rects: [p.sol[0]], hist: [[], [p.sol[1]]] }
  assert.ok(R.valid(ok))
  assert.ok(!R.valid({ ...ok, hist: "x" }))
  assert.ok(!R.valid({ ...ok, hist: [[[0, 0, 9, 9]]] }))
})

test("easy 10x10 puzzles are forced-only, and the sliced generator gives the same kind of puzzle", () => {
  const rand = seeded(11)
  for (let k = 0; k < 60; k++) assert.ok(R.solve(10, R.generate(10, "easy", rand).clues, 2).forced)
  const g = R.generator(8, "medium", seeded(5)); let steps = 0
  while (!g.step(1)) steps++
  assert.strictEqual(R.solve(8, g.puzzle.clues, 2).count, 1)
})
