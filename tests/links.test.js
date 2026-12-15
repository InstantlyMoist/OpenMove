const test = require("node:test")
const assert = require("node:assert")
const { load } = require("./run.js")
const L = load("Links")

function rng(seed) { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296) }

// Independent count of the solutions: tries every simple path of each pair in turn (small grids only).
function brute(n, dots, fill) {
  const nb = L.neighbours(n), used = new Array(n * n).fill(false)
  dots.forEach(d => { used[d[0]] = used[d[1]] = true })
  let count = 0
  function pair(c) {
    if (c === dots.length) { if (!fill || used.every(Boolean)) count++; return }
    const t = dots[c][1]
    function walk(x) {
      for (const y of nb[x]) {
        if (y === t) { pair(c + 1); continue }
        if (used[y]) continue
        used[y] = true; walk(y); used[y] = false
      }
    }
    walk(dots[c][0])
  }
  pair(0)
  return count
}

// 3 x 3 with two pairs: 0 at the corners of the top row, 1 in the middle of the bottom row's ends
const ONE = [[0, 2], [6, 8]]

test("the solver agrees with brute force on random small puzzles (with the fill rule)", () => {
  const rand = rng(7)
  let seenOne = 0, seenMany = 0
  for (let k = 0; k < 150; k++) {
    const n = 4 + (k % 2), pairs = 2 + Math.floor(rand() * 3)
    const P = L.randomWalk(n, rand), len = L.cutPoints(n * n, pairs, rand), dots = []
    let at = 0
    len.forEach(l => { dots.push([P[at], P[at + l - 1]]); at += l })
    const want = brute(n, dots, true), got = L.solve(n, dots, 2).count
    assert.strictEqual(got, Math.min(2, want), JSON.stringify(dots))
    if (want === 1) seenOne++; else seenMany++
  }
  assert.ok(seenOne > 5 && seenMany > 5)
})

test("solve counts 0, 1 and several solutions on known grids", () => {
  assert.strictEqual(L.solve(3, ONE, 5).count, brute(3, ONE, true))
  // two pairs on a 2 x 2 grid can only join by going round: 1 solution
  assert.strictEqual(L.solve(2, [[0, 1], [2, 3]], 5).count, 1)
  // crossing diagonals on 2 x 2 cannot be joined
  assert.strictEqual(L.solve(2, [[0, 3], [1, 2]], 5).count, 0)
  // one pair across an open 3 x 3 grid has several full-grid paths
  assert.ok(L.solve(3, [[0, 8]], 20).count > 1)
  assert.strictEqual(L.solve(3, [[0, 8]], 20).count, brute(3, [[0, 8]], true))
})

test("random paths cover every cell once, step by step", () => {
  for (const n of [5, 9]) for (let k = 0; k < 20; k++) {
    const P = L.randomWalk(n, rng(k)), seen = new Set(P)
    assert.strictEqual(seen.size, n * n)
    for (let i = 1; i < P.length; i++) assert.ok(L.adjacent(n, P[i - 1], P[i]))
  }
})

test("generated puzzles have exactly one solution and a solution that fills the grid", () => {
  for (const n of L.SIZES) for (const lv of ["easy", "medium", "hard"]) {
    const rand = rng(n * 7 + lv.length)
    for (let k = 0; k < 4; k++) {
      const p = L.generate(n, lv, rand), [lo, hi] = [L.PAIRS[n][lv][1], L.PAIRS[n][lv][2]]
      assert.ok(p.dots.length >= lo && p.dots.length <= hi, `${n} ${lv} has ${p.dots.length} pairs`)
      const r = L.solve(n, p.dots, 2)
      assert.strictEqual(r.count, 1); assert.ok(!r.aborted)
      assert.ok(L.validPaths(n, p.dots, p.sol))
      assert.strictEqual(L.coveredCount(p.sol), n * n)
      assert.ok(L.isSolved(n, p.dots, p.sol, true))
    }
  }
})

