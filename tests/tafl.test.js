const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const T = load("Tafl")
const GS = load("GameSave")

const at = (n, r, c) => r * n + c
// A position on the 7, 9 or 11 board: side to move, newState options, pieces a / d as [row, col] lists and k = [row, col].
function pos(n, side, opts, pieces) {
    const st = T.newState(Object.assign({ board: { 7: "brandubh", 9: "tablut", 11: "copenhagen" }[n] }, opts))
    st.b = st.b.map(() => 0)
    for (const [r, c] of pieces.a || []) st.b[at(n, r, c)] = 1
    for (const [r, c] of pieces.d || []) st.b[at(n, r, c)] = 2
    st.k = at(n, pieces.k[0], pieces.k[1])
    st.b[st.k] = 3
    st.na = (pieces.a || []).length; st.nd = (pieces.d || []).length
    st.side = side
    return st
}
const mv = (n, r1, c1, r2, c2) => ({ f: at(n, r1, c1), t: at(n, r2, c2) })
const legal = (st, m) => T.moves(st).some(x => x.f === m.f && x.t === m.t)
const cells = (n, list) => list.map(([r, c]) => at(n, r, c)).sort((x, y) => x - y)

test("start positions have the right pieces and are symmetric", () => {
    const want = { brandubh: [7, 8, 4], tablut: [9, 16, 8], copenhagen: [11, 24, 12] }
    for (const [name, [n, a, d]] of Object.entries(want)) {
        const st = T.newState({ board: name })
        assert.equal(st.n, n)
        assert.equal(st.b.filter(v => v === 1).length, a)
        assert.equal(st.b.filter(v => v === 2).length, d)
        assert.equal(st.k, T.throne(st))
        assert.equal(st.b[st.k], 3)
        assert.equal(st.side, 1)
        for (let r = 0; r < n; r++) for (let c = 0; c < n; c++) assert.equal(st.b[at(n, r, c)], st.b[at(n, c, n - 1 - r)])
    }
})

test("the usual king-capture rule depends on the board unless the option sets it", () => {
    assert.equal(T.newState({ board: "brandubh" }).cap, 2)
    assert.equal(T.newState({ board: "tablut" }).cap, 4)
    assert.equal(T.newState({ board: "copenhagen" }).cap, 4)
    assert.equal(T.newState({ board: "copenhagen", cap: 2 }).cap, 2)
    assert.equal(T.newState({ board: "brandubh", cap: 4 }).cap, 4)
})

test("pieces slide like rooks, stop at the first piece, and may not enter the corners", () => {
    const st = pos(7, 1, {}, { a: [[0, 1]], d: [[3, 1]], k: [5, 5] })
    assert.deepEqual(T.movesFrom(st, at(7, 0, 1)).sort((x, y) => x - y),
                     cells(7, [[0, 2], [0, 3], [0, 4], [0, 5], [1, 1], [2, 1]]))
})

test("only the king may stop on the throne; others may pass over it when it is empty", () => {
    const st = pos(7, 1, {}, { a: [[3, 0]], k: [6, 6] })
    assert.deepEqual(T.movesFrom(st, at(7, 3, 0)).sort((x, y) => x - y),
                     cells(7, [[1, 0], [2, 0], [4, 0], [5, 0], [3, 1], [3, 2], [3, 4], [3, 5], [3, 6]]))
    const king = pos(7, 2, {}, { k: [3, 0] })
    assert.ok(T.movesFrom(king, at(7, 3, 0)).includes(at(7, 3, 3)))
    const occupied = pos(7, 1, {}, { a: [[3, 0]], k: [3, 3] })
    assert.deepEqual(T.movesFrom(occupied, at(7, 3, 0)).sort((x, y) => x - y), cells(7, [[1, 0], [2, 0], [4, 0], [5, 0], [3, 1], [3, 2]]))
})

test("the king may stop on a corner, a defender may not", () => {
    const st = pos(7, 2, {}, { d: [[0, 3]], k: [6, 3] })
    assert.ok(!T.movesFrom(st, at(7, 0, 3)).includes(0))
    assert.ok(T.movesFrom(st, at(7, 6, 3)).includes(at(7, 6, 0)))
})

