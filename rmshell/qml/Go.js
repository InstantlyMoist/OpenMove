.pragma library
// Go on 9x9, 13x13 and 19x19 boards. Board: array of n*n points, index = row * n + col; 0 empty, 1 black, 2 white.
// Rules: captures, simple ko, no suicide, two passes end the game, area scoring with komi 6.5.
// Also the computer player (Monte Carlo playouts) and a small solver for the life-and-death problems.
var KOMI = 6.5
var ctxs = {}

// Neighbour tables for a board size, cached. g.lst / g.stamp / g.sn are scratch space for group().
function ctx(n) {
    if (ctxs[n]) return ctxs[n]
    var NN = n * n, NB = [], DG = [], lst = [], stamp = [], i, j
    for (i = 0; i < NN; i++) {
        var r = Math.floor(i / n), c = i % n, a = [], d = []
        if (r > 0) a.push(i - n)
        if (r < n - 1) a.push(i + n)
        if (c > 0) a.push(i - 1)
        if (c < n - 1) a.push(i + 1)
        for (var dr = -1; dr <= 1; dr += 2) for (var dc = -1; dc <= 1; dc += 2) {
            var rr = r + dr, cc = c + dc
            d.push(rr < 0 || rr >= n || cc < 0 || cc >= n ? -1 : rr * n + cc)
        }
        NB.push(a); DG.push(d)
    }
    for (j = 0; j < NN; j++) { lst.push(0); stamp.push(0) }
    ctxs[n] = { n: n, NN: NN, NB: NB, DG: DG, lst: lst, stamp: stamp, sn: 0 }
    return ctxs[n]
}
function newBoard(n) { var b = []; for (var i = 0; i < n * n; i++) b.push(0); return b }
function count(b, c) { var k = 0; for (var i = 0; i < b.length; i++) if (b[i] === c) k++; return k }

// Flood-fill the group at i. Returns { s: stones, l: number of liberties }.
function group(g, b, i) {
    var col = b[i], st = [i], out = [i], libs = 0, NB = g.NB, stamp = g.stamp, lst = g.lst, k
    g.sn++
    var sn = g.sn
    stamp[i] = sn
    while (st.length) {
        var p = st.pop(), nb = NB[p]
        for (k = 0; k < nb.length; k++) {
            var q = nb[k], v = b[q]
            if (v === 0) { if (lst[q] !== sn) { lst[q] = sn; libs++ } }
            else if (v === col && stamp[q] !== sn) { stamp[q] = sn; st.push(q); out.push(q) }
        }
    }
    return { s: out, l: libs }
}

// Plays colour c at i. Changes b in place: captures first, then the suicide check.
// ko: the point that may not be retaken right now (or -1). Returns { cap, ko } (ko = the new ko point,
// or -1), or null if the move is illegal (occupied, ko, or suicide). On null the board is unchanged.
function place(g, b, i, c, ko) {
    if (i < 0 || b[i] !== 0 || i === ko) return null
    var o = 3 - c, cap = 0, capPt = -1, nb = g.NB[i], k, j
    b[i] = c
    for (k = 0; k < nb.length; k++) {
        var n = nb[k]
        if (b[n] === o) {
            var gr = group(g, b, n)
            if (gr.l === 0) { for (j = 0; j < gr.s.length; j++) b[gr.s[j]] = 0; cap += gr.s.length; capPt = gr.s[0] }
        }
    }
    var mine = group(g, b, i)
    if (mine.l === 0) { b[i] = 0; return null }
    return { cap: cap, ko: (cap === 1 && mine.s.length === 1 && mine.l === 1) ? capPt : -1 }
}
// An eye for c: an empty point whose orthogonal neighbours are all c, with at most one diagonal enemy stone
// (none on the edge).
function isEye(g, b, i, c) {
    var nb = g.NB[i], k
    for (k = 0; k < nb.length; k++) if (b[nb[k]] !== c) return false
    var enemy = 0, off = 0, d = g.DG[i]
    for (k = 0; k < 4; k++) { if (d[k] < 0) off++; else if (b[d[k]] === 3 - c) enemy++ }
    return off ? enemy === 0 : enemy < 2   // on the edge or in a corner, one enemy diagonal already spoils the eye
}
// Area score: { b, w, own } where own[] is 1 for black, 2 for white, 0 for neutral or stone-less dame.
function areaScore(g, b) {
    var NN = g.NN, NB = g.NB, own = [], seen = [], bs = 0, ws = 0, i
    for (i = 0; i < NN; i++) { own.push(b[i]); seen.push(false); if (b[i] === 1) bs++; else if (b[i] === 2) ws++ }
    for (i = 0; i < NN; i++) {
        if (b[i] !== 0 || seen[i]) continue
        var st = [i], reg = [i], tb = false, tw = false
        seen[i] = true
        while (st.length) {
            var p = st.pop(), nb = NB[p]
            for (var k = 0; k < nb.length; k++) {
                var q = nb[k]
                if (b[q] === 1) tb = true
                else if (b[q] === 2) tw = true
                else if (!seen[q]) { seen[q] = true; st.push(q); reg.push(q) }
            }
        }
        var o = tb && !tw ? 1 : tw && !tb ? 2 : 0
        for (var j = 0; j < reg.length; j++) own[reg[j]] = o
        if (o === 1) bs += reg.length; else if (o === 2) ws += reg.length
    }
    return { b: bs, w: ws, own: own }
}
function diff(g, b) { var s = areaScore(g, b); return s.b - s.w - KOMI }    // > 0 black wins
function scoreWithDead(g, b, dead) {
    var t = b.slice(), i
    for (i = 0; i < dead.length; i++) t[dead[i]] = 0
    var s = areaScore(g, t)
    return { b: s.b, w: s.w, own: s.own, margin: s.b - s.w - KOMI }
}

