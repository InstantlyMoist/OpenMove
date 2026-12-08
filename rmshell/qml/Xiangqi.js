.pragma library
// Xiangqi (Chinese chess) rules and a small alpha-beta search for the tablet's moves. No Qt or QML references, so Node can load it for tests.
//
// Board: 90 points, index i = r * 9 + c. Row r = 0 is the top (Black's back rank), r = 9 is the bottom (Red's).
// Column c = 0 is the left-hand file, c = 8 the right-hand file. Pieces sit on the points, not in the squares.
// A point is null or { t, s }: t = K (general / king), A (advisor), E (elephant), H (horse), R (chariot),
// C (cannon), P (soldier / pawn); s = "r" (Red, moves first, starts at the bottom) or "b" (Black, starts at the top).
// A state is { b: points, turn: "r" | "b" }. A move is { from, to }.

var MATE = 100000;
var VALUE = { K: 0, R: 900, C: 450, H: 400, A: 200, E: 200, P: 100 };

// Horse moves as [dr, dc, er, ec]: the destination offset, and the "leg" point that must be empty.
var HORSE = [[-2, -1, -1, 0], [-2, 1, -1, 0], [2, -1, 1, 0], [2, 1, 1, 0],
             [-1, -2, 0, -1], [1, -2, 0, -1], [-1, 2, 0, 1], [1, 2, 0, 1]];
// Elephant moves as [dr, dc, er, ec]: the eye point in the middle of the two-step diagonal must be empty.
var ELEPHANT = [[-2, -2, -1, -1], [-2, 2, -1, 1], [2, -2, 1, -1], [2, 2, 1, 1]];
var ORTH = [[-1, 0], [1, 0], [0, -1], [0, 1]];
var DIAG = [[-1, -1], [-1, 1], [1, -1], [1, 1]];

function other(side) { return side === "r" ? "b" : "r"; }
function rowOf(i) { return Math.floor(i / 9); }
function colOf(i) { return i % 9; }
function idx(r, c) { return r * 9 + c; }
function inside(r, c) { return r >= 0 && r < 10 && c >= 0 && c < 9; }
// Each general is confined to a 3 x 3 palace at its own end of the board.
function inPalace(side, r, c) { return c >= 3 && c <= 5 && (side === "r" ? r >= 7 && r <= 9 : r >= 0 && r <= 2); }
// Elephants may never cross the river.
function ownHalf(side, r) { return side === "r" ? r >= 5 : r <= 4; }
// Soldiers gain sideways moves once they have crossed the river.
function crossed(side, r) { return side === "r" ? r <= 4 : r >= 5; }
// Row step for a soldier's forward move: Red moves up the board (row numbers fall).
function forwardRow(side) { return side === "r" ? -1 : 1; }

function empty() {
    var b = [];
    for (var i = 0; i < 90; i++) b.push(null);
    return { b: b, turn: "r" };
}

function start() {
    var st = empty();
    var back = ["R", "H", "E", "A", "K", "A", "E", "H", "R"];
    for (var c = 0; c < 9; c++) {
        st.b[idx(0, c)] = { t: back[c], s: "b" };
        st.b[idx(9, c)] = { t: back[c], s: "r" };
    }
    st.b[idx(2, 1)] = { t: "C", s: "b" }; st.b[idx(2, 7)] = { t: "C", s: "b" };
    st.b[idx(7, 1)] = { t: "C", s: "r" }; st.b[idx(7, 7)] = { t: "C", s: "r" };
    for (c = 0; c < 9; c += 2) {
        st.b[idx(3, c)] = { t: "P", s: "b" };
        st.b[idx(6, c)] = { t: "P", s: "r" };
    }
    return st;
}

function findKing(b, side) {
    for (var i = 0; i < 90; i++) if (b[i] && b[i].t === "K" && b[i].s === side) return i;
    return -1;
}

// The two generals may never face each other on an open file.
function facing(b) {
    var a = findKing(b, "r"), k = findKing(b, "b");
    if (a < 0 || k < 0 || colOf(a) !== colOf(k)) return false;
    var lo = Math.min(rowOf(a), rowOf(k)), hi = Math.max(rowOf(a), rowOf(k));
    for (var r = lo + 1; r < hi; r++) if (b[idx(r, colOf(a))]) return false;
    return true;
}

