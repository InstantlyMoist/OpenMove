.pragma library
// Hnefatafl rules and search: Brandubh 7x7, Tablut 9x9, Copenhagen 11x11.
// A board is a flat array of n*n cells (index = row * n + col) holding 0 empty, 1 attacker, 2 defender, 3 king.
// Attackers (1) move first. Left out on purpose: Copenhagen shieldwall captures and edge forts.
// Copenhagen only: the attackers also win by closing a ring around every defender, and a threefold repetition loses for the defenders.
var ATT = 1, DEF = 2, KING = 3
var WIN = 100000
var DIRS = [[-1, 0], [1, 0], [0, -1], [0, 1]]

// starting squares as [row, col]; the king starts on the throne in the middle
var LAYOUT = {
    brandubh: { n: 7, cap: 2,
        a: [[0, 3], [1, 3], [5, 3], [6, 3], [3, 0], [3, 1], [3, 5], [3, 6]],
        d: [[2, 3], [4, 3], [3, 2], [3, 4]] },
    tablut: { n: 9, cap: 4,
        a: [[0, 3], [0, 4], [0, 5], [1, 4], [8, 3], [8, 4], [8, 5], [7, 4], [3, 0], [4, 0], [5, 0], [4, 1], [3, 8], [4, 8], [5, 8], [4, 7]],
        d: [[2, 4], [3, 4], [5, 4], [6, 4], [4, 2], [4, 3], [4, 5], [4, 6]] },
    copenhagen: { n: 11, cap: 4,
        a: [[0, 3], [0, 4], [0, 5], [0, 6], [0, 7], [1, 5], [10, 3], [10, 4], [10, 5], [10, 6], [10, 7], [9, 5],
            [3, 0], [4, 0], [5, 0], [6, 0], [7, 0], [5, 1], [3, 10], [4, 10], [5, 10], [6, 10], [7, 10], [5, 9]],
        d: [[3, 5], [4, 4], [4, 5], [4, 6], [5, 3], [5, 4], [5, 6], [5, 7], [6, 4], [6, 5], [6, 6], [7, 5]] }
}

// How hard each level thinks: search depth cap, total thinking time (ms, spread over many small slices), and the chance of a random slip
var LEVELS = [{ depth: 2, ms: 300, slip: 0.2 }, { depth: 4, ms: 1500, slip: 0 }, { depth: 12, ms: 4000, slip: 0 }]

function other(side) { return side === ATT ? DEF : ATT }

// o: { board, armed, cap (0 = the board's usual rule, 2 or 4), edge (Tablut only: the king escapes on any edge) }
function newState(o) {
    var L = LAYOUT[o.board] || LAYOUT.brandubh, n = L.n, b = []
    for (var i = 0; i < n * n; i++) b.push(0)
    L.a.forEach(function (p) { b[p[0] * n + p[1]] = ATT })
    L.d.forEach(function (p) { b[p[0] * n + p[1]] = DEF })
    var th = (n >> 1) * n + (n >> 1)
    b[th] = KING
    return { n: n, edge: o.board === "tablut" && !!o.edge, armed: o.armed !== false, cap: o.cap === 2 || o.cap === 4 ? o.cap : L.cap,
             b: b, side: ATT, win: 0, k: th, na: L.a.length, nd: L.d.length }
}

function clone(st) {
    return { n: st.n, edge: st.edge, armed: st.armed, cap: st.cap, b: st.b.slice(), side: st.side, win: st.win, k: st.k, na: st.na, nd: st.nd }
}

function throne(st) { return (st.n >> 1) * st.n + (st.n >> 1) }
function isCorner(st, i) { var r = (i / st.n) | 0, c = i % st.n, e = st.n - 1; return (r === 0 || r === e) && (c === 0 || c === e) }
// where the king wins: any edge square in the edge variant, else a corner
function isGoal(st, i) {
    if (!st.edge) return isCorner(st, i)
    var r = (i / st.n) | 0, c = i % st.n; return r === 0 || c === 0 || r === st.n - 1 || c === st.n - 1
}
// empty squares that count as an enemy when they close a sandwich
function isHostile(st, i) { return i === throne(st) || (!st.edge && isCorner(st, i)) }