// Capture the last-played stone's neighbours in atari, or save our own stones in atari. Used by playouts.
function tactical(g, b, last, c) {
    var nb = g.NB[last], res = [], k
    for (k = 0; k < nb.length; k++) {
        var n = nb[k]
        if (b[n] === 0) continue
        var gr = group(g, b, n)
        if (gr.l !== 1) continue
        var lib = -1
        for (var j = 0; j < gr.s.length && lib < 0; j++) {
            var m = g.NB[gr.s[j]]
            for (var t = 0; t < m.length; t++) if (b[m[t]] === 0) { lib = m[t]; break }
        }
        if (lib >= 0) res.push(lib)
    }
    return res
}
// One random game to the end (two passes, or the move cap). Returns the final board.
function playout(g, b0, toMove, ko0, rnd) {
    var b = b0.slice(), c = toMove, passes = 0, ko = ko0, last = -1, m = 0, i, mv, cap = Math.min(g.NN * 2, 300)
    while (passes < 2 && m < cap) {
        mv = -1
        if (last >= 0 && rnd() < 0.7) {
            var tl = tactical(g, b, last, c)
            for (i = 0; i < tl.length; i++) {
                var r1 = place(g, b, tl[i], c, ko)
                if (r1) { mv = tl[i]; ko = r1.ko; break }
            }
        }
        if (mv < 0) {
            var e = []
            for (i = 0; i < g.NN; i++) if (b[i] === 0) e.push(i)
            var len = e.length
            if (len) {
                var st = Math.floor(rnd() * len)
                for (var t = 0; t < len; t++) {
                    var p = e[(st + t) % len]
                    if (isEye(g, b, p, c)) continue
                    var r2 = place(g, b, p, c, ko)
                    if (r2) { mv = p; ko = r2.ko; break }
                }
            }
        }
        if (mv < 0) { passes++; ko = -1; last = -1 }
        else { passes = 0; last = mv }
        c = 3 - c; m++
    }
    return b
}
// Territory estimate from random playouts for at least `minN` runs, going on until `ms` is used up.
// Returns { own: [-1..1 per point, +1 = black], n: runs }.
function ownership(g, b, toMove, ko, ms, rnd) {
    var o = [], i, n = 0, t0 = Date.now(), sc
    for (i = 0; i < g.NN; i++) o.push(0)
    do {
        sc = areaScore(g, playout(g, b, toMove, ko, rnd)).own
        for (i = 0; i < g.NN; i++) o[i] += sc[i] === 1 ? 1 : sc[i] === 2 ? -1 : 0
        n++
    } while (n < 2 || (Date.now() - t0 < ms && n < 200))
    for (i = 0; i < g.NN; i++) o[i] /= n
    return { own: o, n: n }
}
// Groups that the estimate says are dead. Decided per group. Returns array of point indices.
function deadStones(g, b, own) {
    var seen = {}, dead = [], i
    for (i = 0; i < g.NN; i++) {
        if (b[i] === 0 || seen[i]) continue
        var gr = group(g, b, i), sum = 0, j
        for (j = 0; j < gr.s.length; j++) { seen[gr.s[j]] = 1; sum += own[gr.s[j]] }
        var avg = sum / gr.s.length
        if ((b[i] === 1 && avg < -0.3) || (b[i] === 2 && avg > 0.3)) dead = dead.concat(gr.s)
    }
    return dead
}
function nearStone(g, b, i, dist) {
    var r = Math.floor(i / g.n), c = i % g.n
    for (var dr = -dist; dr <= dist; dr++) for (var dc = -dist; dc <= dist; dc++) {
        var rr = r + dr, cc = c + dc
        if (rr >= 0 && rr < g.n && cc >= 0 && cc < g.n && b[rr * g.n + cc] !== 0) return true
    }
    return false
}

