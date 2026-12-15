const test = require("node:test")
const assert = require("node:assert")
const { load } = require("./run.js")
const B = load("BaghChal")
const S = load("BaghSearch")
const GS = load("GameSave")

const empty = () => Array(25).fill(0)
const put = (cells) => { const b = empty(); for (const [i, p] of cells) b[i] = p; return b }
const bagh = (cells, o = {}) => Object.assign({ b: put(cells), hand: 0, cap: 0, side: 2, need: 5 }, o)
const alq = (cells, o = {}) => Object.assign({ b: put(cells), side: 1, q: 0, comp: true }, o)
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b)
const seeded = (seed) => () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296 }
const rowcol = (r, c) => r * 5 + c

test("the board has 25 points and 56 lines; diagonals only leave even points", () => {
  assert.strictEqual(B.EDGES.length, 56)
  assert.strictEqual(B.NB[0].length, 3)               // corner
  assert.strictEqual(B.NB[1].length, 3)               // odd edge point: no diagonals
  assert.strictEqual(B.NB[7].length, 4)               // odd inner point
  assert.strictEqual(B.NB[6].length, 8)               // even inner point
  assert.strictEqual(B.NB[12].length, 8)              // centre
  assert.ok(!B.NB[1].some((n) => n.to === 5 || n.to === 7))
  for (const [a, b] of B.EDGES) assert.ok(B.NB[a].some((n) => n.to === b) && B.NB[b].some((n) => n.to === a))
})

test("Bagh-Chal starts with tigers in the corners, 20 goats to place and goats to move", () => {
  const st = B.newBagh(5)
  assert.deepStrictEqual([0, 4, 20, 24].map((i) => st.b[i]), [2, 2, 2, 2])
  assert.strictEqual(st.b.filter((x) => x).length, 4)
  assert.strictEqual(st.hand, 20)
  assert.strictEqual(st.side, 1)
  const ms = B.BAGH.moves(st)
  assert.strictEqual(ms.length, 21)
  assert.ok(ms.every((m) => m.f === -1 && !st.b[m.t]))
  assert.strictEqual(B.BAGH.status(st), 0)
})

test("a placed goat comes off the hand; once all are placed goats step to empty neighbours", () => {
  let st = B.newBagh(5)
  st = B.BAGH.play(st, { f: -1, t: 12, c: -1 })
  assert.strictEqual(st.hand, 19); assert.strictEqual(st.b[12], 1); assert.strictEqual(st.side, 2)
  const g = bagh([[0, 2], [4, 2], [20, 2], [24, 2], [12, 1], [13, 1]], { side: 1, hand: 0, cap: 14 })
  const ms = B.BAGH.moves(g)
  assert.ok(ms.every((m) => m.f === 12 || m.f === 13))
  assert.ok(ms.some((m) => m.f === 12 && m.t === 6) && ms.some((m) => m.f === 12 && m.t === 18))     // diagonal from the even centre
  assert.ok(!ms.some((m) => m.t === 12 || m.t === 13))
  assert.ok(!ms.some((m) => m.f === 13 && (m.t === 7 || m.t === 17 || m.t === 9 || m.t === 19)))   // 13 is odd: no diagonal steps
})

test("a tiger steps or jumps one goat into an empty point and the goat is removed", () => {
  const st = bagh([[0, 2], [1, 1], [2, 0]])
  const ms = B.BAGH.moves(st)
  const jump = ms.find((m) => m.c === 1)
  assert.deepStrictEqual(jump, { f: 0, t: 2, c: 1 })
  assert.strictEqual(ms[0].c, 1)                                      // captures are tried first
  const n = B.BAGH.apply(st, jump)
  assert.strictEqual(n.b[1], 0); assert.strictEqual(n.b[2], 2); assert.strictEqual(n.b[0], 0)
  assert.strictEqual(n.cap, 1); assert.strictEqual(n.side, 1)
})

test("no jump over a goat when the landing point is taken, over a tiger, or along a diagonal from an odd point", () => {
  const blocked = bagh([[0, 2], [1, 1], [2, 1]])
  assert.ok(!B.BAGH.moves(blocked).some((m) => m.c >= 0))
  const overTiger = bagh([[0, 2], [1, 2]])
  assert.ok(!B.BAGH.moves(overTiger).some((m) => m.c >= 0))
  const odd = bagh([[1, 2], [6, 1]])                                   // 1 is odd: straight down over 6 is a jump
  assert.ok(B.BAGH.moves(odd).some((m) => m.f === 1 && m.t === 11 && m.c === 6))
  const diag = bagh([[1, 2], [7, 1]])                                // 1 -> 7 -> 13 is not a line
  assert.ok(!B.BAGH.moves(diag).some((m) => m.c === 7))
  const real = bagh([[0, 2], [6, 1], [12, 0]])
  assert.ok(B.BAGH.moves(real).some((m) => m.c === 6 && m.t === 12))
})