test("a piece is captured between two enemies, by the move that closes the sandwich", () => {
    const st = pos(7, 1, {}, { a: [[2, 1], [5, 3]], d: [[2, 2]], k: [6, 6] })
    const s = T.apply(st, mv(7, 5, 3, 2, 3))
    assert.equal(s.b[at(7, 2, 2)], 0)
    assert.equal(s.nd, 0)
    assert.equal(st.b[at(7, 2, 2)], 2)              // apply leaves the old position alone
    assert.equal(st.nd, 1)
    assert.equal(s.side, 2)
})

test("one attacker beside a defender is no capture; walking between two enemies is safe", () => {
    const one = pos(7, 1, {}, { a: [[5, 2]], d: [[2, 2]], k: [6, 6] })
    assert.equal(T.apply(one, mv(7, 5, 2, 3, 2)).nd, 1)
    const walk = pos(7, 2, {}, { a: [[2, 1], [2, 3]], d: [[5, 2]], k: [6, 6] })
    const s = T.apply(walk, mv(7, 5, 2, 2, 2))
    assert.equal(s.b[at(7, 2, 2)], 2)
    assert.equal(s.na, 2)
})

test("one move can capture two pieces", () => {
    const st = pos(7, 2, {}, { a: [[2, 1], [1, 2]], d: [[2, 0], [0, 2], [5, 2]], k: [6, 6] })
    const s = T.apply(st, mv(7, 5, 2, 2, 2))
    assert.equal(s.na, 0)
    assert.equal(s.b[at(7, 2, 1)] + s.b[at(7, 1, 2)], 0)
})

test("the empty throne and the corners are hostile", () => {
    // a defender beside the empty throne falls to one attacker on its far side
    const d = pos(7, 1, {}, { a: [[1, 0]], d: [[2, 3]], k: [6, 6] })
    assert.equal(T.apply(d, mv(7, 1, 0, 1, 3)).nd, 0)
    // an attacker beside the empty throne falls to one defender
    const a = pos(7, 2, {}, { a: [[3, 2]], d: [[5, 1]], k: [6, 6] })
    assert.equal(T.apply(a, mv(7, 5, 1, 3, 1)).na, 0)
    // an attacker beside a corner falls to one defender, but only where corners are special
    const c = pos(9, 2, {}, { a: [[0, 1]], d: [[5, 2]], k: [6, 6] })
    assert.equal(T.apply(c, mv(9, 5, 2, 0, 2)).na, 0)
    const e = pos(9, 2, { edge: true }, { a: [[0, 1]], d: [[5, 2]], k: [6, 6] })
    assert.equal(T.apply(e, mv(9, 5, 2, 0, 2)).na, 1)
    // with the king on the throne, the throne is no jaw against an attacker unless the king is armed
    const k = (armed) => pos(7, 2, { armed }, { a: [[3, 4]], d: [[0, 5]], k: [3, 3] })
    assert.equal(T.apply(k(true), mv(7, 0, 5, 3, 5)).na, 0)
    assert.equal(T.apply(k(false), mv(7, 0, 5, 3, 5)).na, 1)
})

test("the king captures by moving when armed, and not when unarmed", () => {
    const st = (armed) => pos(7, 2, { armed }, { a: [[1, 4]], d: [[1, 5]], k: [1, 0] })
    assert.equal(T.apply(st(true), mv(7, 1, 0, 1, 3)).na, 0)
    assert.equal(T.apply(st(false), mv(7, 1, 0, 1, 3)).na, 1)
})

test("king escapes to a corner and wins at once", () => {
    const st = pos(7, 2, {}, { a: [[0, 3]], k: [6, 3] })
    assert.equal(T.winner(st), 0)
    const s = T.apply(st, mv(7, 6, 3, 6, 0))
    assert.equal(s.win, 2)
    assert.equal(T.winner(s), 2)
    assert.equal(T.apply(st, mv(7, 6, 3, 5, 3)).win, 0)
})

