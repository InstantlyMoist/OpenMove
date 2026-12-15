const test = require("node:test")
const assert = require("node:assert")
const R = require("./run.js").load("Regions")

// small seeded random so failures repeat
function seeded(seed) { let s = seed; return () => { s = (s * 1664525 + 1013904223) % 4294967296; return s / 4294967296 } }

// counts the fillings of a small grid by trying every number in every cell (pruning groups that are already too big)
function brute(n, clues) {
  const v = new Array(n * n).fill(0)
  let count = 0
  // a group that is too big, or too small with no empty cell next to it, can't be finished
  function dead() {
    const g = R.groups(n, v), nb = R.neighbours(n)
    return g.cells.some((c, k) => c.length > g.val[k] || (c.length < g.val[k] && !c.some(x => nb[x].some(u => !v[u]))))
  }
  function go(i) {
    if (i === n * n) { if (R.isSolved(n, v)) count++; return }
    for (let x = 1; x <= 9; x++) {
      if (clues[i] && clues[i] !== x) continue
      v[i] = x
      if (!dead()) go(i + 1)
    }
    v[i] = 0
  }
  go(0)
  return count
}

test("solver agrees with brute force on 3x3 grids with a few numbers", () => {
  const rand = seeded(11)
  let seenMany = false, seenNone = false
  for (let k = 0; k < 40; k++) {
    const clues = new Array(9).fill(0)
    for (let j = 0, m = 1 + Math.floor(rand() * 4); j < m; j++) clues[Math.floor(rand() * 9)] = 1 + Math.floor(rand() * 9)
    const want = brute(3, clues)
    const s = R.solve(3, clues, 1000, 1e9)
    assert.strictEqual(s.count, want, JSON.stringify(clues))
    assert.strictEqual(s.capped, false)
    if (want > 1) seenMany = true
    if (want === 0) seenNone = true
    if (want) assert.ok(R.isSolved(3, s.sol))
  }
  assert.ok(seenMany && seenNone)
})

test("solver stops at the limit, and reports a capped search", () => {
  const empty = new Array(36).fill(0)
  assert.strictEqual(R.solve(6, empty, 2, 1e9).count, 2)
  assert.strictEqual(R.solve(6, empty, 1e6, 50).capped, true)
})

test("groups, isSolved: groups of equal numbers must be exactly as big as their number", () => {
  assert.strictEqual(R.groups(3, [3, 3, 1, 2, 3, 2, 2, 1, 2]).cells.length, 5)
  assert.strictEqual(R.isSolved(3, [1, 1, 2, 3, 3, 3, 1, 2, 2]), false)   // two 1s side by side make a group of 2
  assert.strictEqual(R.isSolved(3, [2, 2, 1, 3, 3, 3, 1, 2, 2]), true)
  assert.strictEqual(R.isSolved(3, [2, 2, 1, 3, 3, 3, 1, 2, 0]), false)   // an empty cell
  assert.strictEqual(R.isSolved(3, [2, 2, 2, 3, 3, 3, 1, 2, 2]), false)   // a group of 2s with 5 cells
})

test("generated puzzles have exactly one solution, found by the solver, and are tiled by the right group sizes", () => {
  const rand = seeded(7)
  for (const n of R.SIZES) for (const level of R.LEVELS) for (let k = 0; k < 3; k++) {
    const p = R.generate(n, level, rand)
    assert.ok(R.isSolved(n, p.sol))
    assert.ok(Math.max(...p.sol) <= R.MAX_SIZE[level])
    p.clues.forEach((c, i) => assert.ok(c === 0 || c === p.sol[i]))
    const s = R.solve(n, p.clues, 2, 1e9)
    assert.strictEqual(s.count, 1)
    assert.deepStrictEqual(s.sol, p.sol)
    // every clue matters: taking one away (in a hard puzzle) breaks uniqueness unless the solver gave up
    if (level === "hard" && n === 6) p.clues.forEach((c, i) => {
      if (!c) return
      const less = p.clues.slice(); less[i] = 0
      const t = R.solve(n, less, 2, R.NODE_CAP)
      assert.ok(t.count > 1 || t.capped)
    })
  }
})

test("per size, the mean number of givens falls from easy to medium to hard", () => {
  const rand = seeded(5)
  for (const n of R.SIZES) {
    const avg = level => { let t = 0; for (let k = 0; k < 8; k++) t += R.generate(n, level, rand).clues.filter(Boolean).length; return t / 8 }
    const e = avg("easy"), m = avg("medium"), h = avg("hard")
    assert.ok(e > m + 1 && m > h + 1, `${n}: ${e} ${m} ${h}`)
  }
})