// All legal moves of the side to move, as numbers from * 128 + to. Only the king may stop on the throne or a corner
// (the corners are ordinary squares in the edge variant); anyone may pass over the empty throne.
function gen(st) {
    var n = st.n, b = st.b, out = [], th = throne(st)
    for (var f = 0; f < b.length; f++) {
        var p = b[f]
        if (p === 0 || (p === ATT ? ATT : DEF) !== st.side) continue
        var r = (f / n) | 0, c = f % n
        for (var d = 0; d < 4; d++) {
            var rr = r + DIRS[d][0], cc = c + DIRS[d][1]
            while (rr >= 0 && rr < n && cc >= 0 && cc < n) {
                var t = rr * n + cc
                if (b[t] !== 0) break
                if (p === KING || (t !== th && (st.edge || !isCorner(st, t)))) out.push(f * 128 + t)
                rr += DIRS[d][0]; cc += DIRS[d][1]
            }
        }
    }
    return out
}

function moves(st) { return gen(st).map(function (m) { return { f: m >> 7, t: m & 127 } }) }
function movesFrom(st, f) { return moves(st).filter(function (m) { return m.f === f }).map(function (m) { return m.t }) }

// Is the king taken? Hostile = an attacker, or the empty throne, or an empty corner. On or next to the throne, or with
// cap 4, all four sides must be hostile; otherwise (cap 2) two opposite sides are enough. The edge never helps.
function kingTaken(st) {
    var n = st.n, k = st.k, r = (k / n) | 0, c = k % n, th = throne(st)
    var h = DIRS.map(function (d) {
        var rr = r + d[0], cc = c + d[1]
        if (rr < 0 || rr >= n || cc < 0 || cc >= n) return false
        var i = rr * n + cc, q = st.b[i]
        return q === ATT || (q === 0 && isHostile(st, i))
    })
    var tr = (th / n) | 0, near = Math.abs(tr - r) + Math.abs(tr - c) <= 1
    if (near || st.cap === 4) return h[0] && h[1] && h[2] && h[3]
    return (h[0] && h[1]) || (h[2] && h[3])
}

// Plays f -> t on st in place and returns what undo() needs. Sets st.win when the king escapes or is taken.
function doMove(st, f, t) {
    var n = st.n, b = st.b, p = b[f], me = p === ATT ? ATT : DEF
    var u = { f: f, t: t, p: p, caps: [], win: st.win }
    b[f] = 0; b[t] = p
    if (p === KING) st.k = t
    if (p !== KING || st.armed) {
        var r = (t / n) | 0, c = t % n
        for (var d = 0; d < 4; d++) {
            var r1 = r + DIRS[d][0], c1 = c + DIRS[d][1], r2 = r1 + DIRS[d][0], c2 = c1 + DIRS[d][1]
            if (r2 < 0 || r2 >= n || c2 < 0 || c2 >= n) continue
            var i1 = r1 * n + c1, i2 = r2 * n + c2, q = b[i1]
            if (q === 0 || q === KING || (q === ATT) === (me === ATT)) continue
            var z = b[i2]
            var back = me === ATT ? z === ATT : (z === DEF || (z === KING && st.armed))
            if (back || (z === 0 && isHostile(st, i2))) {
                u.caps.push(i1); b[i1] = 0
                if (q === ATT) st.na--; else st.nd--
            }
        }
    }
    if (me === ATT && Math.abs(((st.k / n) | 0) - ((t / n) | 0)) + Math.abs(st.k % n - t % n) === 1 && kingTaken(st)) st.win = ATT
    if (p === KING && isGoal(st, t)) st.win = DEF
    if (me === ATT && !st.win && st.n === 11 && ringable(st, t) && encircled(st)) st.win = ATT
    st.side = other(st.side)
    return u
}