// True if a piece of side `by` attacks point sq. Looks outward from sq, so it's cheap enough for the tablet's search.
function attacked(b, sq, by) {
    var r = rowOf(sq), c = colOf(sq), k, n, p, qr, qc;
    // Chariot and cannon along the four lines. The first piece met is a screen for a cannon.
    for (k = 0; k < ORTH.length; k++) {
        var screen = false;
        for (n = 1; ; n++) {
            qr = r + ORTH[k][0] * n; qc = c + ORTH[k][1] * n;
            if (!inside(qr, qc)) break;
            p = b[idx(qr, qc)];
            if (!p) continue;
            if (!screen) {
                if (p.s === by && p.t === "R") return true;
                screen = true;
            } else {
                if (p.s === by && p.t === "C") return true;
                break;
            }
        }
    }
    // Horse: it attacks sq from h if the leg next to h is empty.
    for (k = 0; k < HORSE.length; k++) {
        qr = r - HORSE[k][0]; qc = c - HORSE[k][1];
        if (!inside(qr, qc)) continue;
        p = b[idx(qr, qc)];
        if (!p || p.s !== by || p.t !== "H") continue;
        if (!b[idx(qr + HORSE[k][2], qc + HORSE[k][3])]) return true;
    }
    // Soldier: straight ahead, or sideways once it has crossed the river.
    qr = r - forwardRow(by);
    if (inside(qr, c)) { p = b[idx(qr, c)]; if (p && p.s === by && p.t === "P") return true; }
    for (k = -1; k <= 1; k += 2) {
        qc = c + k;
        if (!inside(r, qc)) continue;
        p = b[idx(r, qc)];
        if (p && p.s === by && p.t === "P" && crossed(by, r)) return true;
    }
    // General and advisor: only ever checked against a point inside the palace (where kings stand).
    for (k = 0; k < ORTH.length; k++) {
        qr = r + ORTH[k][0]; qc = c + ORTH[k][1];
        if (!inside(qr, qc)) continue;
        p = b[idx(qr, qc)];
        if (p && p.s === by && p.t === "K") return true;
    }
    for (k = 0; k < DIAG.length; k++) {
        qr = r + DIAG[k][0]; qc = c + DIAG[k][1];
        if (!inside(qr, qc)) continue;
        p = b[idx(qr, qc)];
        if (p && p.s === by && p.t === "A") return true;
    }
    // Elephant: two diagonal steps, eye empty; it can only stand on its own half of the board.
    for (k = 0; k < ELEPHANT.length; k++) {
        qr = r - ELEPHANT[k][0]; qc = c - ELEPHANT[k][1];
        if (!inside(qr, qc)) continue;
        p = b[idx(qr, qc)];
        if (!p || p.s !== by || p.t !== "E" || !ownHalf(by, qr) || !ownHalf(by, r)) continue;
        if (!b[idx(qr + ELEPHANT[k][2], qc + ELEPHANT[k][3])]) return true;
    }
    return false;
}

function inCheck(st, side) {
    var k = findKing(st.b, side);
    return k >= 0 && attacked(st.b, k, other(side));
}

