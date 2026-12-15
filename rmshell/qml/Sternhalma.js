.pragma library
// Chinese Checkers (Sternhalma): the board, the moves, the rules and the computer players. No Qt in here.
//
// The star has 121 holes: the hexagon of radius 4 plus six triangles of ten. A hole is a cube coordinate (x, y, z),
// x + y + z = 0, numbered row by row from the top. The six corners (triangles) are numbered clockwise on screen from
// the bottom one: 0 bottom, 1 lower left, 2 upper left, 3 top, 4 upper right, 5 lower right. Corner k faces corner k + 3.
// A state is { n, seats, g, pos, t, pass, stop, anti }:
//   n players; seats[p] = the corner player p starts in (the goal is the opposite one); g[c] = player on hole c or -1;
//   pos[p] = the ten holes of player p; t = whose turn; pass = a jump chain may land in other triangles on the way;
//   stop = a move may end in another triangle; anti = holes of the goal held by other players count as yours.

var MARBLES = 10
var SEATINGS = { 2: [0, 3], 3: [0, 2, 4], 4: [0, 1, 3, 4], 6: [0, 1, 2, 3, 4, 5] }
var DIRS = [[1, -1, 0], [-1, 1, 0], [1, 0, -1], [-1, 0, 1], [0, 1, -1], [0, -1, 1]]   // d ^ 1 is the opposite direction

// ── the board ────────────────────────────────────────────────────────────────────────────────────────────────────
var X = [], Y = [], Z = [], N = 0
var index = {}
function key(x, y, z) { return x + "," + y + "," + z }
;(function () {
    for (var z = -8; z <= 8; z++) for (var x = -8; x <= 8; x++) {
        var y = -x - z
        if ((x <= 4 && y <= 4 && z <= 4) || (x >= -4 && y >= -4 && z >= -4)) { index[key(x, y, z)] = N++; X.push(x); Y.push(y); Z.push(z) }
    }
})()
var HOLES = N                                       // 121
// UX, UY: the position of a hole in units of the distance between two holes (UY grows downward)
var UX = [], UY = []
// NB[c * 6 + d]: the neighbour in direction d (-1 off the board); JP[c * 6 + d]: the hole two steps that way (-1 off the board)
var NB = [], JP = []
var CORNER = []                                     // corner 0..5 of a hole, -1 in the middle hexagon
var CORNER_CELLS = [[], [], [], [], [], []]
var TIP = [0, 0, 0, 0, 0, 0]                        // the outermost hole of each corner
;(function () {
    var tips = [[4, 4, -8], [-4, -4, 8], [-8, 4, 4], [8, -4, -4], [4, -8, 4], [-4, 8, -4]]
    var order = tips.map(function (t, i) {
        var ux = t[0] + t[2] / 2, uy = t[2] * 0.8660254037844386
        return { i: i, a: ((Math.atan2(uy, ux) - Math.PI / 2) % (2 * Math.PI) + 2 * Math.PI) % (2 * Math.PI) }
    }).sort(function (a, b) { return a.a - b.a })
    var corner = {}                                 // tip index -> corner number
    order.forEach(function (o, k) { corner[o.i] = k })
    for (var c = 0; c < HOLES; c++) {
        UX.push(X[c] + Z[c] / 2); UY.push(Z[c] * 0.8660254037844386)
        for (var d = 0; d < 6; d++) {
            var a = index[key(X[c] + DIRS[d][0], Y[c] + DIRS[d][1], Z[c] + DIRS[d][2])]
            var b = index[key(X[c] + 2 * DIRS[d][0], Y[c] + 2 * DIRS[d][1], Z[c] + 2 * DIRS[d][2])]
            NB.push(a === undefined ? -1 : a); JP.push(b === undefined ? -1 : b)
        }
        var ti = Z[c] <= -5 ? 0 : Z[c] >= 5 ? 1 : X[c] <= -5 ? 2 : X[c] >= 5 ? 3 : Y[c] <= -5 ? 4 : Y[c] >= 5 ? 5 : -1
        CORNER.push(ti < 0 ? -1 : corner[ti])
        if (ti >= 0) CORNER_CELLS[corner[ti]].push(c)
    }
    tips.forEach(function (t, i) { TIP[corner[i]] = index[key(t[0], t[1], t[2])] })
})()

function goalOf(corner) { return (corner + 3) % 6 }

