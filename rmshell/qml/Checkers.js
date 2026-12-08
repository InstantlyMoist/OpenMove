.pragma library
// English draughts (checkers) on an 8x8 board. Squares are indexed 0..63, r = floor(i / 8), c = i % 8.
// Cell values: "" empty, "w"/"b" man, "W"/"B" king. White (the player) starts at the bottom and moves up.
// Rules: men move one step diagonally forward; men capture by jumping forward only, kings in any diagonal direction;
// capture is mandatory and a jump sequence must be completed; kings fly any distance along a diagonal.

function at(r, c) { return r < 0 || r > 7 || c < 0 || c > 7 ? -1 : r * 8 + c }
function rowOf(i) { return Math.floor(i / 8) }
function colOf(i) { return i % 8 }
function owner(p) { return p ? p.toLowerCase() : "" }
function isKing(p) { return p === "W" || p === "B" }
function other(side) { return side === "w" ? "b" : "w" }

function start() {
    var b = [];
    for (var i = 0; i < 64; i++) {
        var r = rowOf(i), c = colOf(i);
        var dark = (r + c) % 2 === 1;
        b.push(!dark ? "" : r < 3 ? "b" : r > 4 ? "w" : "");
    }
    return b;
}

// Jump options from square sq for a piece whose origin square is `origin` (treated as empty during the search).
// `taken` lists captured squares of this move: they still block and cannot be jumped twice.
function jumpOptions(b, origin, sq, king, taken, side) {
    var out = [], r = rowOf(sq), c = colOf(sq), dirs = [[-1, -1], [-1, 1], [1, -1], [1, 1]];
    function empty(i) { return i === origin || b[i] === "" }
    for (var d = 0; d < 4; d++) {
        var dr = dirs[d][0], dc = dirs[d][1];
        if (!king) {
            if (dr !== (side === "w" ? -1 : 1)) continue;
            var o = at(r + dr, c + dc), l = at(r + 2 * dr, c + 2 * dc);
            if (o < 0 || l < 0) continue;
            if (owner(b[o]) === other(side) && taken.indexOf(o) < 0 && empty(l)) out.push({ over: o, land: l });
        } else {
            var k = 1, s = at(r + dr, c + dc);
            while (s >= 0 && empty(s)) { k++; s = at(r + k * dr, c + k * dc) }
            if (s < 0 || owner(b[s]) !== other(side) || taken.indexOf(s) >= 0) continue;
            var land = at(r + (k + 1) * dr, c + (k + 1) * dc);
            while (land >= 0 && empty(land)) { out.push({ over: s, land: land }); k++; land = at(r + (k + 1) * dr, c + (k + 1) * dc) }
        }
    }
    return out;
}

function captureSeqs(b, origin, sq, king, taken, path, side, out) {
    var js = jumpOptions(b, origin, sq, king, taken, side);
    if (!js.length) {
        if (taken.length) out.push({ from: origin, path: path, caps: taken });
        return out;
    }
    for (var j = 0; j < js.length; j++) {
        captureSeqs(b, origin, js[j].land, king, taken.concat([js[j].over]), path.concat([js[j].land]), side, out);
    }
    return out;
}

// All legal moves for `side`. Captures are mandatory: if any exist, only (complete) capture sequences are returned.
// Move: { from, path: [from, ..., to], caps: [captured squares] }
function legal(b, side) {
    var caps = [], simple = [];
    for (var i = 0; i < 64; i++) {
        var p = b[i];
        if (!p || owner(p) !== side) continue;
        var king = isKing(p);
        captureSeqs(b, i, i, king, [], [i], side, caps);
        if (caps.length) continue;
        var r = rowOf(i), c = colOf(i);
        var dirs = king ? [[-1, -1], [-1, 1], [1, -1], [1, 1]] : side === "w" ? [[-1, -1], [-1, 1]] : [[1, -1], [1, 1]];
        for (var d = 0; d < dirs.length; d++) {
            var k = 1, t = at(r + dirs[d][0], c + dirs[d][1]);
            while (t >= 0 && b[t] === "") { simple.push({ from: i, path: [i, t], caps: [] }); if (!king) break; k++; t = at(r + k * dirs[d][0], c + k * dirs[d][1]) }
        }
    }
    // a capture may have been found for a later piece after simple moves were pushed: filter again
    if (caps.length) return caps;
    return simple;
}

// Apply a move (not mutating b). Promotion happens only when a piece ends its move on the far row.
function apply(b, m) {
    var nb = b.slice(), p = nb[m.from];
    nb[m.from] = "";
    for (var i = 0; i < m.caps.length; i++) nb[m.caps[i]] = "";
    var end = m.path[m.path.length - 1];
    if (!isKing(p)) {
        if (p === "w" && rowOf(end) === 0) p = "W";
        if (p === "b" && rowOf(end) === 7) p = "B";
    }
    nb[end] = p;
    return nb;
}

// Material plus advancement and centre, from the point of view of `side`.
function evalFor(b, side) {
    var s = 0;
    for (var i = 0; i < 64; i++) {
        var p = b[i];
        if (!p) continue;
        var r = rowOf(i), c = colOf(i), v;
        if (isKing(p)) v = 160;
        else v = 100 + 3 * (owner(p) === "w" ? 7 - r : r);
        if (c >= 2 && c <= 5 && r >= 2 && r <= 5) v += 4;
        s += owner(p) === side ? v : -v;
    }
    return s;
}

// Negamax with alpha-beta. A side with no legal move has lost.
function negamax(b, side, depth, alpha, beta) {
    var ms = legal(b, side);
    if (!ms.length) return -100000 - depth;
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

// Choose a move for `side` searching `depth` plies. `rnd` in [0,1): random tie-breaking.
// For the easiest level pass `noise` > 0 to add random evaluation noise.
function choose(b, side, depth, noise, rnd) {
    var ms = legal(b, side);
    if (!ms.length) return null;
    var best = null, bv = -Infinity;
    for (var i = 0; i < ms.length; i++) {
        var v = -negamax(apply(b, ms[i]), other(side), depth - 1, -Infinity, Infinity);
        if (noise) v += (rnd ? rnd() : Math.random()) * noise;
        if (v > bv) { bv = v; best = ms[i] }
    }
    return best;
}

// ---- Hint: the move the AI would play for white (same search, sides swapped) ----
function numWord(n) { return ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"][n] || String(n) }
// { m: move, why } for the human (white), or null when white has no move
function hint(b) {
    var m = choose(b, "w", 5, 0); if (!m) return null
    var end = m.path[m.path.length - 1], why
    if (m.caps.length) why = "Takes " + numWord(m.caps.length) + (m.caps.length === 1 ? " piece" : " pieces")
    else if (!isKing(b[m.from]) && rowOf(end) === 0) why = "Becomes a king"
    else why = "The best move after looking ahead"
    return { m: m, why: why }
}
if (typeof module !== "undefined") module.exports = { start: start, legal: legal, apply: apply, hint: hint }
