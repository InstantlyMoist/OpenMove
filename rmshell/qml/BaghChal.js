.pragma library
// Two games on the same 5x5 line board (25 points, orthogonal lines plus the diagonals through every point where
// row + column is even): Bagh-Chal (Tigers & Goats) and Alquerque. Points are numbered row * 5 + column from the top left.
// Both games are objects with the same functions, so the search (BaghSearch.js) and the UI treat them alike:
//   moves(st), apply(st, m), play(st, m) (apply, and remember the position), status(st), threatened(st, victim),
//   why(st, m), valid(o), plus what the search needs (over, evalf, maxim, prio, noisy).
// Pieces on the board: 0 empty, 1 and 2 the two sides. Bagh-Chal: 1 goats (move first), 2 tigers.
// Alquerque: 1 dark (bottom, moves up, first), 2 light (top, moves down).
// status(st): 0 playing, 1 or 2 that side won, 3 draw.
var WIN = 100000                    // the search's value of a win (see BaghSearch.js)
var DRAWQ = 60                      // Alquerque: moves without a capture (both sides together) that make a draw
var GOATS = 20
var DIRS = [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [-1, 1], [1, -1], [1, 1]]

// neighbours NB[i] = [{ to, dr }], jumps JMP[i] = [{ over, to, dr }] along the lines, and every line once as EDGES
var NB = [], JMP = [], EDGES = []
;(function () {
    for (var i = 0; i < 25; i++) {
        var r = Math.floor(i / 5), c = i % 5
        NB.push([]); JMP.push([])
        for (var d = 0; d < 8; d++) {
            if (d >= 4 && (r + c) % 2 !== 0) continue                    // diagonals only leave the even points
            var r1 = r + DIRS[d][0], c1 = c + DIRS[d][1], r2 = r1 + DIRS[d][0], c2 = c1 + DIRS[d][1]
            if (r1 < 0 || r1 > 4 || c1 < 0 || c1 > 4) continue
            NB[i].push({ to: r1 * 5 + c1, dr: DIRS[d][0] })
            if (i < r1 * 5 + c1) EDGES.push([i, r1 * 5 + c1])
            if (r2 >= 0 && r2 <= 4 && c2 >= 0 && c2 <= 4) JMP[i].push({ over: r1 * 5 + c1, to: r2 * 5 + c2, dr: DIRS[d][0] })
        }
    }
})()

function count(b, p) { var n = 0; for (var i = 0; i < 25; i++) if (b[i] === p) n++; return n }
function byPrio(ms, key) {                                // stable: captures first
    return ms.map(function (m, k) { return [m, key(m), k] }).sort(function (a, b) { return b[1] - a[1] || a[2] - b[2] }).map(function (a) { return a[0] })
}
function copySeen(seen) { var s = {}; for (var k in seen) s[k] = 1; return s }