test("Tablut edge escape: any edge square wins; with the corner rule only a corner does", () => {
    const edge = pos(9, 2, { edge: true }, { a: [[8, 0]], k: [4, 4] })
    assert.equal(edge.edge, true)
    assert.equal(T.apply(edge, mv(9, 4, 4, 0, 4)).win, 2)
    const corner = pos(9, 2, {}, { a: [[8, 0]], k: [4, 4] })
    assert.equal(T.apply(corner, mv(9, 4, 4, 0, 4)).win, 0)
    // the option only exists on Tablut, and in the edge variant corners are ordinary squares
    assert.equal(T.newState({ board: "brandubh", edge: true }).edge, false)
    assert.ok(T.movesFrom(pos(9, 1, { edge: true }, { a: [[0, 3]], k: [4, 4] }), at(9, 0, 3)).includes(0))
    assert.ok(!T.movesFrom(pos(9, 1, {}, { a: [[0, 3]], k: [4, 4] }), at(9, 0, 3)).includes(0))
})

test("king captured by 2 sides away from the throne, or by 4 when the option says so", () => {
    const two = pos(7, 1, {}, { a: [[1, 0], [1, 3]], k: [1, 2] })
    assert.equal(two.cap, 2)
    assert.equal(T.apply(two, mv(7, 1, 0, 1, 1)).win, 1)
    const four = pos(7, 1, { cap: 4 }, { a: [[1, 0], [1, 3]], k: [1, 2] })
    assert.equal(T.apply(four, mv(7, 1, 0, 1, 1)).win, 0)
    const all = pos(7, 1, { cap: 4 }, { a: [[1, 0], [1, 3], [0, 2], [2, 2]], k: [1, 2] })
    assert.equal(T.apply(all, mv(7, 1, 0, 1, 1)).win, 1)
})

test("king beside the throne needs three attackers, on the throne four", () => {
    const beside = pos(7, 1, {}, { a: [[3, 0], [2, 2]], k: [3, 2] })
    assert.equal(T.apply(beside, mv(7, 3, 0, 3, 1)).win, 0)            // attacker + empty throne alone: not enough
    const three = pos(7, 1, {}, { a: [[3, 0], [2, 2], [4, 2]], k: [3, 2] })
    assert.equal(T.apply(three, mv(7, 3, 0, 3, 1)).win, 1)
    const on3 = pos(7, 1, {}, { a: [[2, 3], [3, 2], [3, 6]], k: [3, 3] })
    assert.equal(T.apply(on3, mv(7, 3, 6, 3, 4)).win, 0)
    const on4 = pos(7, 1, {}, { a: [[2, 3], [4, 3], [3, 2], [3, 6]], k: [3, 3] })
    assert.equal(T.apply(on4, mv(7, 3, 6, 3, 4)).win, 1)
})

test("the board edge does not help take the king under the 4-side rule, but two attackers along the edge do under 2", () => {
    const mk = (cap) => pos(7, 1, { cap }, { a: [[0, 2], [1, 3], [4, 4]], k: [0, 3] })
    assert.equal(T.apply(mk(4), mv(7, 4, 4, 0, 4)).win, 0)
    assert.equal(T.apply(mk(2), mv(7, 4, 4, 0, 4)).win, 1)
})

test("a side with no legal move loses", () => {
    const stuck = pos(7, 2, {}, { a: [[0, 2], [0, 4], [1, 3]], k: [0, 3] })
    assert.equal(T.moves(stuck).length, 0)
    assert.equal(T.winner(stuck), 1)
    assert.equal(T.winner(T.newState({ board: "brandubh" })), 0)
})

test("key tells positions and sides to move apart", () => {
    const a = T.newState({ board: "brandubh" })
    const b = T.apply(a, T.moves(a)[0])
    assert.notEqual(T.key(a), T.key(b))
    assert.equal(T.key(a), T.key(T.clone(a)))
    const c = T.clone(a); c.side = 2
    assert.notEqual(T.key(a), T.key(c))
})

