.pragma library
// Pachisi: the rules, the throws and the computer player. No Qt in here.
//
// The board is a cross of four arms on a 15x15 grid. An arm is 3 squares wide and 6 long. Its outer ring squares are
// numbered k = 0..12 (down the left column 0..5, the end square 6, up the right column 7..12), so the ring has
// 4 x 13 = 52 squares, numbered round the board anticlockwise: arm 0 bottom, 1 right, 2 top, 3 left.
// A token's path position p: -1 in the yard, 0..51 round the ring starting on its own arm's end square (k = 6),
// 52..56 up its own arm's middle column, 57 the centre (home). In simple a token needs the exact throw to reach 57; in classic (where no throw is a 1) any throw that reaches or passes it takes it home.
// Castle squares are safe: k = 2, 6, 10 of every arm in classic (12 in all), only the end squares k = 6, where tokens come in, in simple.
//
// Rule sets: "classic" (six cowrie shells: 0 up = 25, 1 = 10, 2..5 = 2..5, 6 up = 6; a 6, 10 or 25 brings a token
// in and gives another throw; a capture gives another throw; two tokens of one side on a square form
// a block that can't be captured, landed on or passed) and "simple" (one die; exact throw to get home; a 6 brings a token
// in and gives another throw; no blocks). In both a capture sends the token back to the yard.

var ARM = 6, ARM_SQ = 13, RING = 52, HOME0 = 52, HOME_LEN = 5, DONE = 57, CENTRE = 7
var SAFE_K = { classic: [2, 6, 10], simple: [6] }   // castle squares of an arm (k = 6 is its end square)
var SHELL_VALUE = [25, 10, 2, 3, 4, 5, 6]             // by the number of shells that fell mouth up
var SHELL_WAYS = [1, 6, 15, 20, 15, 6, 1]             // out of 64

// ---- the board ----
function rot(a, r, c) {                                // turn a square of the bottom arm a quarter turns anticlockwise about the centre
    for (var i = 0; i < a; i++) { var nr = 2 * CENTRE - c; c = r; r = nr }
    return [r, c]
}
function armBase(k) {                                  // ring square k of the bottom arm
    if (k < ARM) return [9 + k, 6]
    if (k === ARM) return [14, 7]
    return [14 - (k - 7), 8]
}
function ringCell(R) { return rot(Math.floor(R / ARM_SQ), armBase(R % ARM_SQ)[0], armBase(R % ARM_SQ)[1]) }
function homeCell(arm, h) { return rot(arm, 13 - h, 7) }
function ringOf(arm, p) { return (arm * ARM_SQ + ARM + p) % RING }
function pathCell(arm, p) { return p < RING ? ringCell(ringOf(arm, p)) : p < DONE ? homeCell(arm, p - HOME0) : [CENTRE, CENTRE] }
function isSafeRing(R, rules) { return SAFE_K[rules].indexOf(R % ARM_SQ) >= 0 }
function squareKey(arm, p) { return p < RING ? ringOf(arm, p) : 100 + arm * 10 + (p - HOME0) }

// ---- the throws ----
function shellsUp(rnd) { var k = 0; for (var i = 0; i < 6; i++) if (rnd() < 0.5) k++; return k }
// A throw: { roll, up } where up is the number of shells mouth up (classic) or -1 (the die).
function throwOf(rules, rnd) {
    if (rules === "classic") { var u = shellsUp(rnd); return { roll: SHELL_VALUE[u], up: u } }
    return { roll: 1 + Math.floor(rnd() * 6), up: -1 }
}
function entering(rules, roll) { return rules === "classic" ? roll === 6 || roll === 10 || roll === 25 : roll === 6 }
function grace(rules, roll) { return entering(rules, roll) }   // the same throws give another throw
// chance of each throw value: { value: probability }
function throwOdds(rules) {
    var o = {}
    if (rules === "classic") SHELL_VALUE.forEach(function (v, u) { o[v] = SHELL_WAYS[u] / 64 })
    else for (var d = 1; d <= 6; d++) o[d] = 1 / 6
    return o
}