// ── the value of a hole for a marble heading to a corner (smaller is closer) ───────────────────────────────────────
// the distance to the tip of that corner, bent so that the rearmost marble matters most, plus a little for leaving the
// straight line between the two corners (marbles on that line can make long chains of jumps)
var COST = []
;(function () {
    for (var k = 0; k < 6; k++) {
        var tip = TIP[k], row = [], len = Math.sqrt(UX[tip] * UX[tip] + UY[tip] * UY[tip])
        for (var c = 0; c < HOLES; c++) {
            var side = Math.abs(UX[c] * UY[tip] - UY[c] * UX[tip]) / len
            row.push(Math.pow(Math.max(Math.abs(X[c] - X[tip]), Math.abs(Y[c] - Y[tip]), Math.abs(Z[c] - Z[tip])), 1.25) + 0.3 * side)
        }
        COST.push(row)
    }
})()

// ── a game ───────────────────────────────────────────────────────────────────────────────────────────────────────
// opt: { players: 2 | 3 | 4 | 6, pass: bool, stop: bool, anti: bool }
function newState(opt) {
    var n = SEATINGS[opt.players] ? opt.players : 2, seats = SEATINGS[n].slice()
    var g = [], pos = []
    for (var c = 0; c < HOLES; c++) g.push(-1)
    for (var p = 0; p < n; p++) { pos.push(CORNER_CELLS[seats[p]].slice()); pos[p].forEach(function (c) { g[c] = p }) }
    return { n: n, seats: seats, g: g, pos: pos, t: 0, pass: opt.pass !== false, stop: opt.stop !== false, anti: opt.anti !== false }
}
function clone(s) {
    return { n: s.n, seats: s.seats, g: s.g.slice(), pos: s.pos.map(function (a) { return a.slice() }), t: s.t, pass: s.pass, stop: s.stop, anti: s.anti }
}

// a hole in a triangle that is neither the player's start nor the player's goal
function foreign(s, p, c) { var k = CORNER[c]; return k >= 0 && k !== s.seats[p] && k !== goalOf(s.seats[p]) }

// Every hole the marble on f can reach: steps to an empty neighbour, and chains of jumps over single marbles into empty
// holes. Returns { dest: [holes it may stop on], from: for each hole reached by jumping the hole it jumped from }.
function reach(s, f) {
    var p = s.g[f], g = s.g, from = {}, dest = [], seen = {}, q = [f], i = 0
    seen[f] = true
    while (i < q.length) {
        var c = q[i++]
        for (var d = 0; d < 6; d++) {
            var o = NB[c * 6 + d], l = JP[c * 6 + d]
            if (l < 0 || seen[l] || g[l] >= 0 || o === f || g[o] < 0) continue
            seen[l] = true; from[l] = c
            if (s.pass || !foreign(s, p, l)) q.push(l)
            if (s.stop || !foreign(s, p, l) || CORNER[f] === CORNER[l]) dest.push(l)
        }
    }
    for (var e = 0; e < 6; e++) {
        var h = NB[f * 6 + e]
        if (h >= 0 && g[h] < 0 && (s.stop || !foreign(s, p, h) || CORNER[f] === CORNER[h])) dest.push(h)
    }
    return { dest: dest, from: from }
}
// Moves of player p: [{ f, t }]
function moves(s, p) {
    if (p === undefined) p = s.t
    var out = []
    s.pos[p].forEach(function (f) {
        reach(s, f).dest.forEach(function (t) { out.push({ f: f, t: t }) })
    })
    return out
}
// The holes of the shortest way from f to t, without f: a single step, or the chain with the fewest jumps
function route(s, f, t) {
    var r = reach(s, f), step = false
    for (var d = 0; d < 6; d++) if (NB[f * 6 + d] === t) step = true
    if (step) return [t]
    var path = [], c = t
    while (c !== f && c !== undefined) { path.unshift(c); c = r.from[c] }
    return path
}
function isLegal(s, m) { var o = s.g[m.f] === s.t ? reach(s, m.f).dest : []; return o.indexOf(m.t) >= 0 }

function apply(s, m) {
    var r = clone(s), p = r.g[m.f]
    do1(r, p, m.f, m.t)
    r.t = (s.t + 1) % s.n
    return r
}
// move a marble in place (the searches use this and undo it)
function do1(s, p, f, t) {
    s.g[f] = -1; s.g[t] = p
    var a = s.pos[p]; a[a.indexOf(f)] = t
}

