.pragma library
// Quoridor-style pawn race on a 9x9 board. Squares are 0..80 (r = floor(s/9), c = s%9).
// Player "a" (you) starts at the bottom centre and wants row 0; player "b" (tablet) starts at the top and wants row 8.
// Walls sit in the grooves between squares. H[r*8+c] is a horizontal wall under squares (r,c) and (r,c+1) (anchor r,c in 0..7).
// V[r*8+c] is a vertical wall to the right of squares (r,c) and (r+1,c). Each side has 10 walls.
var DR = [-1, 1, 0, 0], DC = [0, 0, -1, 1];   // up, down, left, right
var GOAL = { a: 0, b: 8 };

function other(side) { return side === "a" ? "b" : "a" }
function row(s) { return Math.floor(s / 9) }
function col(s) { return s % 9 }
function sq(r, c) { return r * 9 + c }

function start() {
    var H = [], V = [];
    for (var i = 0; i < 64; i++) { H.push(false); V.push(false) }
    return { H: H, V: V, pa: sq(8, 4), pb: sq(0, 4), wa: 10, wb: 10 };
}
function pos(st, side) { return side === "a" ? st.pa : st.pb }
function walls(st, side) { return side === "a" ? st.wa : st.wb }

// Can a pawn on s step in direction d (0 up, 1 down, 2 left, 3 right) without leaving the board or crossing a wall?
function canStep(st, s, d) {
    var r = row(s), c = col(s), nr = r + DR[d], nc = c + DC[d];
    if (nr < 0 || nr > 8 || nc < 0 || nc > 8) return false;
    if (d < 2) {
        var R = Math.min(r, nr);   // the boundary between rows R and R+1, crossed in column c
        if ((c <= 7 && st.H[R * 8 + c]) || (c >= 1 && st.H[R * 8 + c - 1])) return false;
    } else {
        var C = Math.min(c, nc);   // the boundary between columns C and C+1, crossed in row r
        if ((r <= 7 && st.V[r * 8 + C]) || (r >= 1 && st.V[(r - 1) * 8 + C])) return false;
    }
    return true;
}

// Squares a pawn on s can step to, including straight and diagonal jumps over the other pawn o.
function pawnMoves(st, s, o) {
    var out = [];
    for (var d = 0; d < 4; d++) {
        if (!canStep(st, s, d)) continue;
        var n = sq(row(s) + DR[d], col(s) + DC[d]);
        if (n !== o) { out.push(n); continue }
        if (canStep(st, o, d)) { out.push(sq(row(o) + DR[d], col(o) + DC[d])); continue }
        var side = d < 2 ? [2, 3] : [0, 1];
        for (var k = 0; k < 2; k++) {
            var e = side[k];
            if (canStep(st, o, e)) out.push(sq(row(o) + DR[e], col(o) + DC[e]));
        }
    }
    return out;
}

// Shortest number of steps from s to the goal row for side (ignores pawns). 99 if none.
var SEEN = new Int32Array(81), QUE = new Int32Array(81), STEP = new Int32Array(81), STAMP = 0;
function dist(st, s, side) {
    var goal = GOAL[side];
    if (row(s) === goal) return 0;
    var stamp = ++STAMP, head = 0, tail = 0;
    QUE[tail++] = s; SEEN[s] = stamp; STEP[s] = 0;
    while (head < tail) {
        var cur = QUE[head++];
        for (var d = 0; d < 4; d++) {
            if (!canStep(st, cur, d)) continue;
            var n = sq(row(cur) + DR[d], col(cur) + DC[d]);
            if (SEEN[n] === stamp) continue;
            SEEN[n] = stamp; STEP[n] = STEP[cur] + 1;
            if (row(n) === goal) return STEP[n];
            QUE[tail++] = n;
        }
    }
    return 99;
}

function placeWall(st, kind, r, c) {
    var H = st.H.slice(), V = st.V.slice();
    if (kind === 0) H[r * 8 + c] = true; else V[r * 8 + c] = true;
    return { H: H, V: V, pa: st.pa, pb: st.pb, wa: st.wa, wb: st.wb };
}

// Is a wall of `kind` (0 horizontal, 1 vertical) with anchor (r,c) legal? It must not overlap or cross another wall,
// and both pawns must still have a path to their goal rows.
function canPlace(st, kind, r, c) {
    if (r < 0 || r > 7 || c < 0 || c > 7) return false;
    var i = r * 8 + c;
    if (kind === 0) {
        if (st.H[i] || (c > 0 && st.H[i - 1]) || (c < 7 && st.H[i + 1]) || st.V[i]) return false;
    } else {
        if (st.V[i] || (r > 0 && st.V[i - 8]) || (r < 7 && st.V[i + 8]) || st.H[i]) return false;
    }
    var ns = placeWall(st, kind, r, c);
    return dist(ns, ns.pa, "a") < 99 && dist(ns, ns.pb, "b") < 99;
}