test("no slice of the generator takes more than 60 ms", () => {
  const rand = seeded(2)
  for (const n of R.SIZES) for (const level of R.LEVELS) {
    const g = R.generator(n, level, rand)
    let worst = 0
    for (;;) {
      const t0 = Date.now(), done = g.step(25)
      worst = Math.max(worst, Date.now() - t0)
      if (done) break
    }
    assert.ok(worst <= 60, `${n} ${level}: ${worst} ms`)
  }
})

test("forced steps: a group that must grow takes its only way out, or all the cells it can reach", () => {
  // the 3 in the corner has one empty neighbour (the cell below is taken)
  const one = R.forcedStep(3, [3, 0, 9, 2, 9, 9, 9, 9, 9])
  assert.strictEqual(one.why, "one")
  assert.deepStrictEqual(one.cells, [1])
  assert.strictEqual(one.value, 3)
  // the 3 needs two more cells and exactly two empty cells are reachable
  const all = R.forcedStep(3, [3, 0, 9, 0, 9, 9, 9, 9, 9])
  assert.strictEqual(all.why, "all")
  assert.deepStrictEqual(all.cells.slice().sort(), [1, 3])
  // not forced: a 3 in the middle of an empty grid
  assert.strictEqual(R.forcedStep(3, [0, 0, 0, 0, 3, 0, 0, 0, 0]), null)
  // two 2s with a gap: the cell between them would make a group of 3, so each 2 must grow the other way
  const between = R.forcedStep(3, [2, 0, 2, 0, 0, 0, 0, 0, 0])
  assert.deepStrictEqual(between.cells, [3])
  // two 3s with a gap: the cell between joins them, joining them makes exactly the 3, so it is the only way out
  assert.strictEqual(R.forcedStep(3, [3, 0, 3, 9, 9, 9, 9, 9, 9]).cells[0], 1)
  // full groups don't grow
  assert.strictEqual(R.forcedStep(3, [1, 0, 0, 0, 0, 0, 0, 0, 0]), null)
})

test("autoFill only adds numbers that belong to the solution, on generated puzzles", () => {
  const rand = seeded(9)
  for (let k = 0; k < 20; k++) {
    const p = R.generate(6, k % 2 ? "easy" : "hard", rand)
    const part = p.sol.map((x, i) => p.clues[i] || rand() < 0.4 ? x : 0)   // the clues plus some correct numbers
    for (const from of [p.clues, part]) {
      const out = R.autoFill(6, from)
      out.forEach((x, i) => { if (x) assert.strictEqual(x, p.sol[i]) })
      assert.ok(out.filter(Boolean).length >= from.filter(Boolean).length)
    }
  }
})

test("hint: wrong numbers first, then forced steps, then a reveal; all agree with the solution", () => {
  const rand = seeded(4)
  const p = R.generate(6, "medium", rand)
  const wrong = p.clues.slice(); const e = wrong.findIndex(x => !x); wrong[e] = p.sol[e] % 9 + 1
  const h = R.hint(6, p.clues, wrong, p.sol)
  assert.strictEqual(h.kind, "wrong"); assert.deepStrictEqual(h.cells, [e])
  const r = R.hint(6, p.clues, p.clues, p.sol)
  assert.ok(r.kind === "forced" || r.kind === "reveal")
  r.cells.forEach(c => { assert.strictEqual(p.clues[c], 0); assert.strictEqual(p.sol[c], r.value) })
  assert.strictEqual(R.hint(6, p.clues, p.sol, p.sol).kind, "done")
  // following the hints always finishes the puzzle
  let v = p.clues.slice(), guard = 0
  while (!R.isSolved(6, v) && guard++ < 40) { const k = R.hint(6, p.clues, v, p.sol); k.cells.forEach(c => { v[c] = k.value }) }
  assert.ok(R.isSolved(6, v))
})

test("saved games: valid accepts a real game, rejects damaged ones", () => {
  const p = R.generate(6, "easy", seeded(1))
  const ok = { n: 6, level: "easy", clues: p.clues, sol: p.sol, vals: R.encode(p.clues), hist: [R.encode(p.clues)], hints: 0, el: 5 }
  assert.ok(R.valid(ok))
  assert.deepStrictEqual(R.decode(ok.vals), p.clues)
  assert.ok(!R.valid(null))
  assert.ok(!R.valid({ ...ok, n: 7 }))
  assert.ok(!R.valid({ ...ok, level: "nope" }))
  assert.ok(!R.valid({ ...ok, clues: p.clues.slice(1) }))
  assert.ok(!R.valid({ ...ok, sol: p.sol.map((x, i) => i ? x : x % 9 + 1) }))
  assert.ok(!R.valid({ ...ok, vals: "12x" }))
  assert.ok(!R.valid({ ...ok, vals: "0".repeat(36) }))                // a clue erased
  assert.ok(!R.valid({ ...ok, hist: ["1"] }))
  const bad = p.clues.slice(); const i = bad.findIndex(Boolean); bad[i] = bad[i] % 9 + 1
  assert.ok(!R.valid({ ...ok, clues: bad }))
})