// ── Bagh-Chal ───────────────────────────────────────────────────────────────────────────────────────────────────
// State: { b, hand (goats still to place), cap (goats captured), side, need (captures that win), seen (positions so far, real games) }
// Move: { f (-1 when a goat is placed), t, c (captured point or -1) }
function baghKey(b, hand) { return b.join("") + hand }
function newBagh(need) {
    var b = []
    for (var i = 0; i < 25; i++) b.push(0)
    b[0] = b[4] = b[20] = b[24] = 2
    var st = { b: b, hand: GOATS, cap: 0, side: 1, need: need }
    st.seen = {}; st.seen[baghKey(b, GOATS)] = 1
    return st
}
function baghApply(st, m) {
    var b = st.b.slice(), p = st.side
    if (m.f >= 0) b[m.f] = 0
    b[m.t] = p
    if (m.c >= 0) b[m.c] = 0
    return { b: b, hand: st.hand - (m.f < 0 ? 1 : 0), cap: st.cap + (m.c >= 0 ? 1 : 0), side: 3 - p, need: st.need }
}
function baghPlay(st, m) {
    var n = baghApply(st, m)
    n.seen = copySeen(st.seen); n.seen[baghKey(n.b, n.hand)] = 1
    return n
}
function baghMoves(st) {
    var b = st.b, out = [], i, k
    if (st.side === 1) {
        if (st.hand > 0) { for (i = 0; i < 25; i++) if (!b[i]) out.push({ f: -1, t: i, c: -1 }) }
        else for (i = 0; i < 25; i++) if (b[i] === 1) for (k = 0; k < NB[i].length; k++) if (!b[NB[i][k].to]) out.push({ f: i, t: NB[i][k].to, c: -1 })
        if (st.seen) out = out.filter(function (m) { var n = baghApply(st, m); return !st.seen[baghKey(n.b, n.hand)] })   // no repeating an earlier position
        return out
    }
    for (i = 0; i < 25; i++) {
        if (b[i] !== 2) continue
        for (k = 0; k < JMP[i].length; k++) if (b[JMP[i][k].over] === 1 && !b[JMP[i][k].to]) out.push({ f: i, t: JMP[i][k].to, c: JMP[i][k].over })
        for (k = 0; k < NB[i].length; k++) if (!b[NB[i][k].to]) out.push({ f: i, t: NB[i][k].to, c: -1 })
    }
    return out
}
function baghStatus(st) {
    if (st.cap >= st.need) return 2
    if (baghMoves(st).length === 0) return st.side === 2 ? 1 : 2      // trapped tigers lose; goats that cannot move (every move repeats) lose
    return 0
}
// the goats a tiger could jump right now
function baghThreatened(st) {
    var out = []
    for (var i = 0; i < 25; i++) {
        if (st.b[i] !== 2) continue
        for (var k = 0; k < JMP[i].length; k++) {
            var j = JMP[i][k]
            if (st.b[j.over] === 1 && !st.b[j.to] && out.indexOf(j.over) < 0) out.push(j.over)
        }
    }
    return out
}
// tigers with no step and no jump
function baghTrapped(st) {
    var n = 0
    for (var i = 0; i < 25; i++) {
        if (st.b[i] !== 2) continue
        var free = false
        for (var k = 0; k < NB[i].length && !free; k++) if (!st.b[NB[i][k].to]) free = true
        for (k = 0; k < JMP[i].length && !free; k++) if (st.b[JMP[i][k].over] === 1 && !st.b[JMP[i][k].to]) free = true
        if (!free) n++
    }
    return n
}
function baghOver(st, ms) {
    if (st.cap >= st.need) return WIN
    if (ms.length === 0) return st.side === 2 ? -WIN : WIN
    return null
}
// in favour of the tigers
function baghEval(st, ms) {
    var thr = baghThreatened(st).length, trap = baghTrapped(st), mob = 0, i
    for (i = 0; i < 25; i++) if (st.b[i] === 2) for (var k = 0; k < NB[i].length; k++) if (!st.b[NB[i][k].to]) mob++
    return 120 * st.cap + 5 * mob + 25 * thr - 60 * trap + (st.cap >= st.need - 1 ? 60 : 0)
}
function baghWhy(st, m) {
    var n = baghApply(st, m)
    // t: "It wins the game."  // t: "It traps the last tiger."  // t: "It captures a goat."  // t: "It threatens a goat."
    // t: "It gives the tigers more room."  // t: "It boxes a tiger in."  // t: "It leaves no goat open to capture."  // t: "It keeps the goats together."
    if (baghStatus(n) === st.side) return st.side === 2 ? "It wins the game." : "It traps the last tiger."
    if (st.side === 2) return m.c >= 0 ? "It captures a goat." : baghThreatened(n).length ? "It threatens a goat." : "It gives the tigers more room."
    if (baghTrapped(n) > baghTrapped(st)) return "It boxes a tiger in."
    return baghThreatened(n).length === 0 ? "It leaves no goat open to capture." : "It keeps the goats together."
}
function baghValid(o) {
    var b = o.b, i
    if (!Array.isArray(b) || b.length !== 25) return false
    for (i = 0; i < 25; i++) if (b[i] !== 0 && b[i] !== 1 && b[i] !== 2) return false
    if (o.side !== 1 && o.side !== 2) return false
    if ([4, 5, 6].indexOf(o.need) < 0 || !isInt(o.hand, 0, GOATS) || !isInt(o.cap, 0, o.need - 1)) return false
    if (count(b, 2) !== 4 || count(b, 1) + o.hand + o.cap !== GOATS) return false
    return !!o.seen && typeof o.seen === "object" && !Array.isArray(o.seen)
}
function isInt(v, lo, hi) { return typeof v === "number" && Math.floor(v) === v && v >= lo && v <= hi }

