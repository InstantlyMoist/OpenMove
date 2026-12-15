.pragma library
// Royal Game of Ur (Finkel rules). Each player walks one path of 14 squares: 1-4 private start lane, 5-12 the
// shared middle lane, 13-14 private end lane. Position 0 is the pool of unentered pieces, 15 is borne off.
// State: c[p][pos] = pieces of player p on pos (0 or 1 on the board), t = player to move, r = roll (-1 = not rolled),
// o = options {pieces, goal, safe (centre rosette protects), extra (rosettes give another roll)}.
var ROSETTES = [4, 8, 14], CENTRE = 8, SHARED_FROM = 5, SHARED_TO = 12, OFF = 15
var ODDS = [1 / 16, 4 / 16, 6 / 16, 4 / 16, 1 / 16]      // chance of rolling 0..4 with four binary dice

function options(variant, safe, extra) { return { pieces: 7, goal: variant === "blitz" ? 5 : 7, safe: safe !== false, extra: extra !== false } }
function newState(o) {
    var c = [[], []]
    for (var p = 0; p < 2; p++) { for (var i = 0; i <= OFF; i++) c[p].push(0); c[p][0] = o.pieces }
    return { c: c, t: 0, r: -1, o: o }
}
function clone(s) { return { c: [s.c[0].slice(), s.c[1].slice()], t: s.t, r: s.r, o: s.o } }
// The four dice: true = the marked tip is up. The roll is how many are up.
function rollFaces(rnd) { var f = []; for (var i = 0; i < 4; i++) f.push(rnd() < 0.5); return f }
function count(faces) { var n = 0; for (var i = 0; i < faces.length; i++) if (faces[i]) n++; return n }
// Some arrangement of four dice showing n (when a saved game is resumed)
function facesFor(n) { return [n > 0, n > 1, n > 2, n > 3] }
function isRosette(pos) { return ROSETTES.indexOf(pos) >= 0 }
function shared(pos) { return pos >= SHARED_FROM && pos <= SHARED_TO }
function winner(s) { for (var p = 0; p < 2; p++) if (s.c[p][OFF] >= s.o.goal) return p; return -1 }

// Legal moves for the player to move with roll s.r: {f, to, cap}
function moves(s) {
    var out = [], p = s.t, q = 1 - p, r = s.r
    if (r <= 0 || winner(s) >= 0) return out
    for (var f = 0; f < OFF; f++) {
        if (!s.c[p][f]) continue
        var to = f + r
        if (to > OFF) continue
        var cap = false
        if (to < OFF) {
            if (s.c[p][to]) continue
            if (shared(to) && s.c[q][to]) { if (to === CENTRE && s.o.safe) continue; cap = true }
        }
        out.push({ f: f, to: to, cap: cap })
    }
    return out
}
// Plays move m; returns the new state (rolled again after a rosette when the option is on)
function apply(s, m) {
    var n = clone(s), p = s.t, q = 1 - p
    n.c[p][m.f]--; n.c[p][m.to]++
    if (m.cap) { n.c[q][m.to]--; n.c[q][0]++ }
    n.r = -1
    if (!(s.o.extra && isRosette(m.to))) n.t = q
    return n
}
function roll(s, r) { var n = clone(s); n.r = r; return n }
// No move: the turn passes
function pass(s) { var n = clone(s); n.r = -1; n.t = 1 - s.t; return n }

function valid(s) {
    if (!s || !Array.isArray(s.c) || s.c.length !== 2 || !s.o) return false
    var o = s.o
    if (o.pieces !== 7 || (o.goal !== 5 && o.goal !== 7) || typeof o.safe !== "boolean" || typeof o.extra !== "boolean") return false
    if (s.t !== 0 && s.t !== 1) return false
    if (!(s.r === -1 || (s.r >= 0 && s.r <= 4 && Math.floor(s.r) === s.r))) return false
    for (var p = 0; p < 2; p++) {
        var a = s.c[p]
        if (!Array.isArray(a) || a.length !== OFF + 1) return false
        var sum = 0
        for (var i = 0; i <= OFF; i++) {
            if (typeof a[i] !== "number" || Math.floor(a[i]) !== a[i] || a[i] < 0) return false
            if (i > 0 && i < OFF && a[i] > 1) return false
            sum += a[i]
        }
        if (sum !== o.pieces) return false
    }
    for (var k = SHARED_FROM; k <= SHARED_TO; k++) if (s.c[0][k] && s.c[1][k]) return false
    return winner(s) < 0
}