test("small generated puzzles are unique by brute force too", () => {
  for (let k = 0; k < 10; k++) {
    const p = L.generate(5, "medium", rng(k + 40))
    assert.strictEqual(brute(5, p.dots, true), 1)
  }
})

test("generator slices stay short (60 ms in node) and levels differ in the number of pairs", () => {
  const total = {}
  for (const lv of ["easy", "medium", "hard"]) {
    let worst = 0, pairs = 0
    for (let k = 0; k < 4; k++) {
      const g = L.generator(9, lv, rng(k + 3))
      for (;;) {
        const t = process.hrtime.bigint(), done = g.step(20000), ms = Number(process.hrtime.bigint() - t) / 1e6
        worst = Math.max(worst, ms)
        if (done) break
      }
      pairs += g.puzzle.dots.length
    }
    assert.ok(worst < 60, `${lv}: slice took ${worst} ms`)
    total[lv] = pairs
  }
  assert.ok(total.easy > total.medium && total.medium > total.hard)
})

test("isSolved needs every pair joined, and every cell when fill is on", () => {
  const dots = [[0, 2], [3, 5]], n = 3
  const half = [[0, 1, 2], [3, 4, 5]]
  assert.ok(L.isSolved(n, dots, half, false))
  assert.ok(!L.isSolved(n, dots, half, true))                      // the bottom row is empty
  assert.ok(!L.isSolved(n, dots, [[0, 1, 2], [3, 4]], false))     // pair 1 stops short
  assert.ok(!L.isSolved(n, dots, [[0, 1, 2], []], false))
  assert.ok(L.isSolved(n, dots, [[2, 1, 0], [5, 4, 3]], false))   // either direction
  const full = [[0, 1, 2], [3, 6, 7, 8, 5], []]
  assert.ok(!L.isSolved(n, dots, full, true))                      // 3 paths but only 2 pairs: wrong shape
})

function startAt(n, dots, paths, cell) { return L.startDrag(n, dots, paths, cell) }
function drag(n, dots, paths, c, cells) { return cells.reduce((p, x) => L.stepTo(n, dots, p, c, x), paths) }

test("drawing: a path grows over empty squares, backs up, and ends on its twin", () => {
  const n = 3, dots = [[0, 2], [6, 8]], e = L.emptyPaths(2)
  const s = startAt(n, dots, e, 0)
  assert.strictEqual(s.c, 0); assert.deepStrictEqual(s.paths[0], [0])
  let p = drag(n, dots, s.paths, 0, [1, 4])
  assert.deepStrictEqual(p[0], [0, 1, 4])
  p = drag(n, dots, p, 0, [1])                                      // back up
  assert.deepStrictEqual(p[0], [0, 1])
  p = drag(n, dots, p, 0, [2])
  assert.deepStrictEqual(p[0], [0, 1, 2]); assert.ok(L.isComplete(dots, 0, p[0]))
  assert.strictEqual(L.stepTo(n, dots, p, 0, 5), p)                 // a finished path does not go on
  assert.strictEqual(L.stepTo(n, dots, s.paths, 0, 4), s.paths)     // not adjacent: ignored
  assert.deepStrictEqual(startAt(n, dots, e, 4), null)               // an empty square starts nothing
})

test("drawing: another pair's number blocks, another pair's path is cut", () => {
  const n = 3, dots = [[0, 8], [1, 7]]
  const p = [[0, 3, 4], []]
  assert.strictEqual(L.stepTo(n, dots, p, 0, 7), p)                 // 7 is a number of pair 1
  const q = [[0, 3], [7, 4, 1]]
  const r = L.stepTo(n, dots, q, 0, 4)
  assert.deepStrictEqual(r[0], [0, 3, 4])
  assert.deepStrictEqual(r[1], [7])                                  // pair 1 loses the square and what lay beyond
  assert.deepStrictEqual(q[1], [7, 4, 1])                            // the old paths are untouched
})