test("goats win when no tiger can step or jump; tigers win at the capture target", () => {
  // tiger in the corner boxed in by goats that are themselves covered
  const boxed = bagh([[0, 2], [1, 1], [5, 1], [6, 1], [2, 1], [10, 1], [12, 1]], { side: 2, hand: 0, cap: 0 })
  assert.strictEqual(B.BAGH.moves(boxed).length, 0)
  assert.strictEqual(B.BAGH.status(boxed), 1)
  const open = bagh([[0, 2], [1, 1]], { side: 2 })
  assert.strictEqual(B.BAGH.status(open), 0)
  for (const need of [4, 5, 6]) {
    assert.strictEqual(B.BAGH.status(bagh([[0, 2], [24, 2], [20, 2], [4, 2], [12, 1]], { cap: need, need, hand: 20 - 1 - need, side: 1 })), 2)
    assert.strictEqual(B.BAGH.status(bagh([[0, 2], [24, 2], [20, 2], [4, 2], [12, 1]], { cap: need - 1, need, hand: 20 - need, side: 1 })), 0)
  }
})

test("a goat move may not repeat an earlier position", () => {
  let st = B.newBagh(5)
  const start = B.BAGH.moves(st)
  // goats place everything, then shuffle: build a position by hand
  const b = put([[0, 2], [4, 2], [20, 2], [24, 2], [12, 1]])
  st = { b: b, hand: 0, cap: 19, side: 1, need: 6, seen: {} }
  st.seen[b.join("") + 0] = 1
  const there = B.BAGH.apply(st, { f: 12, t: 13, c: -1 })
  const afterTiger = { b: there.b, hand: 0, cap: 19, side: 2, need: 6 }
  assert.ok(start.length > 0)
  // the position with the goat on 13 was seen: stepping there is now banned
  st.seen[there.b.join("") + 0] = 1
  const ms = B.BAGH.moves(st)
  assert.ok(!ms.some((m) => m.t === 13))
  assert.ok(ms.some((m) => m.t === 7) && ms.some((m) => m.t === 11))
  assert.ok(afterTiger.b[13] === 1)
  // play() remembers the new position
  const p = B.BAGH.play(st, { f: 12, t: 11, c: -1 })
  assert.ok(p.seen[p.b.join("") + 0])
  assert.ok(!st.seen[p.b.join("") + 0])                                // the old state is untouched
  // goats with only repeating moves have lost
  const lone = { b: put([[0, 2], [4, 2], [20, 2], [24, 2], [12, 1]]), hand: 0, cap: 19, side: 1, need: 6, seen: {} }
  for (const m of B.BAGH.moves(lone)) lone.seen[B.BAGH.apply(lone, m).b.join("") + 0] = 1
  assert.strictEqual(B.BAGH.moves(lone).length, 0)
  assert.strictEqual(B.BAGH.status(lone), 2)
})

test("Alquerque starts with 12 pieces each and the middle point empty", () => {
  const st = B.newAlq(true)
  assert.strictEqual(st.b.filter((x) => x === 1).length, 12)
  assert.strictEqual(st.b.filter((x) => x === 2).length, 12)
  assert.strictEqual(st.b[12], 0)
  assert.deepStrictEqual([0, 1, 2, 3, 4, 5, 9].map((i) => st.b[i]), [2, 2, 2, 2, 2, 2, 2])
  assert.deepStrictEqual([13, 14, 15, 24].map((i) => st.b[i]), [1, 1, 1, 1])
  assert.deepStrictEqual([10, 11].map((i) => st.b[i]), [2, 2])
  const ms = B.ALQ.moves(st)
  assert.deepStrictEqual(ms.map((m) => m.f + ">" + m.t).sort(), ["13>12", "16>12", "17>12", "18>12"])
})

test("Alquerque pieces step forward or sideways only", () => {
  const st = alq([[12, 1]])
  assert.deepStrictEqual(B.ALQ.moves(st).map((m) => m.t).sort((a, b) => a - b), [6, 7, 8, 11, 13])
  const top = alq([[12, 2]], { side: 2 })
  assert.deepStrictEqual(B.ALQ.moves(top).map((m) => m.t).sort((a, b) => a - b), [11, 13, 16, 17, 18])
  const odd = alq([[7, 1]])
  assert.deepStrictEqual(B.ALQ.moves(odd).map((m) => m.t).sort((a, b) => a - b), [2, 6, 8])            // 7 is odd: no diagonals
})

