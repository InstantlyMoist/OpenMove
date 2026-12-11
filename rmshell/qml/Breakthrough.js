.pragma library
// Breakthrough on an 8x8 board. Cells 0..63 (r = floor(i/8), c = i%8). "" empty, "w" white pawn (moves up), "b" black pawn (moves down).
// A pawn moves one square straight forward onto an empty square, or one square diagonally forward onto an empty or enemy square (capture).
var WIN = 100000;

function other(side) { return side === "w" ? "b" : "w" }
function fwd(side) { return side === "w" ? -1 : 1 }
function goalRow(side) { return side === "w" ? 0 : 7 }

function start() {
    var b = [];
    for (var i = 0; i < 64; i++) {
        var r = Math.floor(i / 8);
        b.push(r <= 1 ? "b" : r >= 6 ? "w" : "");
    }
    return b;
}

// Legal moves for side: { from, to, cap }
function legal(b, side) {
    var out = [], f = fwd(side), en = other(side);
    for (var i = 0; i < 64; i++) {
        if (b[i] !== side) continue;
        var r = Math.floor(i / 8), c = i % 8, nr = r + f;
        if (nr < 0 || nr > 7) continue;
        var s = nr * 8 + c;
        if (b[s] === "") out.push({ from: i, to: s, cap: false });
        for (var dc = -1; dc <= 1; dc += 2) {
            if (c + dc < 0 || c + dc > 7) continue;
            var d = nr * 8 + c + dc;
            if (b[d] === en) out.push({ from: i, to: d, cap: true });
            else if (b[d] === "") out.push({ from: i, to: d, cap: false });
        }
    }
    return out;
}

function apply(b, m) {
    var nb = b.slice();
    nb[m.to] = nb[m.from];
    nb[m.from] = "";
    return nb;
}

// True if the move m made by side reaches the goal row.
function reachesGoal(m, side) { return Math.floor(m.to / 8) === goalRow(side) }

// Heuristic from side's point of view: pawns are worth more the closer they are to the goal.
function evalFor(b, side) {
    var s = 0;
    for (var i = 0; i < 64; i++) {
        var p = b[i];
        if (!p) continue;
        var r = Math.floor(i / 8), adv = p === "w" ? 7 - r : r;   // rows this pawn has advanced
        var v = 100 + 3 * adv * adv;
        s += p === side ? v : -v;
    }
    return s;
}

function negamax(b, side, depth, alpha, beta) {
    var ms = legal(b, side);
    if (!ms.length) return -WIN - depth;
    if (depth <= 0) return evalFor(b, side);
    var best = -Infinity;
    for (var i = 0; i < ms.length; i++) {
        var m = ms[i];
        if (reachesGoal(m, side)) return WIN + depth;
        var v = -negamax(apply(b, m), other(side), depth - 1, -beta, -alpha);
        if (v > best) best = v;
        if (best > alpha) alpha = best;
        if (alpha >= beta) break;
    }
    return best;
}

// Best move for side with search `depth`. noise > 0 adds random noise to scores (easier play).
function choose(b, side, depth, noise, rnd) {
    var ms = legal(b, side), best = null, bv = -Infinity;
    if (!ms.length) return null;
    for (var i = 0; i < ms.length; i++) {
        var m = ms[i], v;
        if (reachesGoal(m, side)) return m;
        v = -negamax(apply(b, m), other(side), depth - 1, -Infinity, Infinity);
        if (noise) v += (rnd ? rnd() : Math.random()) * noise;
        if (v > bv) { bv = v; best = m }
    }
    return best;
}

function count(b, side) {
    var n = 0;
    for (var i = 0; i < 64; i++) if (b[i] === side) n++;
    return n;
}

// ---- Hint: the move the AI would play for white ----
// { m: move, why } for the human (white), or null when white has no move
function hint(b) {
    var m = choose(b, "w", 4, 0); if (!m) return null
    // t: "Reaches the far row and wins"
    // t: "Captures a pawn"
    // t: "The best move after looking ahead"
    var why = reachesGoal(m, "w") ? "Reaches the far row and wins" : m.cap ? "Captures a pawn" : "The best move after looking ahead"
    return { m: m, why: why }
}
if (typeof module !== "undefined") module.exports = { start: start, legal: legal, apply: apply, hint: hint, reachesGoal: reachesGoal }
