.pragma library
// Shogi (Japanese chess) rules and a small alpha-beta search for the tablet's moves. No Qt or QML references, so Node can load it for tests.
//
// Board: 81 cells, index i = r * 9 + c. Row r = 0 is the top row (Gote's back rank), r = 8 is the bottom row (Sente's).
// Column c = 0 is the left-hand column; the files run 9..1 from left to right, so c = 9 - file.
// A cell is null or { t, s, p }: t = the piece letter (K R B G S N L P, always the unpromoted letter),
// s = the side ("b" = Sente, starts at the bottom, moves up and moves first; "w" = Gote, starts at the top),
// p = true when promoted.
// A state is { b: cells, h: { b: hand, w: hand }, turn: "b" | "w" }. A hand counts captured pieces by letter.
// A move is { from, to, promote } or, for a drop, { from: -1, to, drop: letter, promote: false }.

var MATE = 100000;
var HAND_ORDER = ["R", "B", "G", "S", "N", "L", "P"];

var G_STEPS = [[-1, 0], [-1, -1], [-1, 1], [0, -1], [0, 1], [1, 0]];
var S_STEPS = [[-1, 0], [-1, -1], [-1, 1], [1, -1], [1, 1]];
var K_STEPS = [[-1, 0], [-1, -1], [-1, 1], [0, -1], [0, 1], [1, 0], [1, -1], [1, 1]];
var N_STEPS = [[-2, -1], [-2, 1]];
var P_STEPS = [[-1, 0]];
var ORTH = [[-1, 0], [1, 0], [0, -1], [0, 1]];
var DIAG = [[-1, -1], [-1, 1], [1, -1], [1, 1]];
var L_SLIDE = [[-1, 0]];
var ALL_DIRS = K_STEPS;
var ALL_STEP_VECS = K_STEPS.concat(N_STEPS);

var VALUE = { K: 0, R: 1000, B: 850, G: 600, S: 550, N: 400, L: 350, P: 120 };
var PROMOTED_VALUE = { R: 1300, B: 1100, G: 600, S: 600, N: 600, L: 600, P: 600 };

function other(side) { return side === "w" ? "b" : "w"; }
function fwd(side) { return side === "b" ? 1 : -1; }   // maps forward-unit offsets (dr < 0 = forward) to board rows
function rowOf(i) { return Math.floor(i / 9); }
function colOf(i) { return i % 9; }
function idx(r, c) { return r * 9 + c; }
function inside(r, c) { return r >= 0 && r < 9 && c >= 0 && c < 9; }
// The promotion zone is the three rows furthest from the owner (rows 0-2 for Sente, 6-8 for Gote).
function inZone(side, r) { return side === "b" ? r <= 2 : r >= 6; }
// A piece on its last rank (or, for knights, its last two ranks) can't move on, so it must promote.
function mustPromote(t, side, r) {
    if (t === "P" || t === "L") return side === "b" ? r === 0 : r === 8;
    if (t === "N") return side === "b" ? r <= 1 : r >= 7;
    return false;
}

function zeroHand() { var h = {}; for (var k = 0; k < HAND_ORDER.length; k++) h[HAND_ORDER[k]] = 0; return h; }

function empty() {
    var b = [];
    for (var i = 0; i < 81; i++) b.push(null);
    return { b: b, h: { b: zeroHand(), w: zeroHand() }, turn: "b" };
}

// The standard setup. Sente's rook is on the 2nd file of its second rank (c = 7), its bishop on the 8th file (c = 1).
function start() {
    var st = empty();
    var back = ["L", "N", "S", "G", "K", "G", "S", "N", "L"];
    for (var c = 0; c < 9; c++) {
        st.b[idx(0, c)] = { t: back[c], s: "w", p: false };
        st.b[idx(8, c)] = { t: back[c], s: "b", p: false };
        st.b[idx(2, c)] = { t: "P", s: "w", p: false };
        st.b[idx(6, c)] = { t: "P", s: "b", p: false };
    }
    st.b[idx(1, 1)] = { t: "R", s: "w", p: false };
    st.b[idx(1, 7)] = { t: "B", s: "w", p: false };
    st.b[idx(7, 1)] = { t: "B", s: "b", p: false };
    st.b[idx(7, 7)] = { t: "R", s: "b", p: false };
    return st;
}

// Movement of a piece: st = one-step offsets, sl = sliding directions. Offsets are {dr, dc} in the
// owner's own forward direction (dr < 0 is forward), so the same table works for both sides.
function defs(t, p) {
    if (p) {
        if (t === "R") return { st: DIAG, sl: ORTH };      // dragon: rook, plus one step diagonally
        if (t === "B") return { st: ORTH, sl: DIAG };      // horse: bishop, plus one step orthogonally
        return { st: G_STEPS, sl: [] };                    // other promoted pieces move as gold
    }
    switch (t) {
        case "K": return { st: K_STEPS, sl: [] };
        case "G": return { st: G_STEPS, sl: [] };
        case "S": return { st: S_STEPS, sl: [] };
        case "N": return { st: N_STEPS, sl: [] };
        case "P": return { st: P_STEPS, sl: [] };
        case "L": return { st: [], sl: L_SLIDE };
        case "R": return { st: [], sl: ORTH };
        default: return { st: [], sl: DIAG };
    }
}