var BAGH = {
    moves: function (st) { return byPrio(baghMoves(st), function (m) { return m.c >= 0 ? 1 : 0 }) }, apply: baghApply, play: baghPlay,
    status: baghStatus, threatened: function (st) { return baghThreatened(st) }, why: baghWhy, valid: baghValid,
    over: baghOver, evalf: baghEval, maxim: function (st) { return st.side === 2 }, prio: function (m) { return m.c >= 0 ? 1 : 0 },
    noisy: function (ms) { return ms.length > 0 && ms[0].c >= 0 }
}

// ── Alquerque ───────────────────────────────────────────────────────────────────────────────────────────────────
// State: { b, side, q (moves since the last capture), comp (capturing is compulsory) }
// Move: { f, t, c (captured points in order), p (the points landed on, from f to t) }. A step is p = [f, t] with c = [].
// Pieces step forward or sideways along a line to an empty point and capture in any direction by jumping an enemy
// next to them onto the empty point behind it, again and again with the same piece. When capturing is compulsory a
// move has to go on jumping while it can; otherwise it may stop after any jump.
function newAlq(comp) {
    var b = []
    for (var i = 0; i < 25; i++) b.push(i < 12 ? 2 : i === 12 ? 0 : 1)       // light fills the top two rows and the left of the middle row
    return { b: b, side: 1, q: 0, comp: comp }
}
function alqApply(st, m) {
    var b = st.b.slice()
    b[m.f] = 0
    for (var i = 0; i < m.c.length; i++) b[m.c[i]] = 0
    b[m.t] = st.side
    return { b: b, side: 3 - st.side, q: m.c.length ? 0 : st.q + 1, comp: st.comp }
}
function alqMoves(st) {
    var out = [], me = st.side, foe = 3 - me, fwd = me === 1 ? -1 : 1, i, k
    function chain(f, at, bb, caps, path) {
        var more = false
        for (var k2 = 0; k2 < JMP[at].length; k2++) {
            var j = JMP[at][k2]
            if (bb[j.over] !== foe || bb[j.to]) continue
            more = true
            bb[j.over] = 0; caps.push(j.over); path.push(j.to)
            chain(f, j.to, bb, caps, path)
            bb[j.over] = foe; caps.pop(); path.pop()
        }
        if (caps.length && (!more || !st.comp)) out.push({ f: f, t: at, c: caps.slice(), p: path.slice() })
    }
    for (i = 0; i < 25; i++) {
        if (st.b[i] !== me) continue
        var bb = st.b.slice()
        bb[i] = 0                                                   // the jumping piece may land on its own start point
        chain(i, i, bb, [], [i])
    }
    if (st.comp && out.length) return out
    for (i = 0; i < 25; i++) {
        if (st.b[i] !== me) continue
        for (k = 0; k < NB[i].length; k++) if (!st.b[NB[i][k].to] && (NB[i][k].dr === fwd || NB[i][k].dr === 0)) out.push({ f: i, t: NB[i][k].to, c: [], p: [i, NB[i][k].to] })
    }
    return byPrio(out, function (m) { return m.c.length })
}
function alqStatus(st) {
    if (st.q >= DRAWQ) return 3
    return alqMoves(st).length ? 0 : 3 - st.side
}
// pieces of victim that the other side could jump right now
function alqThreatened(st, victim) {
    var out = []
    for (var i = 0; i < 25; i++) {
        if (st.b[i] !== 3 - victim) continue
        for (var k = 0; k < JMP[i].length; k++) {
            var j = JMP[i][k]
            if (st.b[j.over] === victim && !st.b[j.to] && out.indexOf(j.over) < 0) out.push(j.over)
        }
    }
    return out
}
function alqOver(st, ms) {
    if (ms.length === 0) return st.side === 1 ? -WIN : WIN
    return st.q >= DRAWQ ? 0 : null
}
// in favour of dark (side 1): men, and how far they have come
function alqEval(st, ms) {
    var v = 0
    for (var i = 0; i < 25; i++) {
        if (st.b[i] === 1) v += 100 + 4 * (4 - Math.floor(i / 5))
        else if (st.b[i] === 2) v -= 100 + 4 * Math.floor(i / 5)
    }
    return v
}
function alqWhy(st, m) {
    var n = alqApply(st, m)
    // t: "It wins the game."  // t: "It captures a piece."  // t: "It captures several pieces."
    // t: "It leaves no piece open to capture."  // t: "It moves forward and keeps the line together."
    if (alqStatus(n) === st.side) return "It wins the game."
    if (m.c.length) return m.c.length > 1 ? "It captures several pieces." : "It captures a piece."
    return alqThreatened(n, st.side).length === 0 ? "It leaves no piece open to capture." : "It moves forward and keeps the line together."
}
function alqValid(o) {
    var b = o.b, i
    if (!Array.isArray(b) || b.length !== 25) return false
    for (i = 0; i < 25; i++) if (b[i] !== 0 && b[i] !== 1 && b[i] !== 2) return false
    if (o.side !== 1 && o.side !== 2 || typeof o.comp !== "boolean" || !isInt(o.q, 0, DRAWQ - 1)) return false
    return count(b, 1) <= 12 && count(b, 2) <= 12 && count(b, 1) + count(b, 2) > 0
}