// The computer's move for colour c. Returns { mv: index or -1 for pass, wr: estimated win rate }.
// ms: thinking time. Big boards look at fewer candidate points, so each one gets more playouts.
function genMove(g, b, c, ko, ms, lastWasPass, moves, rnd) {
    var t0 = Date.now(), cands = [], i, NN = g.NN, n = g.n
    for (i = 0; i < NN; i++) {
        if (b[i] !== 0 || i === ko) continue
        if (isEye(g, b, i, c)) continue
        var t = b.slice(), r = place(g, t, i, c, ko)
        if (!r) continue
        var row = Math.floor(i / n), col = i % n, line = Math.min(row, col, n - 1 - row, n - 1 - col), pen = 0
        var near = nearStone(g, b, i, 2)
        if (r.cap === 0) {
            if (line === 0 && !near) pen += 0.2
            else if (line === 0) pen += 0.03
            if (group(g, t, i).l === 1) pen += 0.3
        }
        cands.push({ i: i, t: t, ko: r.ko, pen: pen, n: 0, w: 0, cap: r.cap,
                     pri: r.cap * 3 + Math.min(line, 3) * 0.5 - pen * 5 + (r.cap === 0 && near ? 1 : 0) + (near ? 0.5 : 0) })
    }
    if (!cands.length) return { mv: -1, wr: 0.5 }
    cands.sort(function (x, y) { return y.pri - x.pri })
    var keep = n <= 9 ? 1000 : n <= 13 ? 40 : 26
    if (cands.length > keep) cands.length = keep
    if (moves >= 14 || lastWasPass) {
        var est = ownership(g, b, c, ko, ms * 0.25, rnd), own = est.own, dead = deadStones(g, b, own), sc = scoreWithDead(g, b, dead)
        var mine = c === 1 ? sc.margin : -sc.margin, settled = true
        for (i = 0; i < NN; i++) if (b[i] === 0 && Math.abs(own[i]) < 0.8) { settled = false; break }
        if (lastWasPass && mine > 0) return { mv: -1, wr: 1 }
        if (settled && mine > 0 && dead.length === 0) return { mv: -1, wr: 1 }
        if (moves > NN * 2.4) return { mv: -1, wr: 0.5 }
    }
    var total = 0, K = cands.length
    function run(cd) {
        var f = playout(g, cd.t, 3 - c, cd.ko, rnd), d = diff(g, f)
        cd.n++
        if ((c === 1 && d > 0) || (c === 2 && d < 0)) cd.w++
        total++
    }
    for (i = 0; i < K; i++) run(cands[i])
    while (Date.now() - t0 < ms) {
        for (var q = 0; q < 12; q++) {
            var bi = 0, bv = -1, lg = Math.log(total + 1)
            for (i = 0; i < K; i++) {
                var cd = cands[i], v = cd.w / cd.n - cd.pen + 0.5 * Math.sqrt(lg / cd.n)
                if (v > bv) { bv = v; bi = i }
            }
            run(cands[bi])
        }
    }
    var mx = 0
    for (i = 0; i < K; i++) if (cands[i].n > mx) mx = cands[i].n
    var best = -1, bs = -9
    for (i = 0; i < K; i++) {
        var c2 = cands[i]
        if (c2.n < mx * 0.25) continue
        var s = c2.w / c2.n - c2.pen + (c2.cap > 0 ? 0.3 : 0)      // a capture is worth a small bonus
        if (s > bs) { bs = s; best = i }
    }
    if (best < 0) return { mv: -1, wr: 0.5 }
    return { mv: cands[best].i, wr: cands[best].w / cands[best].n }
}

// ---- Life and death problems: the solver ----
// The problem is judged from colour `me` (the player's colour).
// goal "capture": me wins when no stone of the other colour is left on the board.
// goal "live": me wins when all my stones form one group with at least two eyes. An eye here is an empty
//   area of up to three points that touches only my stones. me loses when none of my stones is left.
// Both lose when the search depth runs out first.
// region: array of the points the solver may play on (the points near the diagram's stones).