// Legal actions for side: { type: "move", to } or { type: "wall", kind, r, c }
// For search, walls are only considered near the opponent's pawn (the ones that can slow it down).
function moves(st, side) {
    var out = [], me = pos(st, side), op = pos(st, other(side));
    var pm = pawnMoves(st, me, op);
    for (var i = 0; i < pm.length; i++) out.push({ type: "move", to: pm[i] });
    if (walls(st, side) > 0) {
        var orow = row(op), ocol = col(op);
        for (var kind = 0; kind < 2; kind++) for (var r = Math.max(0, orow - 3); r <= Math.min(7, orow + 2); r++)
            for (var c = Math.max(0, ocol - 3); c <= Math.min(7, ocol + 2); c++) {
                if (canPlace(st, kind, r, c)) out.push({ type: "wall", kind: kind, r: r, c: c });
            }
    }
    return out;
}

function apply(st, m, side) {
    var ns = { H: st.H, V: st.V, pa: st.pa, pb: st.pb, wa: st.wa, wb: st.wb };
    if (m.type === "move") {
        if (side === "a") ns.pa = m.to; else ns.pb = m.to;
        return ns;
    }
    ns = placeWall(st, m.kind, m.r, m.c);
    if (side === "a") ns.wa = st.wa - 1; else ns.wb = st.wb - 1;
    return ns;
}

function won(st) {
    if (row(st.pa) === 0) return "a";
    if (row(st.pb) === 8) return "b";
    return "";
}

// Evaluation from `side`'s view: opponent's distance minus own distance, with a small cost for walls spent.
function evalFor(st, side) {
    var op = other(side);
    var dMe = dist(st, pos(st, side), side), dOp = dist(st, pos(st, op), op);
    var spent = (10 - walls(st, side)) - (10 - walls(st, op));
    return (dOp - dMe) - 0.3 * spent;
}

// Choose a move for `side`. level 0 easy, 1 medium (one ply), 2 hard (two ply, on the best candidates).
function choose(st, side, level, rnd) {
    var R = rnd || Math.random;
    var ms = moves(st, side), op = other(side);
    if (!ms.length) return null;
    var scored = [];
    for (var i = 0; i < ms.length; i++) {
        var ns = apply(st, ms[i], side);
        if (won(ns) === side) return ms[i];
        scored.push({ m: ms[i], s: evalFor(ns, side) });
    }
    if (level === 0 && R() < 0.3) {
        var pm = scored.filter(function(x) { return x.m.type === "move" });
        if (pm.length) return pm[Math.floor(R() * pm.length)].m;
    }
    if (level === 0) {
        for (var j = 0; j < scored.length; j++) scored[j].s += R() * 2.5;
    }
    scored.sort(function(x, y) { return y.s - x.s });
    if (level < 2) return scored[0].m;
    // two ply: for the top candidates, assume the opponent picks the reply that is worst for us
    var K = Math.min(6, scored.length), best = null, bv = -Infinity;
    for (var k = 0; k < K; k++) {
        var cand = scored[k].m, nsA = apply(st, cand, side);
        var rep = moves(nsA, op), reps = [];
        for (var t = 0; t < rep.length; t++) {
            var nsB = apply(nsA, rep[t], op);
            if (won(nsB) === op) { reps = null; break }
            reps.push({ s: evalFor(nsB, side) });
        }
        var worst = reps === null ? -1000 : Infinity;
        if (reps) for (var u = 0; u < reps.length; u++) if (reps[u].s < worst) worst = reps[u].s;
        if (reps && !reps.length) worst = scored[k].s;
        if (worst > bv) { bv = worst; best = cand }
    }
    return best;
}

// ---- Hint: the move the AI would play for "a" (you). { m: {type:"move",to} | {type:"wall",kind,r,c}, why } ----
function hint(st) {
    var m = choose(st, "a", 2, Math.random); if (!m) return null
    var ns = apply(st, m, "a"), why
    // t: "Reaches the top row and wins"  // t: "Steps along your shortest route (%1 to go)"  // t: "Slows the tablet by 1 step"  // t: "Slows the tablet by %1 steps"
    if (m.type === "move") {
        var d1 = dist(ns, ns.pa, "a")
        why = d1 === 0 ? "Reaches the top row and wins" : "Steps along your shortest route (" + d1 + " to go)"
    } else {
        var gain = dist(ns, ns.pb, "b") - dist(st, st.pb, "b")
        why = "Slows the tablet by " + gain + (gain === 1 ? " step" : " steps")
    }
    return { m: m, why: why }
}
if (typeof module !== "undefined") module.exports = { start: start, moves: moves, apply: apply, canPlace: canPlace, dist: dist, pawnMoves: pawnMoves, placeWall: placeWall, hint: hint }