test("drawing: running into your own path cuts it back", () => {
  const n = 3, dots = [[0, 8], [2, 6]]
  const p = [[0, 1, 4, 3], []]
  assert.deepStrictEqual(L.stepTo(n, dots, p, 0, 0)[0], [0])
  assert.deepStrictEqual(L.stepTo(n, dots, p, 0, 4)[0], [0, 1, 4])
  assert.deepStrictEqual(p[0], [0, 1, 4, 3])
})

test("pressing: on a path square cuts the path back there; on a dot of a finished path starts it again", () => {
  const n = 3, dots = [[0, 2], [6, 8]]
  const full = [[0, 1, 2], []]
  assert.deepStrictEqual(startAt(n, dots, full, 1).paths[0], [0, 1])
  assert.deepStrictEqual(startAt(n, dots, full, 2).paths[0], [2])
  assert.deepStrictEqual(startAt(n, dots, full, 0).paths[0], [0])
  assert.deepStrictEqual(startAt(n, dots, [[0, 1], []], 1).paths[0], [0, 1])
})

test("route steps from one cell toward another through adjacent cells only", () => {
  const out = L.route(5, 0, 12)
  let prev = 0
  out.forEach(x => { assert.ok(L.adjacent(5, prev, x)); prev = x })
  assert.strictEqual(prev, 12)
  assert.deepStrictEqual(L.route(5, 7, 7), [])
})

test("hint gives one whole solution path and cuts paths it crosses; none left when all is right", () => {
  const p = L.generate(5, "easy", rng(5)), n = 5
  let paths = L.emptyPaths(p.dots.length)
  const seen = new Set()
  for (let i = 0; i < p.dots.length; i++) {
    const h = L.hint(n, p.dots, p.sol, paths)
    assert.ok(h && !seen.has(h.c)); seen.add(h.c)
    assert.deepStrictEqual(h.paths[h.c], p.sol[h.c])
    paths = h.paths
  }
  assert.ok(L.isSolved(n, p.dots, paths, true))
  assert.strictEqual(L.hint(n, p.dots, p.sol, paths), null)
})

test("hint cuts the other paths that lie across the path it shows", () => {
  const n = 4, dots = [[0, 3], [4, 7]], sol = [[0, 1, 2, 3], [4, 5, 6, 7]]
  const h = L.hint(n, dots, sol, [[0, 1, 5], [7, 6, 2]])
  assert.strictEqual(h.c, 0)
  assert.deepStrictEqual(h.paths[0], [0, 1, 2, 3])
  assert.deepStrictEqual(h.paths[1], [7, 6])                         // cut where it met the shown path
  assert.ok(L.validPaths(n, dots, h.paths))
})

test("wrongCells lists only squares that are covered differently from the solution", () => {
  const p = L.generate(5, "easy", rng(9)), n = 5
  assert.deepStrictEqual(L.wrongCells(n, p.sol, p.sol), [])
  const paths = L.copyPaths(p.sol)
  paths[0] = [p.sol[0][0]]
  assert.deepStrictEqual(L.wrongCells(n, p.sol, paths), [])         // a shorter path covers only its own squares
  const alt = L.emptyPaths(p.dots.length)
  alt[0] = [p.dots[0][0], p.sol[1][0]]
  assert.deepStrictEqual(L.wrongCells(n, p.sol, alt), [p.sol[1][0]])
})