function hasVec(list, dr, dc) {
    for (var k = 0; k < list.length; k++) if (list[k][0] === dr && list[k][1] === dc) return true;
    return false;
}

function findKing(b, side) {
    for (var i = 0; i < 81; i++) if (b[i] && b[i].t === "K" && b[i].s === side) return i;
    return -1;
}

// True if any piece of side `by` attacks cell sq. Walks back from sq, so it's cheap enough for the tablet's search.
function attacked(b, sq, by) {
    var r = rowOf(sq), c = colOf(sq), f = fwd(by), k, q, p, dr, dc, qr, qc;
    for (k = 0; k < ALL_STEP_VECS.length; k++) {
        dr = ALL_STEP_VECS[k][0]; dc = ALL_STEP_VECS[k][1];
        qr = r - f * dr; qc = c - f * dc;
        if (!inside(qr, qc)) continue;
        p = b[idx(qr, qc)];
        if (p && p.s === by && hasVec(defs(p.t, p.p).st, dr, dc)) return true;
    }
    for (k = 0; k < ALL_DIRS.length; k++) {
        dr = ALL_DIRS[k][0]; dc = ALL_DIRS[k][1];
        for (var n = 1; ; n++) {
            qr = r - f * dr * n; qc = c - f * dc * n;
            if (!inside(qr, qc)) break;
            p = b[idx(qr, qc)];
            if (p) {
                if (p.s === by && hasVec(defs(p.t, p.p).sl, dr, dc)) return true;
                break;
            }
        }
    }
    return false;
}

function inCheck(st, side) {
    var k = findKing(st.b, side);
    return k >= 0 && attacked(st.b, k, other(side));
}

// Moves for the side to move that ignore check (and the pawn-drop rule). addMove adds the promotion choices.
function addMove(out, from, to, p, side) {
    var r2 = rowOf(to);
    if (!p.p && p.t !== "K" && p.t !== "G" && (inZone(side, rowOf(from)) || inZone(side, r2))) {
        if (mustPromote(p.t, side, r2)) { out.push({ from: from, to: to, promote: true }); return; }
        out.push({ from: from, to: to, promote: false });
        out.push({ from: from, to: to, promote: true });
        return;
    }
    out.push({ from: from, to: to, promote: false });
}

function pseudoMoves(st, side) {
    var b = st.b, out = [], f = fwd(side);
    for (var i = 0; i < 81; i++) {
        var p = b[i];
        if (!p || p.s !== side) continue;
        var r = rowOf(i), c = colOf(i), d = defs(p.t, p.p), k, n, nr, nc, j, q;
        for (k = 0; k < d.st.length; k++) {
            nr = r + f * d.st[k][0]; nc = c + d.st[k][1];
            if (!inside(nr, nc)) continue;
            j = idx(nr, nc); q = b[j];
            if (q && q.s === side) continue;
            addMove(out, i, j, p, side);
        }
        for (k = 0; k < d.sl.length; k++) {
            for (n = 1; ; n++) {
                nr = r + f * d.sl[k][0] * n; nc = c + d.sl[k][1] * n;
                if (!inside(nr, nc)) break;
                j = idx(nr, nc); q = b[j];
                if (q) { if (q.s !== side) addMove(out, i, j, p, side); break; }
                addMove(out, i, j, p, side);
            }
        }
    }
    return out;
}

function dropMoves(st, side) {
    var b = st.b, out = [], hand = st.h[side];
    for (var t = 0; t < HAND_ORDER.length; t++) {
        var letter = HAND_ORDER[t];
        if (!hand[letter]) continue;
        for (var j = 0; j < 81; j++) {
            if (b[j]) continue;
            var r = rowOf(j), c = colOf(j);
            if (mustPromote(letter, side, r)) continue;
            if (letter === "P") {
                // Nifu: no second unpromoted pawn of the same side on one file.
                var clash = false;
                for (var rr = 0; rr < 9; rr++) {
                    var q = b[idx(rr, c)];
                    if (q && q.s === side && q.t === "P" && !q.p) { clash = true; break; }
                }
                if (clash) continue;
            }
            out.push({ from: -1, to: j, drop: letter, promote: false });
        }
    }
    return out;
}

// Returns a new state after move m. The input state is not changed.
function apply(st, m) {
    var me = st.turn, b = st.b.slice();
    var h = { b: Object.assign({}, st.h.b), w: Object.assign({}, st.h.w) };
    if (m.drop) {
        h[me][m.drop] = h[me][m.drop] - 1;
        b[m.to] = { t: m.drop, s: me, p: false };
    } else {
        var pc = b[m.from], cap = b[m.to];
        if (cap) h[me][cap.t] = (h[me][cap.t] || 0) + 1;
        b[m.to] = { t: pc.t, s: me, p: !!(pc.p || m.promote) };
        b[m.from] = null;
    }
    return { b: b, h: h, turn: other(me) };
}