test("threatened lists the pieces the other side could take next", () => {
    const st = pos(7, 1, {}, { a: [[1, 0], [5, 2]], d: [[1, 1], [5, 5]], k: [3, 3] })
    const before = JSON.stringify(st)
    assert.deepEqual(T.threatened(st, 2), [at(7, 1, 1)])            // (5,2) -> (1,2) sandwiches it with (1,0)
    assert.equal(JSON.stringify(st), before)
    const lone = pos(7, 1, {}, { a: [[1, 0]], d: [[5, 5]], k: [3, 3] })
    assert.deepEqual(T.threatened(lone, 2), [])
})

test("the computer takes a win in one, and blocks a loss in one", () => {
    const win = pos(7, 2, {}, { a: [[0, 3]], k: [6, 3] })
    for (const lv of [1, 2]) assert.equal(T.apply(win, T.choose(win, lv)).win, 2)
    // the king on the bottom edge threatens (6,6); the only block is (3,5) -> (6,5)
    const blk = pos(7, 1, {}, { a: [[6, 1], [3, 5]], k: [6, 3] })
    for (const lv of [1, 2]) {
        const after = T.apply(blk, T.choose(blk, lv))
        assert.ok(!T.moves(after).some(m => T.apply(after, m).win === 2), `level ${lv} left the escape open`)
    }
})

test("the computer sees a fork: a king move that threatens two corners", () => {
    const st = pos(7, 2, {}, { a: [[2, 2], [2, 4]], d: [[1, 3]], k: [5, 3] })
    const after = T.apply(st, T.choose(st, 2))
    assert.ok(T.moves(after).every(r => { const s = T.apply(after, r); return s.win === 1 || T.moves(s).some(m => T.apply(s, m).win === 2) }))
})

test("the computer never plays an illegal move, in games on every board", () => {
    for (const [board, edge] of [["brandubh", false], ["tablut", true], ["tablut", false], ["copenhagen", false]]) {
        for (let g = 0; g < 2; g++) {
            let st = T.newState({ board, edge })
            for (let ply = 0; ply < 80 && !T.winner(st); ply++) {
                const lv = (ply + g) % 2
                const m = T.search(st, { depth: lv + 1, ms: 25, slip: lv === 0 ? 0.3 : 0 })
                assert.ok(legal(st, m), `illegal ${JSON.stringify(m)} on ${board}`)
                st = T.apply(st, m)
                assert.equal(st.b.filter(v => v === 1).length, st.na)
                assert.equal(st.b.filter(v => v === 2).length, st.nd)
                assert.equal(st.b[st.k], 3)
            }
        }
    }
})

test("the search leaves the position it was given untouched", () => {
    const st = T.newState({ board: "tablut" })
    const before = JSON.stringify(st)
    T.search(st, { depth: 3, ms: 150, slip: 0 })
    assert.equal(JSON.stringify(st), before)
})

function rng(seed) { let x = seed; return () => (x = (x * 1664525 + 1013904223) % 4294967296) / 4294967296 }
// a position some plies into a game, played with a fixed seed
function played(board, plies, seed, opts) {
    const g = rng(seed); let st = T.newState(Object.assign({ board }, opts))
    for (let i = 0; i < plies && !T.winner(st); i++) { const m = T.moves(st); st = T.apply(st, m[Math.floor(g() * m.length)]) }
    return st
}
const same = (a, b) => a.f === b.f && a.t === b.t

test("a search cut into tiny slices returns the same move as one run", () => {
    for (const [board, plies, depth] of [["brandubh", 0, 5], ["brandubh", 9, 5], ["tablut", 6, 4], ["tablut", 14, 4], ["copenhagen", 0, 4], ["copenhagen", 11, 3]]) {
        const st = played(board, plies, 7 + plies)
        const whole = T.search(st, { depth, ms: 1e9, slip: 0, rnd: rng(3) })
        for (const nodes of [97, 1500]) {
            const S = T.newSearch(st, { depth, ms: 1e9, slip: 0, rnd: rng(3) })
            let steps = 0
            while (!T.stepSearch(S, 0, nodes)) steps++
            assert.ok(steps >= 1, "was actually sliced")
            assert.ok(same(whole, T.searchMove(S)), `${board} ${plies} slices of ${nodes} nodes`)
        }
    }
})