// ---- computer ----
// Chance that a piece of the other side, standing on from, lands on a square d steps ahead
function hitOdds(d) { return d >= 1 && d <= 4 ? ODDS[d] : 0 }
// Weighted risk to player p's pieces in the shared lane
function danger(s, p) {
    var q = 1 - p, tot = 0
    for (var x = SHARED_FROM; x <= SHARED_TO; x++) {
        if (!s.c[p][x] || (x === CENTRE && s.o.safe)) continue
        var h = 0
        for (var f = 1; f < x; f++) if (s.c[q][f]) h = Math.max(h, hitOdds(x - f))
        tot += h * (x + 2)
    }
    return tot
}
function progress(s, p) { var t = 0; for (var i = 1; i <= OFF; i++) t += s.c[p][i] * i; return t }
// Static value for player p: positive is good
function evaluate(s, p) {
    var w = winner(s)
    if (w >= 0) return w === p ? 1000 : -1000
    var q = 1 - p
    var v = progress(s, p) - progress(s, q) + (s.c[p][OFF] - s.c[q][OFF]) * 4
    v += 3 * (s.c[p][CENTRE] - s.c[q][CENTRE])
    v += 0.9 * (danger(s, q) - danger(s, p))
    if (s.o.extra) v += s.t === p ? 1.5 : -1.5
    return v
}

function easyMove(s, rnd) { var m = moves(s); return m.length ? m[Math.floor(rnd() * m.length)] : null }
// Greedy: the move whose resulting position looks best, a rosette (own roll again) counts a bit extra
function greedyMove(s, rnd) {
    var m = moves(s), best = null, bv = -1e9, p = s.t
    for (var i = 0; i < m.length; i++) {
        var n = apply(s, m[i]), v = evaluate(n, p) + (m[i].cap ? 3 : 0) + rnd() * 0.01
        if (v > bv) { bv = v; best = m[i] }
    }
    return best
}

// Expectiminimax value for player p of a position before the roll (s.r = -1), depth plies deep
function expect(s, p, depth, dl) {
    if (winner(s) >= 0 || depth === 0) return evaluate(s, p)
    if (Date.now() > dl.at) { dl.out = true; return 0 }
    var tot = 0
    for (var r = 0; r <= 4; r++) {
        var n = roll(s, r), m = moves(n), v
        if (!m.length) v = expect(pass(n), p, depth - 1, dl)
        else {
            var best = s.t === p ? -1e9 : 1e9
            for (var i = 0; i < m.length; i++) {
                var c = expect(apply(n, m[i]), p, depth - 1, dl)
                if (s.t === p ? c > best : c < best) best = c
            }
            v = best
        }
        tot += ODDS[r] * v
        if (dl.out) return 0
    }
    return tot
}
// Deepens one ply at a time up to maxDepth until budgetMs is used; the last finished depth decides.
function bestMove(s, maxDepth, budgetMs, rnd) {
    var m = moves(s)
    if (m.length <= 1) return m.length ? m[0] : null
    var dl = { at: Date.now() + budgetMs, out: false }, best = m[0], p = s.t
    for (var d = 1; d <= maxDepth; d++) {
        var bv = -1e9, bm = null
        for (var i = 0; i < m.length; i++) {
            var v = expect(apply(s, m[i]), p, d - 1, dl) + (m[i].cap ? 0.01 : 0) + rnd() * 0.001
            if (dl.out) break
            if (v > bv) { bv = v; bm = m[i] }
        }
        if (dl.out) break
        best = bm
    }
    return best
}
// level 0 easy, 1 normal, 2 hard
function aiMove(s, level, rnd) {
    return level === 0 ? easyMove(s, rnd) : level === 1 ? greedyMove(s, rnd) : bestMove(s, 5, 400, rnd)
}
// A suggestion for the player to move: {m, why} (why is a plain English reason)
// t: "It bears a piece off.", "It sends an opponent piece back to the start.", "It lands on a rosette, so you roll again."
// t: "The central rosette is safe and blocks the lane.", "It looks the strongest after a short look ahead."
function hint(s, rnd) {
    var m = bestMove(s, 4, 700, rnd)
    if (!m) return null
    var why = m.to === OFF ? "It bears a piece off."
        : m.cap ? "It sends an opponent piece back to the start."
        : s.o.extra && isRosette(m.to) ? "It lands on a rosette, so you roll again."
        : m.to === CENTRE ? "The central rosette is safe and blocks the lane."
        : "It looks the strongest after a short look ahead."
    return { m: m, why: why }
}

if (typeof module !== "undefined") module.exports = { ROSETTES: ROSETTES, CENTRE: CENTRE, OFF: OFF, ODDS: ODDS, options: options, newState: newState, rollFaces: rollFaces, count: count, facesFor: facesFor,
    isRosette: isRosette, shared: shared, winner: winner, moves: moves, apply: apply, roll: roll, pass: pass, valid: valid, danger: danger, evaluate: evaluate,
    easyMove: easyMove, greedyMove: greedyMove, bestMove: bestMove, aiMove: aiMove, hint: hint }