// Fully legal moves for the side to move. A pawn drop that gives checkmate is not allowed.
function legalMoves(st) {
    var side = st.turn, all = pseudoMoves(st, side).concat(dropMoves(st, side)), out = [];
    for (var k = 0; k < all.length; k++) {
        var m = all[k], ns = apply(st, m);
        var ko = findKing(ns.b, side);
        if (ko >= 0 && attacked(ns.b, ko, other(side))) continue;
        if (m.drop === "P" && inCheck(ns, other(side)) && legalMoves(ns).length === 0) continue;
        out.push(m);
    }
    return out;
}

function key(st) {
    var s = "", i, p;
    for (i = 0; i < 81; i++) {
        p = st.b[i];
        s += p ? (p.s + p.t + (p.p ? "+" : "")) : ".";
    }
    var sides = ["b", "w"];
    for (var k = 0; k < 2; k++) {
        for (var t = 0; t < HAND_ORDER.length; t++) s += (st.h[sides[k]][HAND_ORDER[t]] || 0);
    }
    return s + st.turn;
}

function repeats(hist, k) {
    var n = 0;
    for (var i = 0; i < hist.length; i++) if (hist[i] === k) n++;
    return n;
}

// Game result for the side to move. hist = keys of every position so far, including the current one.
// winner is "b", "w" or null (still playing or a draw).
function status(st, hist) {
    var me = st.turn, chk = inCheck(st, me);
    if (hist && repeats(hist, key(st)) >= 4) return { over: true, winner: null, draw: true, check: chk, text: "Draw by repetition" };
    if (!legalMoves(st).length) {
        return { over: true, winner: other(me), draw: false, check: chk, text: chk ? "Checkmate" : "No legal move" };
    }
    return { over: false, winner: null, draw: false, check: chk, text: chk ? "Check" : "" };
}

function pieceValue(p) { return p.p ? PROMOTED_VALUE[p.t] : VALUE[p.t]; }

// Material plus a little for pawns that have advanced. Positive means good for `side`.
function evalFor(st, side) {
    var v = 0, i, p;
    for (i = 0; i < 81; i++) {
        p = st.b[i];
        if (!p) continue;
        var adv = p.s === "b" ? 8 - rowOf(i) : rowOf(i);
        var val = pieceValue(p) + (p.t === "P" && !p.p ? adv * 8 : 0);
        v += p.s === side ? val : -val;
    }
    var sides = ["b", "w"];
    for (var k = 0; k < 2; k++) {
        for (var t = 0; t < HAND_ORDER.length; t++) {
            var n = st.h[sides[k]][HAND_ORDER[t]] || 0;
            if (n) v += (sides[k] === side ? 1 : -1) * n * VALUE[HAND_ORDER[t]];
        }
    }
    return v;
}

// Captures and promotions first, so alpha-beta cuts more.
function ordered(st, ms) {
    var scored = [], k;
    for (k = 0; k < ms.length; k++) {
        var m = ms[k], s = 0;
        if (!m.drop && st.b[m.to]) s += VALUE[st.b[m.to].t] + 10;
        if (m.promote) s += 500;
        if (m.drop) s += 50;
        scored.push({ m: m, s: s });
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
    var ms = legalMoves(st);
    if (!ms.length) return -MATE + ply;
    if (depth <= 0) return evalFor(st, st.turn);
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

// Scores every root move at `depth`. Returns null if the time ran out part way through.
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

// Chooses the computer's move. level 0 = Easy (1 ply, some randomness), 1 = Medium (2 ply), 2 = Hard (3 ply).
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
        var r = searchRoot(st, d, ctx, level === 0 ? 300 : 0, rnd);
        if (!r) break;
        if (r.m) best = r.m;
        if (Math.abs(r.v) > MATE / 2) break;
    }
    return best;
}

// Japanese characters, used when the "Kanji" option is on (needs a Japanese font on the tablet).
var KANJI = { K: "玉", R: "飛", B: "角", G: "金", S: "銀", N: "桂", L: "香", P: "歩" };
var KANJI_PROMOTED = { R: "龍", B: "馬", S: "成銀", N: "成桂", L: "成香", P: "と" };

// Short Latin label: the letter, with + in front of a promoted piece (+R is the dragon, +P is the promoted pawn).
function label(p) { return (p.p ? "+" : "") + p.t; }
function kanji(p) { return p.p ? KANJI_PROMOTED[p.t] : KANJI[p.t]; }

if (typeof module !== "undefined") module.exports = {
    MATE: MATE, HAND_ORDER: HAND_ORDER, other: other, empty: empty, start: start, legalMoves: legalMoves,
    apply: apply, inCheck: inCheck, status: status, key: key, choose: choose, evalFor: evalFor,
    label: label, kanji: kanji, rowOf: rowOf, colOf: colOf, idx: idx, zeroHand: zeroHand, attacked: attacked,
    findKing: findKing, mustPromote: mustPromote, pseudoMoves: pseudoMoves, dropMoves: dropMoves
};