test("the search finds a move whose value is the best one (checked against plain minimax)", () => {
    const WIN = 100000
    const val = (st, depth, ply) => {
        if (depth <= 0) return st.side === 1 ? T.evaluate(st) : -T.evaluate(st)
        const ms = T.moves(st)
        if (!ms.length) return -(WIN - ply)
        let best = -Infinity
        for (const m of ms) { const s = T.apply(st, m); best = Math.max(best, s.win ? WIN - ply : -val(s, depth - 1, ply + 1)) }
        return best
    }
    for (const [plies, seed, depth] of [[0, 1, 3], [10, 2, 3], [17, 5, 3], [25, 8, 4]]) {
        const st = played("brandubh", plies, seed)
        if (T.winner(st)) continue
        const root = T.moves(st).map(m => { const s = T.apply(st, m); return { m, v: s.win ? WIN : -val(s, depth - 1, 1) } })
        const top = Math.max(...root.map(r => r.v))
        const got = T.search(st, { depth, ms: 1e9, slip: 0, rnd: rng(plies + 1) })
        assert.equal(root.find(r => same(r.m, got)).v, top, `plies ${plies}`)
    }
})

test("sliced thinking: no slice is longer than ~60 ms, and the total time stays in the level's budget", () => {
    for (const board of ["brandubh", "tablut", "copenhagen"]) {
        for (const st of [T.newState({ board }), played(board, 12, 4)]) {
            const S = T.newSearch(st, { depth: 12, ms: 500, slip: 0 })
            let worst = 0, total = 0
            while (true) {
                const t = Date.now(), done = T.stepSearch(S, 30)
                const d = Date.now() - t; worst = Math.max(worst, d); total += d
                if (done) break
            }
            assert.ok(worst < 60, `${board}: a slice took ${worst} ms`)
            assert.ok(total < 500 + 60, `${board}: ${total} ms in all`)
            assert.ok(legal(st, T.searchMove(S)))
        }
    }
})

test("every level has a bigger budget and depth than the one below, and the time is spread over slices", () => {
    const L = T.LEVELS
    assert.ok(L[0].ms < L[1].ms && L[1].ms < L[2].ms && L[0].depth < L[1].depth && L[1].depth < L[2].depth)
    assert.equal(T.levelOf("easy"), 0); assert.equal(T.levelOf("normal"), 1); assert.equal(T.levelOf("hard"), 2)
    assert.equal(T.levelOf(2), 2); assert.equal(T.levelOf(undefined), 1)
})

test("Copenhagen: a depth 4 search is cheap now (ordering and a transposition table)", () => {
    const st = T.newState({ board: "copenhagen" }), mid = played("copenhagen", 14, 9)
    for (const s of [st, mid]) {
        const t = Date.now()
        T.search(s, { depth: 4, ms: 1e9, slip: 0 })
        assert.ok(Date.now() - t < 300, "depth 4 took " + (Date.now() - t))
    }
})

test("Hard beats Normal (Brandubh, both sides, a few games)", () => {
    let hard = 0, games = 0
    for (let k = 0; k < 8; k++) {
        const hardSide = k % 2 ? 1 : 2, g = rng(100 + k)
        let st = T.newState({ board: "brandubh" })
        for (let ply = 0; ply < 6; ply++) { const m = T.moves(st); st = T.apply(st, m[Math.floor(g() * m.length)]) }   // a different opening each game
        for (let ply = 0; ply < 160 && !T.winner(st); ply++) {
            const o = st.side === hardSide ? { depth: 5, ms: 1e9, slip: 0 } : { depth: 2, ms: 1e9, slip: 0 }
            st = T.apply(st, T.search(st, Object.assign(o, { rnd: g })))
        }
        const w = T.winner(st)
        games++
        if (w === hardSide) hard++
        else if (w) hard--
    }
    assert.ok(hard >= 3, `hard scored ${hard} over ${games} games`)
})

test("the hint can be thought out in slices too", () => {
    const st = played("copenhagen", 10, 6)
    const S = T.newSearch(st, T.HINT)
    let worst = 0
    while (true) { const t = Date.now(), d = T.stepSearch(S, 30); worst = Math.max(worst, Date.now() - t); if (d) break }
    assert.ok(worst < 60)
    const h = T.hintFor(st, T.searchMove(S))
    assert.ok(legal(st, h.m)); assert.ok(h.why.length > 5)
})