// 1 = me has won here, -1 = me has lost, 0 = not decided.
function terminal(g, b, me, goal) {
    if (goal === "capture") {
        if (count(b, 3 - me) === 0) return 1
        return count(b, me) === 0 ? -1 : 0
    }
    var mine = count(b, me)
    if (mine === 0) return -1
    return eyes(g, b, me) >= 2 ? 1 : 0
}
// Number of eyes for colour c, or 0 when c's stones are not one group.
function eyes(g, b, c) {
    var first = -1, i, total = 0
    for (i = 0; i < g.NN; i++) if (b[i] === c) { first = i; total++ }
    if (first < 0) return 0
    if (group(g, b, first).s.length !== total) return 0
    var seen = [], n = 0
    for (i = 0; i < g.NN; i++) seen.push(false)
    for (i = 0; i < g.NN; i++) {
        if (b[i] !== 0 || seen[i]) continue
        var st = [i], reg = [i], bad = false
        seen[i] = true
        while (st.length) {
            var p = st.pop(), nb = g.NB[p], k
            for (k = 0; k < nb.length; k++) {
                var q = nb[k]
                if (b[q] === 3 - c) bad = true
                else if (b[q] === 0 && !seen[q]) { seen[q] = true; st.push(q); reg.push(q) }
            }
        }
        if (!bad && reg.length <= 3) n++
    }
    return n
}
function candidates(b, region) {
    var out = []
    for (var k = 0; k < region.length; k++) if (b[region[k]] === 0) out.push(region[k])
    return out
}
// Can `me` force a win within `depth` plies? `to` is the colour to move, ko as in place().
function win(g, b, to, me, goal, depth, region, ko) {
    var t = terminal(g, b, me, goal)
    if (t !== 0) return t > 0
    if (depth <= 0) return false
    var cand = candidates(b, region), i, t2, r
    if (to === me) {
        for (i = 0; i < cand.length; i++) {
            t2 = b.slice()
            r = place(g, t2, cand[i], to, ko)
            if (r && win(g, t2, 3 - to, me, goal, depth - 1, region, r.ko)) return true
        }
        return false
    }
    var any = false
    for (i = 0; i < cand.length; i++) {
        t2 = b.slice()
        r = place(g, t2, cand[i], to, ko)
        if (!r) continue
        any = true
        if (!win(g, t2, 3 - to, me, goal, depth - 1, region, r.ko)) return false
    }
    if (!any) return win(g, b, me, me, goal, depth - 1, region, -1)
    return true
}
// Points the solver may play on: the empty points within `dist` (Chebyshev) of a stone on b.
function region(g, b, dist) {
    var out = [], i
    for (i = 0; i < g.NN; i++) {
        if (b[i] !== 0) continue
        var r = Math.floor(i / g.n), c = i % g.n, near = false
        for (var dr = -dist; dr <= dist && !near; dr++) for (var dc = -dist; dc <= dist; dc++) {
            var rr = r + dr, cc = c + dc
            if (rr >= 0 && rr < g.n && cc >= 0 && cc < g.n && b[rr * g.n + cc] !== 0) { near = true; break }
        }
        if (near) out.push(i)
    }
    return out
}
// The moves for `me` (to move) that win within `depth` plies, as point indices.
function winningMoves(g, b, me, goal, depth, region, ko) {
    var out = [], cand = candidates(b, region), i, t2, r
    for (i = 0; i < cand.length; i++) {
        t2 = b.slice()
        r = place(g, t2, cand[i], me, ko)
        if (r && win(g, t2, 3 - me, me, goal, depth - 1, region, r.ko)) out.push(cand[i])
    }
    return out
}
// Is playing p a winning move for me (to move) within `depth` plies?
function isWinningMove(g, b, me, goal, depth, region, ko, p) {
    var t2 = b.slice(), r = place(g, t2, p, me, ko)
    return !!r && win(g, t2, 3 - me, me, goal, depth - 1, region, r.ko)
}
// The reply the opponent picks after the player's move: the one that delays the player's win the longest.
// Returns { mv, ko } or null when the opponent has no legal move.
function defenderReply(g, b, me, goal, depth, region, ko, opp) {
    var cand = candidates(b, region), best = null, bestD = -1, i, t2, r, d, k
    for (i = 0; i < cand.length; i++) {
        t2 = b.slice()
        r = place(g, t2, cand[i], opp, ko)
        if (!r) continue
        d = depth + 1
        for (k = 0; k <= depth; k++) {
            if (win(g, t2, me, me, goal, k, region, r.ko)) { d = k; break }
        }
        if (d > bestD) { bestD = d; best = { mv: cand[i], ko: r.ko } }
    }
    return best
}

if (typeof module !== "undefined") module.exports = {
    KOMI: KOMI, ctx: ctx, newBoard: newBoard, count: count, group: group, place: place, areaScore: areaScore,
    diff: diff, scoreWithDead: scoreWithDead, ownership: ownership, deadStones: deadStones, genMove: genMove,
    terminal: terminal, eyes: eyes, region: region, win: win, winningMoves: winningMoves, isWinningMove: isWinningMove,
    defenderReply: defenderReply, playout: playout
}