// the player whose goal is full (at least one of their own marbles in it); -1 if nobody. The player who just moved first.
function winner(s, mover) {
    for (var k = 0; k < s.n; k++) {
        var p = (mover + k) % s.n
        if (inGoal(s, p) >= MARBLES || (s.anti && filled(s, p))) return p
    }
    return -1
}
function inGoal(s, p) { var n = 0; CORNER_CELLS[goalOf(s.seats[p])].forEach(function (c) { if (s.g[c] === p) n++ }); return n }
function filled(s, p) {
    var own = 0, goal = CORNER_CELLS[goalOf(s.seats[p])]
    for (var i = 0; i < goal.length; i++) { if (s.g[goal[i]] < 0) return false; if (s.g[goal[i]] === p) own++ }
    return own > 0
}
// After a move: makes the player to move (s.t, the next one) a player who has a move, skipping those who have none.
// Returns the players skipped, or null when nobody can move.
function settle(s) {
    var skipped = []
    for (var k = 0; k < s.n; k++) {
        var p = (s.t + k) % s.n
        if (moves(s, p).length) { s.t = p; return skipped }
        skipped.push(p)
    }
    return null
}

// ── the computer players ─────────────────────────────────────────────────────────────────────────────────────────
// the number of steps between a hole and the tip of a corner
function dist(c, corner) { var t = TIP[corner]; return Math.max(Math.abs(X[c] - X[t]), Math.abs(Y[c] - Y[t]), Math.abs(Z[c] - Z[t])) }
// The best gain of any move of p in this position (0 when every move is a step back)
function bestGain(s, p) {
    var best = 0, v = COST[goalOf(s.seats[p])]
    s.pos[p].forEach(function (f) { reach(s, f).dest.forEach(function (t) { var x = v[f] - v[t]; if (x > best) best = x }) })
    return best
}
// the best of p's two next moves in the position, counting the first fully and the second a bit less
function twoMoves(s, p, w) {
    var v = COST[goalOf(s.seats[p])], best = 0
    s.pos[p].forEach(function (f) {
        reach(s, f).dest.forEach(function (t) {
            var a = v[f] - v[t]
            do1(s, p, f, t)
            var x = a + w * bestGain(s, p)
            do1(s, p, t, f)
            if (x > best) best = x
        })
    })
    return best
}

// LEVELS: depth 1 = the move that gains most (with noise and sometimes a random move); 2 = best of two own moves in a row;
// 3 = also looks at three own moves and at what the next player could do with the position left behind
var LEVELS = [{ depth: 1, noise: 5, slip: 0.2 }, { depth: 2, noise: 0.5, slip: 0 }, { depth: 3, noise: 0.05, slip: 0 }]
function levelOf(v) { return v === "easy" || v === 0 ? 0 : v === "hard" || v === 2 ? 2 : 1 }
var WON = 1e6
var HINT = { depth: 3, noise: 0, slip: 0 }

// The search is cut into small steps. newSearch(s, opt, rnd) makes it, stepSearch(S, ms) works for about ms milliseconds
// and returns true when done, searchMove(S) is the move. rnd is a function giving [0, 1) (Math.random by default).
function newSearch(s, opt, rnd) {
    var S = { s: clone(s), p: s.t, opt: opt, rnd: rnd || Math.random, all: moves(s, s.t), i: 0, score: [], done: false, best: null, stage: 0, top: [], j: 0 }
    if (!S.all.length) S.done = true
    else if (opt.slip && S.rnd() < opt.slip) { S.best = S.all[Math.floor(S.rnd() * S.all.length)]; S.done = true }
    return S
}
function stepSearch(S, sliceMs) {
    if (S.done) return true
    var t0 = Date.now(), s = S.s, p = S.p, o = S.opt, v = COST[goalOf(s.seats[p])]
    while (S.stage === 0 && S.i < S.all.length) {
        var m = S.all[S.i++], x = v[m.f] - v[m.t]
        do1(s, p, m.f, m.t)
        var w = winner(s, p)                         // a win is worth everything, giving another player the win nothing
        if (w >= 0) x = w === p ? WON : -WON
        else if (o.depth > 1) x += 0.7 * bestGain(s, p)
        do1(s, p, m.t, m.f)
        S.score.push(x + S.rnd() * o.noise)
        if (Date.now() - t0 >= sliceMs) return false
    }
    if (S.stage === 0) {
        var idx = S.all.map(function (m, k) { return k }).sort(function (a, b) { return S.score[b] - S.score[a] })
        S.top = idx.slice(0, o.depth > 2 ? 12 : 1)
        S.stage = 1
    }
    while (S.j < S.top.length) {
        var k = S.top[S.j++], mv = S.all[k]
        if (o.depth > 2 && Math.abs(S.score[k]) < WON / 2) {
            // three own moves: this move, then the best two after it; minus what the next player gains from the new position
            do1(s, p, mv.f, mv.t)
            var a = v[mv.f] - v[mv.t], q = (p + 1) % s.n
            var third = twoMoves(s, p, 0.7)
            var opp = q === p ? 0 : bestGain(s, q)
            do1(s, p, mv.t, mv.f)
            S.score[k] = a + 0.7 * third - 0.4 * opp + S.rnd() * o.noise
        }
        if (Date.now() - t0 >= sliceMs) return false
    }
    var best = S.top[0]
    S.top.forEach(function (k) { if (S.score[k] > S.score[best]) best = k })
    S.best = S.all[best]; S.done = true
    return true
}
function searchMove(S) { return S.best }
// the whole search in one go (tests)
function chooseMove(s, level, rnd) {
    var S = newSearch(s, LEVELS[levelOf(level)], rnd)
    while (!stepSearch(S, 1e9)) { /* until done */ }
    return searchMove(S)
}