test("captures jump in any direction and are compulsory when switched on", () => {
  const st = alq([[12, 1], [17, 2], [8, 0], [20, 1]])                  // dark at 12 can jump 17 backwards to 22
  const ms = B.ALQ.moves(st)
  assert.ok(ms.every((m) => m.c.length > 0))                           // compulsory: no steps
  assert.deepStrictEqual(ms.map((m) => m.f + ">" + m.t).sort(), ["12>22"])
  const free = alq([[12, 1], [17, 2], [20, 1]], { comp: false })
  const fm = B.ALQ.moves(free)
  assert.ok(fm.some((m) => m.c.length === 0) && fm.some((m) => m.c.length === 1))
  const n = B.ALQ.apply(st, ms[0])
  assert.strictEqual(n.b[17], 0); assert.strictEqual(n.b[22], 1); assert.strictEqual(n.b[12], 0); assert.strictEqual(n.q, 0); assert.strictEqual(n.side, 2)
})

test("multiple jumps: compulsory means going on; optional allows stopping; no piece jumped twice", () => {
  // dark at 22 jumps 17 -> 12, then 7 -> 2
  const cells = [[22, 1], [17, 2], [7, 2]]
  const must = B.ALQ.moves(alq(cells))
  assert.strictEqual(must.length, 1)
  assert.deepStrictEqual(must[0], { f: 22, t: 2, c: [17, 7], p: [22, 12, 2] })
  const opt = B.ALQ.moves(alq(cells, { comp: false })).filter((m) => m.c.length)
  assert.deepStrictEqual(opt.map((m) => m.t).sort((a, b) => a - b), [2, 12])
  assert.strictEqual(B.ALQ.apply(alq(cells), must[0]).b.filter((x) => x === 2).length, 0)
  // a loop of captures can end on the start point
  const loop = alq([[0, 1], [1, 2], [6, 2], [5, 2], [10, 0]])
  assert.ok(B.ALQ.moves(loop).every((m) => m.c.length > 0))
})

test("Alquerque ends when a side has no piece or no move, and draws after a long stretch without a capture", () => {
  assert.strictEqual(B.ALQ.status(alq([[12, 1]], { side: 2 })), 1)      // light has nothing left
  const stuck = alq([[0, 2], [5, 1], [10, 1], [1, 1], [2, 1], [6, 1], [3, 1]], { side: 2 })
  const ms = B.ALQ.moves(stuck)
  assert.strictEqual(B.ALQ.status(stuck), ms.length ? 0 : 1)
  assert.strictEqual(B.ALQ.status(alq([[12, 1], [0, 2]], { q: B.DRAWQ })), 3)
  assert.strictEqual(B.ALQ.status(alq([[12, 1], [0, 2]], { q: B.DRAWQ - 1 })), 0)
  const quiet = B.ALQ.apply(alq([[12, 1], [0, 2]]), { f: 12, t: 7, c: [], p: [12, 7] })
  assert.strictEqual(quiet.q, 1)
})

test("threatened pieces", () => {
  const st = bagh([[0, 2], [1, 1], [2, 0], [12, 1]], { side: 1 })
  assert.deepStrictEqual(B.BAGH.threatened(st), [1])
  const a = alq([[7, 1], [2, 2], [12, 0], [6, 1]])
  assert.deepStrictEqual(B.ALQ.threatened(a, 1).sort((x, y) => x - y), [6, 7])
})

test("the search takes a capture that wins, and the tigers' last capture", () => {
  const st = bagh([[0, 2], [1, 1], [2, 0], [24, 2], [20, 2], [4, 2]], { cap: 4, need: 5, hand: 5, side: 2 })
  const m = S.search(B.BAGH, st, { depth: 2, ms: 1000 })
  assert.deepStrictEqual(m, { f: 0, t: 2, c: 1 })
  const a = alq([[22, 1], [17, 2], [7, 2], [4, 2]], { comp: true })
  const am = S.search(B.ALQ, a, { depth: 3, ms: 1000 })
  assert.deepStrictEqual(am.c, [17, 7])
})

test("goats see how to trap the last tiger", () => {
  // tiger on 0 can only reach 1, 5, 6; goats cover them with backing so a placement traps it
  const st = bagh([[0, 2], [1, 1], [2, 1], [5, 1], [10, 1], [6, 0], [12, 1]], { side: 1, hand: 3, cap: 0 })
  // the other tigers are stuck too: give the board only one tiger for the test by faking count via valid-free state
  const m = S.search(B.BAGH, st, { depth: 2, ms: 1000 })
  assert.strictEqual(m.t, 6)
})