// Choosing an Alquerque move hop by hop. cands: the legal moves of the selected piece; tapped: the landing points tapped so far.
function alqCands(moves, sel, tapped) {
    return moves.filter(function (m) {
        if (m.f !== sel) return false
        for (var k = 0; k < tapped.length; k++) if (m.p[k + 1] !== tapped[k]) return false
        return true
    })
}
// the points to mark: the end of the move when only one is left, else the next landing points
function alqTargets(cands, tapped) {
    var out = [], seen = {}
    if (cands.length === 1 && cands[0].p.length > tapped.length + 1) return [{ t: cands[0].t, c: cands[0].c }]
    for (var k = 0; k < cands.length; k++) {
        var m = cands[k], n = m.p[tapped.length + 1]
        if (n !== undefined && !seen[n]) { seen[n] = 1; out.push({ t: n, c: m.c }) }
    }
    return out
}
// What tapping point i does: { play: move } or { path: the new tapped points } or null (not a point of any move).
function alqPick(cands, tapped, i) {
    var n = tapped.length, k, m, hop = [], fin = []
    if (n > 0 && tapped[n - 1] === i) {                              // tap the last point again: stop here
        for (k = 0; k < cands.length; k++) if (cands[k].p.length === n + 1) return { play: cands[k] }
    }
    for (k = 0; k < cands.length; k++) { m = cands[k]; if (m.p[n + 1] === i) hop.push(m); if (m.t === i && m.p.length > n + 1) fin.push(m) }
    if (hop.length === 1 && hop[0].p.length === n + 2) return { play: hop[0] }
    if (hop.length) return { path: tapped.concat([i]) }
    if (fin.length === 1) return { play: fin[0] }                    // the end of the only way there
    return null
}
var ALQ = {
    moves: alqMoves, apply: alqApply, play: alqApply, status: alqStatus, threatened: function (st, victim) { return alqThreatened(st, victim) },
    why: alqWhy, valid: alqValid, over: alqOver, evalf: alqEval, maxim: function (st) { return st.side === 1 },
    prio: function (m) { return m.c.length }, noisy: function (ms) { return ms.length > 0 && ms[0].c.length > 0 }
}

if (typeof module !== "undefined") module.exports = { BAGH: BAGH, ALQ: ALQ, alqCands: alqCands, alqTargets: alqTargets, alqPick: alqPick, newBagh: newBagh, newAlq: newAlq, NB: NB, JMP: JMP, EDGES: EDGES, DRAWQ: DRAWQ, GOATS: GOATS }