// Copenhagen: have the attackers closed a ring (squares touching at a corner count) around every defender and the king?
// A ring just closed must run through the attacker that moved to t, so that needs two attacker neighbours (8 directions).
function ringable(st, t) {
    var n = st.n, r = (t / n) | 0, c = t % n, k = 0
    for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) {
        var rr = r + dr, cc = c + dc
        if ((dr || dc) && rr >= 0 && rr < n && cc >= 0 && cc < n && st.b[rr * n + cc] === ATT) k++
    }
    return k >= 2
}
// No defender or king can walk to the edge over squares that are not attackers
function encircled(st) {
    var n = st.n, b = st.b, seen = new Uint8Array(n * n), stack = [], i
    for (i = 0; i < n * n; i++) {
        var r = (i / n) | 0, c = i % n
        if ((r === 0 || c === 0 || r === n - 1 || c === n - 1) && b[i] !== ATT) { seen[i] = 1; stack.push(i) }
    }
    while (stack.length) {
        i = stack.pop()
        if (b[i] === DEF || b[i] === KING) return false
        var r0 = (i / n) | 0, c0 = i % n
        for (var d = 0; d < 4; d++) {
            var rr = r0 + DIRS[d][0], cc = c0 + DIRS[d][1]
            if (rr < 0 || rr >= n || cc < 0 || cc >= n) continue
            var j = rr * n + cc
            if (!seen[j] && b[j] !== ATT) { seen[j] = 1; stack.push(j) }
        }
    }
    return true
}

function undo(st, u) {
    var b = st.b, me = u.p === ATT ? ATT : DEF
    b[u.t] = 0; b[u.f] = u.p
    if (u.p === KING) st.k = u.f
    for (var j = 0; j < u.caps.length; j++) {
        // a captured piece belongs to the other side; the king is never captured this way
        if (me === ATT) { b[u.caps[j]] = DEF; st.nd++ } else { b[u.caps[j]] = ATT; st.na++ }
    }
    st.win = u.win; st.side = me
}

// The state after move m = { f, t }, a new object (st is left alone).
function apply(st, m) { var s = clone(st); doMove(s, m.f, m.t); return s }

// 0 while the game goes on, else the winning side. A side with no legal move loses.
function winner(st) {
    if (st.win) return st.win
    return gen(st).length ? 0 : other(st.side)
}

// A string for the position and who moves, used to spot repetition.
function key(st) { return st.b.join("") + st.side }
// What the position history says: 0 play on, 5 draw (the same position three times), 6 Copenhagen: that repetition loses for the defenders
function repetition(st, hist) {
    var k = key(st), n = 0
    for (var i = 0; i < hist.length; i++) if (hist[i] === k) n++
    return n < 3 ? 0 : st.n === 11 ? 6 : 5
}

// Pieces of `side` that the other side could capture with its next move (cell indexes).
function threatened(st, side) {
    var s = clone(st), hit = {}
    s.side = other(side); s.win = 0
    gen(s).forEach(function (m) {
        var u = doMove(s, m >> 7, m & 127)
        u.caps.forEach(function (i) { hit[i] = 1 })
        if (s.win === ATT && side === DEF) hit[s.k] = 1
        undo(s, u)
    })
    return Object.keys(hit).map(Number)
}

// ── search ────────────────────────────────────────────────────────────────────