// ---- the game ----
function armsFor(n) { return n === 2 ? [0, 2] : n === 3 ? [0, 1, 2] : [0, 1, 2, 3] }
function newState(o) {
    var n = o.n, teams = !!o.teams && n === 4 && o.rules === "classic"
    var pos = []
    for (var i = 0; i < n; i++) pos.push([-1, -1, -1, -1])
    return { rules: o.rules, n: n, teams: teams, arms: armsFor(n), pos: pos, turn: 0, phase: "throw", roll: 0, up: -1, winner: -1 }
}
function clone(st) {
    return { rules: st.rules, n: st.n, teams: st.teams, arms: st.arms, pos: st.pos.map(function (a) { return a.slice() }),
             turn: st.turn, phase: st.phase, roll: st.roll, up: st.up, winner: st.winner }
}
function teamOf(st, seat) { return st.teams ? seat % 2 : seat }
function partner(seat) { return (seat + 2) % 4 }
function allHome(st, seat) { return st.pos[seat].every(function (p) { return p === DONE }) }
// the seat whose tokens the player to throw moves: their own, or the partner's once their own are all home
function mover(st) { return st.teams && allHome(st, st.turn) ? partner(st.turn) : st.turn }
function won(st) {
    for (var s = 0; s < st.n; s++) if (allHome(st, s) && (!st.teams || allHome(st, partner(s)))) return teamOf(st, s)
    return -1
}
function tokensOn(st, key) {                 // [{ o, t }] on a path square
    var out = []
    for (var o = 0; o < st.n; o++) for (var t = 0; t < 4; t++) {
        var p = st.pos[o][t]
        if (p >= 0 && p < DONE && squareKey(st.arms[o], p) === key) out.push({ o: o, t: t })
    }
    return out
}
function isBlock(st, key) {                            // two or more tokens of one side on a castle-less ring square
    if (st.rules !== "classic" || key >= RING || isSafeRing(key, st.rules)) return false
    return tokensOn(st, key).length >= 2
}

// The legal moves of the seat o with this roll: { o, t, from, to, enter, cap: [{o,t}], fin }.
function movesFor(st, o, roll) {
    var out = [], arm = st.arms[o], team = teamOf(st, o)
    for (var t = 0; t < 4; t++) {
        var p = st.pos[o][t], to, enter = false
        if (p === DONE) continue
        if (p < 0) { if (!entering(st.rules, roll)) continue; to = 0; enter = true }
        else { to = p + roll; if (to > DONE) { if (st.rules === "simple") continue; to = DONE } }
        var ok = true, cap = []
        if (!enter) for (var q = p + 1; q <= to && q < RING && ok; q++) {          // blocks stop the way and the landing
            var kq = ringOf(arm, q), occ = tokensOn(st, kq)
            if (isBlock(st, kq) && teamOf(st, occ[0].o) !== team) ok = false
        }
        if (ok && !enter && to < RING && isSafeRing(ringOf(arm, to), st.rules)) {   // a castle held by another side is closed (entering is exempt)
            var held = tokensOn(st, ringOf(arm, to))
            for (var h = 0; h < held.length; h++) if (teamOf(st, held[h].o) !== team) ok = false
        }
        if (ok && to < RING && !isSafeRing(ringOf(arm, to), st.rules)) {
            var on = tokensOn(st, ringOf(arm, to))
            for (var i = 0; i < on.length; i++) if (teamOf(st, on[i].o) !== team) cap.push(on[i])
        }
        if (ok) out.push({ o: o, t: t, from: p, to: to, enter: enter, cap: cap, fin: to === DONE })
    }
    return out
}
function legalMoves(st) { return st.phase === "move" ? movesFor(st, mover(st), st.roll) : [] }