test("sliced search gives the same move as one go", () => {
  for (const [g, st] of [[B.BAGH, B.newBagh(5)], [B.ALQ, B.newAlq(true)]]) {
    const one = S.search(g, st, { depth: 4, ms: Infinity, rnd: () => 0.3 })
    const s = S.newSearch(g, st, { depth: 4, ms: Infinity, rnd: () => 0.3 })
    while (!S.stepSearch(s, 0, 50)) { /* slices by nodes */ }
    assert.ok(same(one, S.searchMove(s)))
  }
})

function randomGame(g, st, levels, maxPlies, rnd = Math.random) {
  let n = 0
  while (g.status(st) === 0 && n < maxPlies) {
    const ms = g.moves(st)
    assert.ok(ms.length > 0)
    const lv = levels[st.side - 1]
    const m = lv === "random" ? ms[Math.floor(rnd() * ms.length)] : S.search(g, st, { depth: 2, slip: lv === "easy" ? 0.3 : 0, rnd })
    assert.ok(ms.some((x) => same(x, m)), "the search chose an illegal move " + JSON.stringify(m))
    st = g.play(st, m); n++
  }
  return { st, n }
}

test("the search only plays legal moves, over many games", () => {
  const rnd = seeded(7)
  const flip = (k) => (k % 2 ? ["easy", "random"] : ["random", "easy"])
  let done = 0
  for (let k = 0; k < 6; k++) {
    const r = randomGame(B.BAGH, B.newBagh([4, 5, 6][k % 3]), flip(k), 120, rnd)
    if (B.BAGH.status(r.st)) done++
    const r2 = randomGame(B.ALQ, B.newAlq(k % 2 === 0), flip(k + 1), 150, rnd)
    if (B.ALQ.status(r2.st)) done++
  }
  assert.ok(done >= 6)
  for (let k = 0; k < 3; k++) {
    randomGame(B.BAGH, B.newBagh(5), ["easy", "easy"], 40, rnd)
    randomGame(B.ALQ, B.newAlq(true), ["easy", "easy"], 40, rnd)
  }
})

test("random games of both kinds always finish, so the rules cannot loop forever", () => {
  for (let k = 0; k < 40; k++) {
    const r = randomGame(B.BAGH, B.newBagh(5), ["random", "random"], 2000)
    assert.ok(B.BAGH.status(r.st) !== 0, "Bagh-Chal game did not end")
    const a = randomGame(B.ALQ, B.newAlq(k % 2 === 0), ["random", "random"], 2000)
    assert.ok(B.ALQ.status(a.st) !== 0, "Alquerque game did not end")
  }
})

test("no slice of a search runs longer than 60 ms", () => {
  let worst = 0
  for (const [g, st0] of [[B.BAGH, B.newBagh(5)], [B.ALQ, B.newAlq(true)], [B.ALQ, B.newAlq(false)]]) {
    let st = st0
    for (let ply = 0; ply < 6 && g.status(st) === 0; ply++) {
      const s = S.newSearch(g, st, Object.assign({}, S.LEVELS.hard, { ms: 200, rnd: seeded(ply + 1) }))
      let guard = 0
      while (guard++ < 1000) {
        const t0 = Date.now()
        const fin = S.stepSearch(s, 30)
        worst = Math.max(worst, Date.now() - t0)
        if (fin) break
      }
      const ms = g.moves(st)
      st = g.play(st, S.searchMove(s) || ms[0])
    }
  }
  assert.ok(worst < 60, "slowest slice " + worst + " ms")
})

test("a deeper search beats a shallow one in Alquerque", () => {
  let wins = 0
  for (let k = 0; k < 4; k++) {
    const rnd = seeded(100 + k), deepSide = k % 2 === 0 ? 1 : 2
    let st = B.newAlq(true), n = 0
    while (B.ALQ.status(st) === 0 && n < 200) {
      st = B.ALQ.play(st, S.search(B.ALQ, st, st.side === deepSide ? { depth: 4, rnd } : { depth: 1, rnd }))
      n++
    }
    if (B.ALQ.status(st) === deepSide) wins++
  }
  assert.ok(wins >= 2, wins + " of 4")
})