// Static value for the attackers (positive is good for them).
function evaluate(st) {
    var n = st.n, b = st.b, k = st.k, r = (k / n) | 0, c = k % n, e = n - 1
    var s = 120 * st.na - 200 * st.nd
    var open = 0, reach = 0, around = 0
    for (var d = 0; d < 4; d++) {
        var rr = r + DIRS[d][0], cc = c + DIRS[d][1], last = -1
        if (rr >= 0 && rr < n && cc >= 0 && cc < n && b[rr * n + cc] === ATT) around++
        while (rr >= 0 && rr < n && cc >= 0 && cc < n && b[rr * n + cc] === 0) {
            last = rr * n + cc; reach++
            rr += DIRS[d][0]; cc += DIRS[d][1]
        }
        if (last >= 0 && isGoal(st, last)) open++
    }
    s -= open * 600 + reach * 3
    s += around * 30
    var dist = st.edge ? Math.min(r, c, e - r, e - c) : Math.min(r, e - r) + Math.min(c, e - c)
    s += dist * 12
    if (!st.edge) {
        // attackers beside a corner shut it
        var g = [1, n, e - 1, n + e, n * e - n, n * e + 1, n * n - 2, n * n - 1 - n]
        for (var j = 0; j < 8; j++) if (b[g[j]] === ATT) s += 25
    }
    return s
}

// Zobrist keys (two independent 32-bit tables) for the transposition table: index piece * 128 + cell, side at ZSIDE.
var ZSIDE = 508
var Z1 = new Int32Array(512), Z2 = new Int32Array(512)
;(function () {
    var x = 2463534242
    function next() { x ^= x << 13; x ^= x >>> 17; x ^= x << 5; return x | 0 }
    for (var i = 0; i < 512; i++) { Z1[i] = next(); Z2[i] = next() }
})()
function hashOf(st, Z) {
    var h = st.side === DEF ? Z[ZSIDE] : 0
    for (var i = 0; i < st.b.length; i++) if (st.b[i]) h ^= Z[st.b[i] * 128 + i]
    return h
}
// hash after move u (as returned by doMove) from the hash before it
function hashMove(h, Z, u) {
    var p = u.p, x = h ^ Z[p * 128 + u.f] ^ Z[p * 128 + u.t] ^ Z[ZSIDE]
    if (u.caps.length) { var ct = p === ATT ? DEF : ATT; for (var j = 0; j < u.caps.length; j++) x ^= Z[ct * 128 + u.caps[j]] }
    return x
}

// Move ordering score of move m for the side to move. The transposition-table move comes first, then captures,
// moves of the king, killer moves (quiet moves that caused a cutoff at this ply) and the history of past cutoffs.
function scoreMove(st, m, S, ply, ttm) {
    if (m === ttm) return 1e7
    var n = st.n, b = st.b, f = m >> 7, t = m & 127, p = b[f], me = p === ATT ? ATT : DEF, v = 0
    if (p === KING) {
        v += 30000
        if (isGoal(st, t)) return 9e6
    }
    var r = (t / n) | 0, c = t % n
    for (var d = 0; d < 4; d++) {
        var r1 = r + DIRS[d][0], c1 = c + DIRS[d][1]
        if (r1 < 0 || r1 >= n || c1 < 0 || c1 >= n) continue
        var q = b[r1 * n + c1]
        if (q === 0) continue
        if (q === KING) { if (me === ATT) v += 20000; continue }
        if ((q === ATT) === (me === ATT)) continue
        var r2 = r1 + DIRS[d][0], c2 = c1 + DIRS[d][1]
        if (r2 < 0 || r2 >= n || c2 < 0 || c2 >= n) continue
        var i2 = r2 * n + c2, z = b[i2]
        if ((me === ATT ? z === ATT : (z === DEF || (z === KING && st.armed))) || (z === 0 && isHostile(st, i2))) v += 60000
    }
    var k = ply * 2
    if (S.killers[k] === m) v += 50000
    else if (S.killers[k + 1] === m) v += 49000
    return v + S.hist[m]
}