function throwDie(st, rnd) {
    var s = clone(st), r = throwOf(st.rules, rnd)
    s.roll = r.roll; s.up = r.up; s.phase = "move"
    return s
}
function nextTurn(s) { s.turn = (s.turn + 1) % s.n; s.phase = "throw"; s.roll = 0; s.up = -1 }
// Play a move. Another throw for the same player after a grace throw or a capture (classic).
function applyMove(st, mv) {
    var s = clone(st)
    s.pos[mv.o][mv.t] = mv.to
    mv.cap.forEach(function (c) { s.pos[c.o][c.t] = -1 })
    s.winner = won(s)
    var again = grace(st.rules, st.roll) || (st.rules === "classic" && mv.cap.length > 0)
    if (s.winner >= 0) { s.phase = "over"; return s }
    if (again) { s.phase = "throw"; s.roll = 0; s.up = -1 } else nextTurn(s)
    return s
}
// No legal move: the turn passes, unless the throw itself gives another one.
function pass(st) {
    var s = clone(st)
    if (grace(st.rules, st.roll)) { s.phase = "throw"; s.roll = 0; s.up = -1 } else nextTurn(s)
    return s
}

// ---- saving ----
function validState(o) {
    if (!o || (o.rules !== "classic" && o.rules !== "simple") || [2, 3, 4].indexOf(o.n) < 0) return false
    if (typeof o.teams !== "boolean" || (o.teams && (o.n !== 4 || o.rules !== "classic"))) return false
    if (!Array.isArray(o.arms) || o.arms.join() !== armsFor(o.n).join()) return false
    if (!Array.isArray(o.pos) || o.pos.length !== o.n) return false
    for (var i = 0; i < o.n; i++) {
        if (!Array.isArray(o.pos[i]) || o.pos[i].length !== 4) return false
        for (var t = 0; t < 4; t++) { var p = o.pos[i][t]; if (typeof p !== "number" || Math.floor(p) !== p || p < -1 || p > DONE) return false }
    }
    if (typeof o.turn !== "number" || o.turn < 0 || o.turn >= o.n || Math.floor(o.turn) !== o.turn) return false
    if (o.phase !== "throw" && o.phase !== "move") return false
    if (o.phase === "move" && (typeof o.roll !== "number" || !(o.roll in throwOdds(o.rules)))) return false
    if (o.winner !== -1 || won(o) >= 0) return false
    // two tokens of different sides can only share a castle square
    for (var a = 0; a < o.n; a++) for (var b = 0; b < 4; b++) {
        var pa = o.pos[a][b]
        if (pa < 0 || pa >= DONE) continue
        var on = tokensOn(o, squareKey(o.arms[a], pa))
        for (var k = 0; k < on.length; k++)
            if (teamOf(o, on[k].o) !== teamOf(o, a) && (pa >= RING || !isSafeRing(ringOf(o.arms[a], pa), o.rules))) return false
    }
    return true
}

// ---- the computer ----
// Chance that a token on the ring square R is hit by the opponents' next throw (0 for castles, blocks, the middle column).
function risk(st, o, t) {
    var p = st.pos[o][t]
    if (p < 0 || p >= RING) return 0
    var R = ringOf(st.arms[o], p)
    if (isSafeRing(R, st.rules) || tokensOn(st, R).length >= 2) return 0
    var odds = throwOdds(st.rules), sum = 0, team = teamOf(st, o)
    for (var x = 0; x < st.n; x++) {
        if (teamOf(st, x) === team) continue
        for (var u = 0; u < 4; u++) {
            var q = st.pos[x][u]
            if (q < 0 || q >= RING) continue
            for (var d in odds) if (q + Number(d) < RING && ringOf(st.arms[x], q + Number(d)) === R) sum += odds[d]
        }
    }
    return Math.min(1, sum)
}

