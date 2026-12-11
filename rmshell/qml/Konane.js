.pragma library
// Konane (Hawaiian checkers) on an 8x8 board. Cells 0..63 (r = floor(i/8), c = i%8). "" empty, "b" black, "w" white.
// Opening: black removes one of the two black centre stones (3,3) or (4,4); white then removes a white stone next to the gap.
// Then, starting with black, each turn is one jump: a stone jumps over an adjacent enemy stone (orthogonally)
// into an empty square directly beyond, and the jumped stone is removed. A player with no jump loses.
var CENTRE_BLACK = [27, 36];   // (3,3) and (4,4)

function other(side) { return side === "b" ? "w" : "b" }

function start() {
    var b = [];
    for (var i = 0; i < 64; i++) b.push((Math.floor(i / 8) + i % 8) % 2 === 0 ? "b" : "w");
    return b;
}

// Opening removal options for black: its centre stones.
function openingBlack(b) { return CENTRE_BLACK.filter(function(i) { return b[i] === "b" }) }

// After black's opening removal at `gap`, white must remove an orthogonal neighbour of the gap.
function openingWhite(b) {
    var out = [];
    for (var i = 0; i < 64; i++) {
        if (b[i] !== "w") continue;
        var r = Math.floor(i / 8), c = i % 8;
        if (b[i - 8] === "" && r > 0 || b[i + 8] === "" && r < 7 || b[i - 1] === "" && c > 0 || b[i + 1] === "" && c < 7) out.push(i);
    }
    return out;
}

var DR = [-1, 1, 0, 0], DC = [0, 0, -1, 1];

// Single-jump moves for side: { from, over, to }
function moves(b, side) {
    var out = [], en = other(side);
    for (var i = 0; i < 64; i++) {
        if (b[i] !== side) continue;
        var r = Math.floor(i / 8), c = i % 8;
        for (var d = 0; d < 4; d++) {
            var r1 = r + DR[d], c1 = c + DC[d], r2 = r + 2 * DR[d], c2 = c + 2 * DC[d];
            if (r2 < 0 || r2 > 7 || c2 < 0 || c2 > 7) continue;
            var o = r1 * 8 + c1, t = r2 * 8 + c2;
            if (b[o] === en && b[t] === "") out.push({ from: i, over: o, to: t });
        }
    }
    return out;
}

function apply(b, m) {
    var nb = b.slice();
    nb[m.to] = nb[m.from];
    nb[m.from] = "";
    nb[m.over] = "";
    return nb;
}

// Mobility difference from side's point of view.
function evalFor(b, side) { return moves(b, side).length - moves(b, other(side)).length }

function negamax(b, side, depth, alpha, beta) {
    var ms = moves(b, side);
    if (!ms.length) return -1000 - depth;
    if (depth <= 0) return evalFor(b, side);
    var best = -Infinity;
    for (var i = 0; i < ms.length; i++) {
        var v = -negamax(apply(b, ms[i]), other(side), depth - 1, -beta, -alpha);
        if (v > best) best = v;
        if (best > alpha) alpha = best;
        if (alpha >= beta) break;
    }
    return best;
}

function choose(b, side, depth, noise, rnd) {
    var ms = moves(b, side), best = null, bv = -Infinity, R = rnd || Math.random;
    for (var i = 0; i < ms.length; i++) {
        var v = -negamax(apply(b, ms[i]), other(side), depth - 1, -Infinity, Infinity);
        if (noise) v += R() * noise;
        if (v > bv) { bv = v; best = ms[i] }
    }
    return best;
}

// ---- Hint: the jump the AI would play for black (you) ----
// { m: jump, why } or null when black has no jump
// t: "Wins: the tablet has no jump left"
// t: "Leaves the tablet only 1 jump"
// t: "Leaves the tablet only %1 jumps"
function hint(b) {
    var m = choose(b, "b", 4, 0); if (!m) return null
    var n = moves(apply(b, m), "w").length
    return { m: m, why: n === 0 ? "Wins: the tablet has no jump left" : "Leaves the tablet only " + n + " jump" + (n === 1 ? "" : "s") }
}
if (typeof module !== "undefined") module.exports = { start: start, moves: moves, apply: apply, hint: hint, openingBlack: openingBlack }