test("onlyRoute finds a pair's single remaining route, and nothing when there are several or none", () => {
  const n = 3, dots = [[0, 2], [3, 5]]
  assert.deepStrictEqual(L.onlyRoute(n, dots, [[], [3, 4, 5]], 0), [0, 1, 2])   // the middle row is walled off
  assert.strictEqual(L.onlyRoute(4, [[0, 3], [12, 15]], L.emptyPaths(2), 0), null)  // many routes
  assert.deepStrictEqual(L.onlyRoute(n, dots, L.emptyPaths(2), 0), [0, 1, 2])        // the other number is not a way through
  assert.strictEqual(L.onlyRoute(n, dots, [[0, 1, 2], []], 0), null)            // already joined
  assert.deepStrictEqual(L.onlyRoute(n, [[6, 8], [3, 5]], [[], [3, 4, 5]], 0), [6, 7, 8])
  assert.strictEqual(L.onlyRoute(n, [[0, 8], [3, 5]], [[], [3, 4, 5]], 0), null)  // no route at all
  assert.deepStrictEqual(L.onlyRoute(n, [[0, 2], [3, 5]], [[0, 1], [3, 4, 5]], 0), [2])  // from where the path stops
})

test("autoComplete joins every lone route and leaves open choices alone", () => {
  const n = 3, dots = [[0, 2], [3, 5], [6, 8]]
  const done = L.autoComplete(n, dots, [[], [3, 4, 5], []])
  assert.ok(L.isSolved(n, dots, done, true))
  assert.deepStrictEqual(L.autoComplete(n, dots, L.emptyPaths(3)), [[0, 1, 2], [3, 4, 5], [6, 7, 8]])   // other pairs' numbers wall each row off
  const open = L.autoComplete(4, [[0, 3], [12, 15]], L.emptyPaths(2))
  assert.deepStrictEqual(open, L.emptyPaths(2))
})

test("onlyRoute never runs over another pair's number (a free number is not a gap)", () => {
  const n = 3, dots = [[0, 2], [1, 7], [3, 5]]
  assert.strictEqual(L.onlyRoute(n, dots, [[], [], [3, 4, 5]], 0), null)            // the only gap is the number 2 at square 1
  assert.strictEqual(L.onlyRoute(n, [[0, 2], [1, 4], [3, 5]], [[], [1], []], 0), null)   // pair 2 half drawn: the end it has not reached is still a number
  const d = L.autoComplete(n, dots, [[], [], [3, 4, 5]])
  assert.ok(L.validPaths(n, dots, d))
})

test("restoreCuts gives back what a stroke cut when it backs off", () => {
  const n = 3, dots = [[0, 8], [3, 5]]
  const base = [[0], [3, 4, 5]]
  const cut = L.stepTo(n, dots, L.stepTo(n, dots, base, 0, 1), 0, 4)             // 0,1,4 cuts the other path at 4
  assert.deepStrictEqual(cut[1], [3])
  assert.deepStrictEqual(L.restoreCuts(n, base, cut, 0), cut)                     // still across it: nothing to restore
  const back = L.stepTo(n, dots, cut, 0, 1)                                       // back to 0,1
  assert.deepStrictEqual(back[1], [3])
  assert.deepStrictEqual(L.restoreCuts(n, base, back, 0)[1], [3, 4, 5])
  const same = L.restoreCuts(n, base, base, 0)
  assert.strictEqual(same, base)
})

test("pieces are at least 3 squares long and Hard has no pair with its numbers side by side", () => {
  for (let k = 0; k < 20; k++) assert.ok(L.cutPoints(81, 14, rng(k)).every(l => l >= 3))
  for (let k = 0; k < 6; k++) {
    const p = L.generate(7, "hard", rng(k + 40))
    assert.ok(!L.hasAdjacentPair(7, p.dots))
    p.sol.forEach(s => assert.ok(s.length >= 3))
  }
})

test("encode / decode round trip and reject junk", () => {
  const paths = [[0, 1, 2], [], [7]]
  assert.deepStrictEqual(L.decode(L.encode(paths), 3), paths)
  assert.strictEqual(L.decode("0,1;2", 3), null)
  assert.strictEqual(L.decode("0,a;;", 3), null)
  assert.strictEqual(L.decode("0,-1;;", 3), null)
  assert.strictEqual(L.decode(5, 1), null)
})