test("Alquerque captures are chosen hop by hop, so chains with the same end can both be played", () => {
  const st = alq([[22, 1], [16, 2], [6, 2], [18, 2], [8, 2], [1, 2], [3, 2], [7, 2], [11, 1], [12, 1], [13, 1]])
  const legal = B.ALQ.moves(st)
  const a = legal.find((m) => same(m.c, [16, 6, 1])), b = legal.find((m) => same(m.c, [18, 8, 1]))
  assert.ok(a && b && a.t === b.t)
  const cands = B.alqCands(legal, 22, [])
  assert.deepStrictEqual(B.alqTargets(cands, []).map((x) => x.t).sort(), [10, 14])
  assert.strictEqual(B.alqPick(cands, [], a.t), null)                        // the shared end alone is ambiguous
  for (const m of [a, b]) {
    let tapped = []
    for (const hop of m.p.slice(1)) {
      const pk = B.alqPick(B.alqCands(legal, 22, tapped), tapped, hop)
      if (hop === m.t) { assert.ok(pk.play && same(pk.play, m)); break }
      assert.ok(pk.path); tapped = pk.path
    }
  }
  const c1 = B.alqCands(legal, 22, [10])
  assert.deepStrictEqual(B.alqTargets(c1, [10]).map((x) => x.t), [2])
  assert.ok(B.alqCands(legal, 22, [10, 2]).length > 1)
  assert.ok(same(B.alqPick(c1, [10], 0).play, a))                                // the end of the only way there
})

test("with optional capture, stopping after a jump is chosen by tapping its point again", () => {
  const st = alq([[22, 1], [17, 2], [7, 2], [2, 0]], { comp: false })
  const legal = B.ALQ.moves(st)
  const stop = legal.find((m) => m.t === 12 && m.c.length === 1), full = legal.find((m) => m.c.length === 2)
  assert.ok(stop && full)
  let cands = B.alqCands(legal, 22, [])
  let pk = B.alqPick(cands, [], 12)
  assert.ok(pk.path)                                                          // not played yet: it may go on
  cands = B.alqCands(legal, 22, pk.path)
  assert.deepStrictEqual(B.alqTargets(cands, pk.path).map((x) => x.t), [2])
  assert.ok(same(B.alqPick(cands, pk.path, 12).play, stop))
  assert.ok(same(B.alqPick(cands, pk.path, 2).play, full))
})

test("plain Alquerque steps are played at once", () => {
  const st = B.newAlq(true), legal = B.ALQ.moves(st)
  const m = legal[0], pk = B.alqPick(B.alqCands(legal, m.f, []), [], m.t)
  assert.ok(same(pk.play, m))
})

test("hints give a reason for each game", () => {
  const st = B.newBagh(5)
  assert.ok(B.BAGH.why(st, B.BAGH.moves(st)[0]).startsWith("It "))
  const cap = bagh([[0, 2], [1, 1], [12, 1]], { side: 2 })
  assert.strictEqual(B.BAGH.why(cap, { f: 0, t: 2, c: 1 }), "It captures a goat.")
  const a = alq([[22, 1], [17, 2], [7, 2], [4, 2]])
  assert.strictEqual(B.ALQ.why(a, B.ALQ.moves(a)[0]), "It captures several pieces.")
})

test("saved games are checked", () => {
  const good = B.newBagh(5)
  assert.ok(B.BAGH.valid(JSON.parse(JSON.stringify(good))))
  assert.ok(B.ALQ.valid(JSON.parse(JSON.stringify(B.newAlq(false)))))
  const bad = [
    Object.assign({}, good, { b: good.b.slice(0, 24) }), Object.assign({}, good, { hand: 19 }), Object.assign({}, good, { side: 3 }),
    Object.assign({}, good, { need: 7 }), Object.assign({}, good, { cap: 5 }), Object.assign({}, good, { seen: [] }), Object.assign({}, good, { seen: null }),
    Object.assign({}, good, { b: good.b.map((x) => (x === 2 ? 3 : x)) }), Object.assign({}, good, { hand: "20" })
  ]
  for (const o of bad) assert.ok(!B.BAGH.valid(o), JSON.stringify(o).slice(0, 80))
  const a = B.newAlq(true)
  const badA = [Object.assign({}, a, { b: a.b.slice(1) }), Object.assign({}, a, { side: 0 }), Object.assign({}, a, { q: -1 }), Object.assign({}, a, { q: 1.5 }),
    Object.assign({}, a, { comp: "yes" }), Object.assign({}, a, { b: Array(25).fill(1) }), Object.assign({}, a, { b: Array(25).fill(0) })]
  for (const o of badA) assert.ok(!B.ALQ.valid(o))
  assert.strictEqual(GS.parse("junk", B.BAGH.valid), null)
})