// Score of a move with its reason. Hard weighs real chances; Normal only asks whether a token could be hit.
function scoreMove(st, mv, level) {
    var hard = level === "hard", sc = 0, why = ""
    var best = -1e9                                    // the biggest single reason names the move
    function add(v, w) { sc += v; if (w && v > best) { why = w; best = v } }
    var after = clone(st); after.pos[mv.o][mv.t] = mv.to
    mv.cap.forEach(function (c) { after.pos[c.o][c.t] = -1 })
    if (mv.fin) add(70, "This puts a token in the centre.")
    if (mv.cap.length) add(55 + mv.cap.reduce(function (a, c) { return a + st.pos[c.o][c.t] }, 0) * (hard ? 1.2 : 0.8), "This captures a token.")
    if (mv.enter) add(st.pos[mv.o].some(function (p) { return p >= 0 && p < DONE }) ? 24 : 40, "This brings a token out.")
    add((mv.to - Math.max(mv.from, 0)) * (hard ? 0.8 : 0.5))
    if (mv.to >= RING && mv.to < DONE) add(14, "This reaches your middle column, where nobody can hit it.")
    else if (mv.to < RING && isSafeRing(ringOf(st.arms[mv.o], mv.to), st.rules)) add(hard ? 5 : 12, "This lands on a castle square.")      // Hard sees the safety in the risk below
    var before = risk(st, mv.o, mv.t), now = risk(after, mv.o, mv.t), w = Math.max(mv.from, 0) + 25                       // what a hit costs: the way come plus the throws to get out again
    if (hard) {
        add((before - now) * w * 1.5, before - now > 0.05 ? "This takes the token out of danger." : "")
        if (now > 0.05) add(-now * w * 1.5)
        if (st.rules === "classic" && mv.to < RING && !isSafeRing(ringOf(st.arms[mv.o], mv.to), st.rules) && tokensOn(after, ringOf(st.arms[mv.o], mv.to)).length >= 2
            && teamOf(st, tokensOn(after, ringOf(st.arms[mv.o], mv.to))[0].o) === teamOf(st, mv.o))
            add(10, "This makes a pair that can't be captured.")
    } else {
        if (now > 0) add(-18)
        if (before > 0 && now === 0) add(16, "This takes the token out of danger.")
    }
    return { score: sc, why: why || "This moves a token forward." }
}

// Easy plays a random move, but likes to capture or finish. Normal and Hard score the moves.
function chooseMove(st, moves, level, rnd) {
    if (moves.length === 1) return moves[0]
    if (level === "easy") {
        var good = moves.filter(function (m) { return m.cap.length || m.fin })
        if (good.length && rnd() < 0.4) return good[Math.floor(rnd() * good.length)]
        return moves[Math.floor(rnd() * moves.length)]
    }
    var bestMv = null, bestS = -1e9
    moves.forEach(function (m) {
        var s = scoreMove(st, m, level).score + rnd() * 0.01
        if (s > bestS) { bestS = s; bestMv = m }
    })
    return bestMv
}
// The move Hard would play, with a reason (strings for root.t below, extracted by scripts/i18n.js):
// t: "This puts a token in the centre.", "This captures a token.", "This brings a token out.", "This reaches your middle column, where nobody can hit it.", "This lands on a castle square.", "This takes the token out of danger.", "This makes a pair that can't be captured.", "This moves a token forward."
function hint(st, moves) {
    var m = chooseMove(st, moves, "hard", function () { return 0 })
    return m ? { m: m, why: scoreMove(st, m, "hard").why } : null
}

if (typeof module !== "undefined") module.exports = {
    ARM: ARM, ARM_SQ: ARM_SQ, RING: RING, HOME0: HOME0, HOME_LEN: HOME_LEN, DONE: DONE, CENTRE: CENTRE, SHELL_VALUE: SHELL_VALUE, SHELL_WAYS: SHELL_WAYS,
    rot: rot, ringCell: ringCell, homeCell: homeCell, ringOf: ringOf, pathCell: pathCell, isSafeRing: isSafeRing, squareKey: squareKey,
    shellsUp: shellsUp, throwOf: throwOf, entering: entering, grace: grace, throwOdds: throwOdds,
    armsFor: armsFor, newState: newState, clone: clone, teamOf: teamOf, partner: partner, allHome: allHome, mover: mover, won: won,
    tokensOn: tokensOn, isBlock: isBlock, movesFor: movesFor, legalMoves: legalMoves, throwDie: throwDie, applyMove: applyMove, pass: pass,
    validState: validState, risk: risk, scoreMove: scoreMove, chooseMove: chooseMove, hint: hint
}