function pseudoMoves(st, side) {
    var b = st.b, out = [];
    for (var i = 0; i < 90; i++) {
        var p = b[i];
        if (!p || p.s !== side) continue;
        var r = rowOf(i), c = colOf(i), k, nr, nc, j, q, n;
        if (p.t === "K" || p.t === "A") {
            var steps = p.t === "K" ? ORTH : DIAG;
            for (k = 0; k < steps.length; k++) {
                nr = r + steps[k][0]; nc = c + steps[k][1];
                if (!inPalace(side, nr, nc)) continue;
                j = idx(nr, nc); q = b[j];
                if (!q || q.s !== side) out.push({ from: i, to: j });
            }
        } else if (p.t === "E") {
            for (k = 0; k < ELEPHANT.length; k++) {
                nr = r + ELEPHANT[k][0]; nc = c + ELEPHANT[k][1];
                if (!inside(nr, nc) || !ownHalf(side, nr)) continue;
                if (b[idx(r + ELEPHANT[k][2], c + ELEPHANT[k][3])]) continue;
                j = idx(nr, nc); q = b[j];
                if (!q || q.s !== side) out.push({ from: i, to: j });
            }
        } else if (p.t === "H") {
            for (k = 0; k < HORSE.length; k++) {
                nr = r + HORSE[k][0]; nc = c + HORSE[k][1];
                if (!inside(nr, nc)) continue;
                if (b[idx(r + HORSE[k][2], c + HORSE[k][3])]) continue;
                j = idx(nr, nc); q = b[j];
                if (!q || q.s !== side) out.push({ from: i, to: j });
            }
        } else if (p.t === "R") {
            for (k = 0; k < ORTH.length; k++) {
                for (n = 1; ; n++) {
                    nr = r + ORTH[k][0] * n; nc = c + ORTH[k][1] * n;
                    if (!inside(nr, nc)) break;
                    j = idx(nr, nc); q = b[j];
                    if (q && q.s === side) break;
                    out.push({ from: i, to: j });
                    if (q) break;
                }
            }
        } else if (p.t === "C") {
            for (k = 0; k < ORTH.length; k++) {
                var screen = false;
                for (n = 1; ; n++) {
                    nr = r + ORTH[k][0] * n; nc = c + ORTH[k][1] * n;
                    if (!inside(nr, nc)) break;
                    j = idx(nr, nc); q = b[j];
                    if (!screen) {
                        if (q) screen = true;
                        else out.push({ from: i, to: j });
                    } else if (q) {
                        if (q.s !== side) out.push({ from: i, to: j });
                        break;
                    }
                }
            }
        } else {
            // Soldier.
            nr = r + forwardRow(side);
            if (inside(nr, c)) { j = idx(nr, c); q = b[j]; if (!q || q.s !== side) out.push({ from: i, to: j }); }
            if (crossed(side, r)) {
                for (k = -1; k <= 1; k += 2) {
                    nc = c + k;
                    if (!inside(r, nc)) continue;
                    j = idx(r, nc); q = b[j];
                    if (!q || q.s !== side) out.push({ from: i, to: j });
                }
            }
        }
    }
    return out;
}

// Fully legal moves for the side to move: its general must not be left in check, and the generals must not face.
function legalMoves(st) {
    var side = st.turn, all = pseudoMoves(st, side), out = [];
    for (var k = 0; k < all.length; k++) {
        var ns = apply(st, all[k]);
        var ko = findKing(ns.b, side);
        if (ko >= 0 && attacked(ns.b, ko, other(side))) continue;
        if (facing(ns.b)) continue;
        out.push(all[k]);
    }
    return out;
}

function apply(st, m) {
    var b = st.b.slice();
    b[m.to] = b[m.from];
    b[m.from] = null;
    return { b: b, turn: other(st.turn) };
}

function key(st) {
    var s = "";
    for (var i = 0; i < 90; i++) {
        var p = st.b[i];
        s += p ? p.s + p.t : "..";
    }
    return s + st.turn;
}

function repeats(hist, k) {
    var n = 0;
    for (var i = 0; i < hist.length; i++) if (hist[i] === k) n++;
    return n;
}

// Result for the side to move. hist = keys of every position so far, including the current one.
// Having no legal move is a loss (checkmate, or stalemate, which also loses in xiangqi).
// Three repetitions of a position is a draw here (the perpetual-check rule is not applied).
function status(st, hist) {
    var me = st.turn, chk = inCheck(st, me);
    if (hist && repeats(hist, key(st)) >= 3) return { over: true, winner: null, draw: true, check: chk, text: "Draw by repetition" };
    if (!legalMoves(st).length) {
        return { over: true, winner: other(me), draw: false, check: chk, text: chk ? "Checkmate" : "Stalemate" };
    }
    return { over: false, winner: null, draw: false, check: chk, text: chk ? "Check" : "" };
}