// A search frame is one node of the tree: the moves still to try, the window, the best value so far. The search is a loop
// over a stack of frames (not recursion) so that it can stop between any two nodes and carry on later.
function frame() {
    return { mv: null, sc: null, n: 0, i: 0, ph: 0, u: null, m: 0, depth: 0, alpha: 0, beta: 0, a0: 0, best: 0, bm: 0, idx: 0, h1: 0, h2: 0, pick: -1 }
}
function openFrame(f, mv, sc, depth, alpha, beta, h1, h2, idx, ttm) {
    f.mv = mv; f.sc = sc; f.n = mv.length; f.i = 0; f.ph = 0; f.u = null; f.depth = depth; f.alpha = alpha; f.a0 = alpha; f.beta = beta
    f.best = -Infinity; f.bm = ttm; f.idx = idx; f.h1 = h1; f.h2 = h2; f.pick = -1
}

// Runs the current depth of the iterative deepening (S.depth) until it is finished (true) or the slice is used up (false).
function runDepth(S) {
    var st = S.s, F = S.F, ply = S.ply, f, v, i, j
    while (true) {
        f = F[ply]
        if (f.ph === 0) {
            if (f.i >= f.n) {                                   // the node is done
                if (ply === 0) { S.ply = 0; return true }
                if (f.depth < 16) {                             // remember it: flag 0 exact, 1 value is a lower bound, 2 an upper bound
                    var fl = f.best <= f.a0 ? 2 : f.best >= f.beta ? 1 : 0, sv = f.best
                    if (sv > WIN - 1000) sv += ply; else if (sv < -(WIN - 1000)) sv -= ply
                    S.k1[f.idx] = f.h1; S.k2[f.idx] = f.h2; S.tv[f.idx] = (fl << 22) | (f.depth << 18) | ((sv + 131072) & 0x3FFFF); S.tm[f.idx] = f.bm
                }
                v = -f.best
                ply--; f = F[ply]
            } else {
                if (ply > 0) {                                  // the best-scored move of those left goes next
                    var bi = f.i
                    for (j = f.i + 1; j < f.n; j++) if (f.sc[j] > f.sc[bi]) bi = j
                    var mm = f.mv[bi]; f.mv[bi] = f.mv[f.i]; f.mv[f.i] = mm; f.sc[bi] = f.sc[f.i]
                }
                f.m = f.mv[f.i]
                f.u = doMove(st, f.m >> 7, f.m & 127)
                f.ph = 1
                if (st.win) { v = WIN - ply; f.ph = 3 }
            }
        }
        if (f.ph === 1) {                                       // the move is made; enter the child node
            if ((++S.nodes & 63) === 0 && (S.nodes >= S.nodeLimit || Date.now() > S.sliceEnd)) { S.ply = ply; return false }
            var cd = f.depth - 1, c = ply + 1
            if (cd <= 0) { v = st.side === ATT ? -evaluate(st) : evaluate(st); f.ph = 3 }
            else {
                var h1 = hashMove(f.h1, Z1, f.u), h2 = hashMove(f.h2, Z2, f.u), idx = h1 & S.mask, ttm = 0, hit = false
                if (S.k1[idx] === h1 && S.k2[idx] === h2) {
                    var e = S.tv[idx]
                    ttm = S.tm[idx]
                    if (((e >> 18) & 15) === cd) {              // only an entry of exactly this depth: the value never depends on the search order
                        var tv = (e & 0x3FFFF) - 131072, tf = e >> 22
                        if (tv > WIN - 1000) tv -= c; else if (tv < -(WIN - 1000)) tv += c
                        if (tf === 0 || (tf === 1 && tv >= -f.alpha) || (tf === 2 && tv <= -f.beta)) { v = -tv; hit = true }
                    }
                }
                if (hit) f.ph = 3
                else {
                    var mv = gen(st)
                    if (!mv.length) { v = WIN - c; f.ph = 3 }
                    else {
                        var sc = new Array(mv.length)
                        for (i = 0; i < mv.length; i++) sc[i] = scoreMove(st, mv[i], S, c, ttm)
                        if (!F[c]) F[c] = frame()
                        openFrame(F[c], mv, sc, cd, -f.beta, -f.alpha, h1, h2, idx, ttm)
                        f.ph = 2; ply = c
                        continue
                    }
                }
            }
        }
        // the value v of the move f.m is known (from the mover's side): take it back and see what it did to the node
        undo(st, f.u)
        var qm = f.u.caps.length === 0
        f.u = null; f.ph = 0
        if (v > f.best) { f.best = v; f.bm = f.m; f.pick = f.i }
        if (v > f.alpha) f.alpha = v
        if (f.alpha >= f.beta) {
            if (qm && ply > 0) {
                var k = ply * 2
                if (S.killers[k] !== f.m) { S.killers[k + 1] = S.killers[k]; S.killers[k] = f.m }
                S.hist[f.m] = Math.min(S.hist[f.m] + f.depth * f.depth, 40000)
            }
            f.i = f.n
        } else f.i++
    }
}