// What kind of move this is, for the hint: { kind: "win" | "enter" | "straggler" | "chain" | "step", n } (n = steps closer to the goal)
function moveKind(s, m) {
    var p = s.g[m.f], goal = goalOf(s.seats[p]), r = apply(s, m)
    if (winner(r, p) === p) return { kind: "win", n: 0 }
    var n = dist(m.f, goal) - dist(m.t, goal)
    if (CORNER[m.t] === goal && CORNER[m.f] !== goal) return { kind: "enter", n: n }
    if (route(s, m.f, m.t).length > 1) return { kind: "chain", n: n }
    var worst = 0, v = COST[goal]
    s.pos[p].forEach(function (c) { if (v[c] > worst) worst = v[c] })
    return v[m.f] >= worst - 0.001 && n > 0 ? { kind: "straggler", n: n } : { kind: "step", n: n }
}

// ── saving ───────────────────────────────────────────────────────────────────────────────────────────────────────
// What a game in progress looks like when saved: { s: state, last, hints, humans }. true when it is a game we can resume.
function validGame(g) {
    if (!g || typeof g !== "object" || !g.s || typeof g.s !== "object") return false
    var s = g.s, n = s.n
    if (!SEATINGS[n] || !Array.isArray(s.seats) || s.seats.join() !== SEATINGS[n].join()) return false
    if (!Array.isArray(s.g) || s.g.length !== HOLES || !Array.isArray(s.pos) || s.pos.length !== n) return false
    if (typeof s.t !== "number" || Math.floor(s.t) !== s.t || s.t < 0 || s.t >= n) return false
    if (typeof s.pass !== "boolean" || typeof s.stop !== "boolean" || typeof s.anti !== "boolean") return false
    for (var c = 0; c < HOLES; c++) if (typeof s.g[c] !== "number" || Math.floor(s.g[c]) !== s.g[c] || s.g[c] < -1 || s.g[c] >= n) return false
    for (var p = 0; p < n; p++) {
        if (!Array.isArray(s.pos[p]) || s.pos[p].length !== MARBLES) return false
        for (var i = 0; i < MARBLES; i++) { var h = s.pos[p][i]; if (typeof h !== "number" || h < 0 || h >= HOLES || s.g[h] !== p) return false }
        if (new Set(s.pos[p]).size !== MARBLES) return false
    }
    if (g.humans !== "one" && g.humans !== "all") return false
    if (g.last !== null && g.last !== undefined && !(Array.isArray(g.last) && g.last.length >= 2 && g.last.length <= HOLES &&
        g.last.every(function (h) { return typeof h === "number" && h >= 0 && h < HOLES }))) return false
    return typeof g.hints === "number" && g.hints >= 0 && winner(s, s.t) < 0
}

if (typeof module !== "undefined") module.exports = {
    MARBLES: MARBLES, HOLES: HOLES, SEATINGS: SEATINGS, UX: UX, UY: UY, X: X, Y: Y, Z: Z, NB: NB, CORNER: CORNER, CORNER_CELLS: CORNER_CELLS, TIP: TIP,
    COST: COST, LEVELS: LEVELS, HINT: HINT, goalOf: goalOf, newState: newState, clone: clone, reach: reach, moves: moves, route: route,
    isLegal: isLegal, apply: apply, winner: winner, inGoal: inGoal, settle: settle, levelOf: levelOf,
    newSearch: newSearch, stepSearch: stepSearch, searchMove: searchMove, chooseMove: chooseMove, moveKind: moveKind, validGame: validGame
}