// Material, a bonus for crossed soldiers, and a bonus for horses and cannons near the middle file.
function evalFor(st, side) {
    var v = 0;
    for (var i = 0; i < 90; i++) {
        var p = st.b[i];
        if (!p) continue;
        var r = rowOf(i), c = colOf(i), val = VALUE[p.t];
        if (p.t === "P" && crossed(p.s, r)) val += 80;
        if (p.t === "H" || p.t === "C") val += (4 - Math.abs(c - 4)) * 6;
        v += p.s === side ? val : -val;
    }
    return v;
}

function ordered(st, ms) {
    var scored = [];
    for (var k = 0; k < ms.length; k++) {
        var t = st.b[ms[k].to], s = t ? VALUE[t.t] + 10 : 0;
        scored.push({ m: ms[k], s: s });
    }
    scored.sort(function (a, b) { return b.s - a.s; });
    var out = [];
    for (k = 0; k < scored.length; k++) out.push(scored[k].m);
    return out;
}

function negamax(st, depth, alpha, beta, ctx, ply) {
    if (ctx.stop) return 0;
    ctx.nodes++;
    if ((ctx.nodes & 127) === 0 && Date.now() > ctx.deadline) { ctx.stop = true; return 0; }
    if (depth <= 0) return evalFor(st, st.turn);
    var ms = legalMoves(st);
    if (!ms.length) return -MATE + ply;
    ms = ordered(st, ms);
    var best = -Infinity;
    for (var k = 0; k < ms.length; k++) {
        var v = -negamax(apply(st, ms[k]), depth - 1, -beta, -alpha, ctx, ply + 1);
        if (ctx.stop) return 0;
        if (v > best) best = v;
        if (best > alpha) alpha = best;
        if (alpha >= beta) break;
    }
    return best;
}

function searchRoot(st, depth, ctx, noise, rnd) {
    var ms = ordered(st, legalMoves(st)), best = null, bv = -Infinity, alpha = -Infinity;
    for (var k = 0; k < ms.length; k++) {
        var v = -negamax(apply(st, ms[k]), depth - 1, -Infinity, -alpha, ctx, 1);
        if (ctx.stop) return null;
        if (noise) v += rnd() * noise;
        if (v > bv) { bv = v; best = ms[k]; }
        if (v > alpha) alpha = v;
    }
    return { m: best, v: bv };
}

// Computer move. level 0 = Easy (1 ply, some randomness), 1 = Medium (2 ply), 2 = Hard (3 ply).
// opts.ms is the time limit for the deeper searches; the best move from the last finished depth is used.
function choose(st, level, opts) {
    opts = opts || {};
    var rnd = opts.rnd || Math.random;
    var ms = legalMoves(st);
    if (!ms.length) return null;
    var maxDepth = [1, 2, 3][level] || 1;
    var ctx = { deadline: Date.now() + (opts.ms || 2500), nodes: 0, stop: false };
    var best = ms[0];
    for (var d = 1; d <= maxDepth; d++) {
        var r = searchRoot(st, d, ctx, level === 0 ? 150 : 0, rnd);
        if (!r) break;
        if (r.m) best = r.m;
        if (Math.abs(r.v) > MATE / 2) break;
    }
    return best;
}

// Latin letter for the piece, or the traditional Chinese character (needs a CJK font on the tablet).
var LATIN = { K: "K", A: "A", E: "E", H: "H", R: "R", C: "C", P: "P" };
var HANZI_RED = { K: "帥", A: "仕", E: "相", H: "傌", R: "俥", C: "炮", P: "兵" };
var HANZI_BLACK = { K: "將", A: "士", E: "象", H: "馬", R: "車", C: "砲", P: "卒" };
function label(p) { return LATIN[p.t]; }
function hanzi(p) { return p.s === "r" ? HANZI_RED[p.t] : HANZI_BLACK[p.t]; }

if (typeof module !== "undefined") module.exports = {
    MATE: MATE, other: other, empty: empty, start: start, legalMoves: legalMoves, apply: apply,
    inCheck: inCheck, status: status, key: key, choose: choose, evalFor: evalFor, label: label, hanzi: hanzi,
    rowOf: rowOf, colOf: colOf, idx: idx, findKing: findKing, facing: facing, attacked: attacked,
    pseudoMoves: pseudoMoves, inPalace: inPalace
};