test("validGame accepts a real game and rejects damaged ones", () => {
  const p = L.generate(5, "medium", rng(11))
  const ok = { n: 5, diff: "medium", dots: p.dots, sol: p.sol, paths: L.emptyPaths(p.dots.length), hist: [L.encode(L.emptyPaths(p.dots.length))], hints: 1, el: 30 }
  assert.ok(L.validGame(ok))
  assert.ok(L.validGame({ ...ok, paths: L.copyPaths(p.sol) }))
  assert.ok(!L.validGame({ ...ok, n: 6 }))
  assert.ok(!L.validGame({ ...ok, diff: "hardest" }))
  assert.ok(!L.validGame({ ...ok, dots: p.dots.slice(1) }))
  assert.ok(!L.validGame({ ...ok, dots: [[0, 0], ...p.dots.slice(1)] }))
  assert.ok(!L.validGame({ ...ok, sol: p.sol.map(s => s.slice(1)) }))
  assert.ok(!L.validGame({ ...ok, sol: p.sol.slice().reverse() }))
  const inDots = new Set(p.dots.flat()), plain = [...Array(25).keys()].filter(x => !inDots.has(x))
  const lone = L.emptyPaths(p.dots.length); lone[0] = [plain[0]]
  assert.ok(!L.validGame({ ...ok, paths: lone }))                     // a path must start on its own number
  const far = plain.find(x => !L.adjacent(5, p.dots[0][0], x) && x !== p.dots[0][0])
  const jump = L.emptyPaths(p.dots.length); jump[0] = [p.dots[0][0], far]
  assert.ok(!L.validGame({ ...ok, paths: jump }))                     // squares must be neighbours
  const dup = L.copyPaths(p.sol); dup[1] = dup[0].slice()
  assert.ok(!L.validGame({ ...ok, paths: dup }))
  assert.ok(!L.validGame({ ...ok, hist: ["junk"] }))
  assert.ok(!L.validGame({ ...ok, hist: new Array(61).fill(ok.hist[0]) }))
  assert.ok(!L.validGame({ ...ok, hints: -1 }))
  assert.ok(!L.validGame({ ...ok, el: 1.5 }))
  assert.ok(!L.validGame({ ...ok, paths: "x" }))
})

test("pathRects makes a bar between joined squares and a square on each", () => {
  const r = L.pathRects([[0, 1]], 5, 100, 40)
  assert.strictEqual(r.length, 3)
  assert.deepStrictEqual(r[1], { x: 30, y: 30, w: 140, h: 40, c: 0 })
})

test("a full game: draw every solution path by dragging, the last one wins", () => {
  const p = L.generate(5, "easy", rng(21)), n = 5
  let paths = L.emptyPaths(p.dots.length)
  p.sol.forEach((s, c) => {
    const st = L.startDrag(n, p.dots, paths, s[0])
    paths = drag(n, p.dots, st.paths, c, s.slice(1))
  })
  assert.ok(L.isSolved(n, p.dots, paths, true))
  assert.deepStrictEqual(L.wrongCells(n, p.sol, paths), [])
})

test("every pair the generator can make has a colour and a tint, and a game with many pairs can be saved and reopened", () => {
  assert.ok(L.COLOURS.length >= 24 && L.TINTS.length === L.COLOURS.length && new Set(L.COLOURS).size === L.COLOURS.length)
  assert.ok(Object.values(L.PAIRS).every(lv => Object.values(lv).every(r => r[2] <= L.COLOURS.length)))
  const p = L.generate(9, "easy", rng(5))
  assert.ok(p.dots.length > 16)
  assert.ok(L.validGame({ n: 9, diff: "easy", dots: p.dots, sol: p.sol, paths: L.emptyPaths(p.dots.length), hist: [], hints: 0, el: 0 }))
})