// ── the search, resumable: newSearch() makes the state, stepSearch() works on it for a little while ──────────────
// newSearch(st, { depth, ms, slip, rnd }): iterative deepening over the root moves, best move first, a transposition
// table, killer and history ordering. ms is the total thinking time (CPU time spent in steps). Call stepSearch(S, sliceMs)
// until it returns true, then searchMove(S) is the move. A step stops between two nodes and the next one carries on
// exactly there, so the answer does not depend on the slicing. stepSearch(S, 0, nodes) slices by node count instead (tests).
function newSearch(st, opt) {
    var S = { done: false, best: null, used: 0, total: opt.ms === undefined ? Infinity : opt.ms, maxDepth: opt.depth || 1,
              nodes: 0, nodeLimit: Infinity, sliceEnd: Infinity, ply: 0 }
    var rnd = opt.rnd || Math.random, mv = gen(st)
    if (!mv.length) { S.done = true; return S }
    if (opt.slip && rnd() < opt.slip) { S.best = mv[Math.floor(rnd() * mv.length)]; S.done = true; return S }
    // shuffle first, so equal moves are chosen at random; the root order then follows the static scores
    for (var i = mv.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)), x = mv[i]; mv[i] = mv[j]; mv[j] = x }
    var size = st.n <= 7 ? 1 << 16 : 1 << 18
    S.mask = size - 1; S.k1 = new Int32Array(size); S.k2 = new Int32Array(size); S.tv = new Int32Array(size); S.tm = new Int16Array(size)
    S.killers = new Int32Array(80); S.hist = new Int32Array(128 * 128)
    S.s = clone(st); S.h1 = hashOf(st, Z1); S.h2 = hashOf(st, Z2)
    var sc = mv.map(function (m) { return scoreMove(st, m, S, 0, 0) })
    S.mv = mv.map(function (m, k) { return [m, sc[k], k] }).sort(function (a, b) { return b[1] - a[1] || a[2] - b[2] }).map(function (a) { return a[0] })
    S.best = S.mv[0]; S.depth = 1
    S.F = [frame()]
    openFrame(S.F[0], S.mv.slice(), null, 1, -1e9, 1e9, S.h1, S.h2, 0, 0)
    return S
}

function stepSearch(S, sliceMs, nodes) {
    if (S.done) return true
    var t0 = Date.now()
    S.nodeLimit = nodes ? S.nodes + nodes : Infinity
    S.sliceEnd = sliceMs ? Math.min(t0 + sliceMs, t0 + (S.total - S.used)) : t0 + (S.total - S.used)
    while (true) {
        var f = S.F[0]
        if (!runDepth(S)) {
            S.used += Date.now() - t0
            if (S.used >= S.total) {                      // out of time: take what the unfinished depth found, if it is not hopeless
                if (f.pick >= 0 && f.best > -WIN / 2) S.best = S.mv[f.pick]
                S.done = true
            }
            return S.done
        }
        S.best = S.mv[f.pick]
        S.mv.splice(f.pick, 1); S.mv.unshift(S.best)         // search the best move first next time
        var mate = f.best >= WIN - 50 || f.best <= -(WIN - 50)
        S.depth++
        if (mate || S.depth > S.maxDepth) { S.done = true; S.used += Date.now() - t0; return true }
        openFrame(f, S.mv.slice(), null, S.depth, -1e9, 1e9, S.h1, S.h2, 0, 0)
    }
}
function searchMove(S) { return S.best === null ? null : { f: S.best >> 7, t: S.best & 127 } }