test("Copenhagen: the attackers win by closing a ring round every defender", () => {
    const ring = [[3, 5], [4, 4], [4, 6], [5, 3], [5, 7], [6, 4], [6, 6]]
    const st = pos(11, 1, {}, { a: ring.concat([[7, 0]]), d: [[5, 4]], k: [5, 5] })
    const after = T.apply(st, mv(11, 7, 0, 7, 5))
    assert.equal(after.win, 1)
    assert.equal(T.winner(after), 1)
    assert.ok(T.encircled(after))
    // a gap in the ring: no win
    const gap = pos(11, 1, {}, { a: ring.concat([[7, 0]]), d: [[5, 4]], k: [5, 5] })
    assert.equal(T.apply(gap, mv(11, 7, 0, 7, 4)).win, 0)
    // one defender still outside the ring (or on the edge): no win
    const out = pos(11, 1, {}, { a: ring.concat([[7, 0]]), d: [[5, 4], [9, 9]], k: [5, 5] })
    assert.equal(T.apply(out, mv(11, 7, 0, 7, 5)).win, 0)
    const edge = pos(11, 1, {}, { a: ring.concat([[7, 0]]), d: [[5, 4], [0, 8]], k: [5, 5] })
    assert.equal(T.apply(edge, mv(11, 7, 0, 7, 5)).win, 0)
    // undo takes it back
    const u = T.clone(st); assert.equal(u.win, 0)
    // not a rule of Tablut or Brandubh
    const tab = pos(9, 1, {}, { a: [[2, 4], [3, 3], [3, 5], [4, 2], [4, 6], [5, 3], [5, 5], [6, 0]], d: [[4, 3]], k: [4, 4] })
    assert.equal(T.apply(tab, mv(9, 6, 0, 6, 4)).win, 0)
    assert.equal(T.encircled(T.newState({ board: "copenhagen" })), false)
})

test("repetition: a draw on Brandubh and Tablut, a loss for the defenders on Copenhagen", () => {
    for (const [board, want] of [["brandubh", 5], ["tablut", 5], ["copenhagen", 6]]) {
        const st = T.newState({ board }), k = T.key(st)
        assert.equal(T.repetition(st, [k, "x", k]), 0)
        assert.equal(T.repetition(st, [k, "x", k, "y", k]), want, board)
    }
})

test("hint explains a winning move", () => {
    const win = pos(7, 2, {}, { a: [[0, 3]], k: [6, 3] })
    const h = T.hint(win)
    assert.equal(T.apply(win, h.m).win, 2)
    assert.match(h.why, /wins/)
})

test("validGame accepts a fresh game and rejects junk", () => {
    const good = { st: T.newState({ board: "copenhagen" }), hist: [], you: 1, last: null }
    assert.ok(GS.parse(JSON.stringify(good), T.validGame))
    const bad = (f) => { const o = JSON.parse(JSON.stringify(good)); f(o); return GS.parse(JSON.stringify(o), T.validGame) }
    assert.equal(bad(o => { o.st.n = 8 }), null)
    assert.equal(bad(o => { o.st.b.pop() }), null)
    assert.equal(bad(o => { o.st.b[0] = 7 }), null)
    assert.equal(bad(o => { o.st.b[o.st.k] = 0 }), null)
    assert.equal(bad(o => { o.st.side = 3 }), null)
    assert.equal(bad(o => { o.st.cap = 3 }), null)
    assert.equal(bad(o => { o.you = 5 }), null)
    assert.equal(bad(o => { o.hist = "x" }), null)
    assert.equal(bad(o => { o.last = { f: 0, t: 500 } }), null)
    assert.ok(bad(o => { o.last = { f: 3, t: 4 } }))
    assert.equal(bad(o => { o.st.na = 3 }), null)
    assert.equal(bad(o => { delete o.st }), null)
    assert.equal(GS.parse("{not json", T.validGame), null)
    assert.equal(GS.parse("", T.validGame), null)
})