// Best move { f, t } for the side to move (null if none), all in one go. opt: { depth, ms, slip, rnd }.
function search(st, opt) {
    var S = newSearch(st, opt)
    while (!stepSearch(S, 0)) { /* until done */ }
    return searchMove(S)
}

// level: 0 / 1 / 2 or "easy" / "normal" / "hard" (anything else is Normal)
function levelOf(v) { return v === "easy" || v === 0 ? 0 : v === "hard" || v === 2 ? 2 : 1 }
function choose(st, level) { return search(st, LEVELS[levelOf(level)]) }
// The search a level (or the hint) runs, for the sliced version
function levelSearch(st, level) { return newSearch(st, LEVELS[levelOf(level)]) }
var HINT = { depth: 4, ms: 800, slip: 0 }

// Why the move m is a good one for the side to move: a plain English reason (translated by the caller)
// t: "It wins the game.", "It captures a piece.", "It gives the king more room.", "It tightens the ring around the king."
// t: "It keeps your pieces safe and the king's routes open."
function hintFor(st, m) {
    var s = apply(st, m), why
    if (s.win === st.side) why = "It wins the game."
    else if (s.na + s.nd < st.na + st.nd) why = "It captures a piece."
    else if (st.b[m.f] === KING) why = "It gives the king more room."
    else if (st.side === ATT) why = "It tightens the ring around the king."
    else why = "It keeps your pieces safe and the king's routes open."
    return { m: m, why: why }
}
// A suggestion for the side to move: { m, why }
function hint(st) {
    var m = search(st, HINT)
    return m ? hintFor(st, m) : null
}

// true when o looks like a saved game this file can play on
function validGame(o) {
    var st = o.st
    if (!st || [7, 9, 11].indexOf(st.n) < 0 || !Array.isArray(st.b) || st.b.length !== st.n * st.n) return false
    if (!Array.isArray(o.hist) || [0, 1, 2].indexOf(o.you) < 0) return false
    if (o.last !== null && !(o.last && o.last.f >= 0 && o.last.f < st.b.length && o.last.t >= 0 && o.last.t < st.b.length)) return false
    if (st.side !== ATT && st.side !== DEF) return false
    if (st.cap !== 2 && st.cap !== 4) return false
    var kings = 0, na = 0, nd = 0
    for (var i = 0; i < st.b.length; i++) {
        var v = st.b[i]
        if (v !== 0 && v !== 1 && v !== 2 && v !== 3) return false
        if (v === KING) { kings++; if (st.k !== i) return false }
        if (v === ATT) na++
        if (v === DEF) nd++
    }
    return kings === 1 && st.na === na && st.nd === nd && !st.win
}

if (typeof module !== "undefined") module.exports = {
    ATT: ATT, DEF: DEF, KING: KING, LAYOUT: LAYOUT, LEVELS: LEVELS, other: other, newState: newState, clone: clone, moves: moves,
    movesFrom: movesFrom, apply: apply, winner: winner, key: key, repetition: repetition, encircled: encircled, levelOf: levelOf,
    newSearch: newSearch, stepSearch: stepSearch, searchMove: searchMove, levelSearch: levelSearch, hintFor: hintFor, HINT: HINT, threatened: threatened, evaluate: evaluate,
    search: search, choose: choose, hint: hint, validGame: validGame, throne: throne, isGoal: isGoal
}
