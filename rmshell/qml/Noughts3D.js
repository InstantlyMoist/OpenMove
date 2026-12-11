.pragma library
// 4x4x4 noughts and crosses. Cell index = x + 4*y + 16*z, where z is the layer (0..3) and x, y are the column and row in it.
// Marks: "" empty, "O" (you), "X" (tablet). Winning lines are the 76 straight lines of four cells in a row, in any direction.

function genLines() {
    var out = [], dirs = [];
    for (var dx = -1; dx <= 1; dx++) for (var dy = -1; dy <= 1; dy++) for (var dz = -1; dz <= 1; dz++) {
        if (!dx && !dy && !dz) continue;
        // keep one of each opposite pair of directions
        var first = dx || dy || dz;
        if (first < 0) continue;
        dirs.push([dx, dy, dz]);
    }
    for (var d = 0; d < dirs.length; d++) {
        var v = dirs[d];
        for (var z = 0; z < 4; z++) for (var y = 0; y < 4; y++) for (var x = 0; x < 4; x++) {
            var ex = x + 3 * v[0], ey = y + 3 * v[1], ez = z + 3 * v[2];
            if (ex < 0 || ex > 3 || ey < 0 || ey > 3 || ez < 0 || ez > 3) continue;
            var line = [];
            for (var k = 0; k < 4; k++) line.push((x + k * v[0]) + 4 * (y + k * v[1]) + 16 * (z + k * v[2]));
            out.push(line);
        }
    }
    return out;
}
var LINES = genLines();

function linesThrough(i) {
    return LINES.filter(function(l) { return l.indexOf(i) >= 0 });
}
var THROUGH = [];
for (var i = 0; i < 64; i++) THROUGH.push(linesThrough(i));

// The full winning line completed by the board, or null.
function winLine(b) {
    for (var k = 0; k < LINES.length; k++) {
        var l = LINES[k], m = b[l[0]];
        if (m && b[l[1]] === m && b[l[2]] === m && b[l[3]] === m) return l;
    }
    return null;
}

function winLineThrough(b, i) {
    var ls = THROUGH[i], m = b[i];
    for (var k = 0; k < ls.length; k++) {
        var l = ls[k];
        if (b[l[0]] === m && b[l[1]] === m && b[l[2]] === m && b[l[3]] === m) return l;
    }
    return null;
}

function full(b) {
    for (var i = 0; i < 64; i++) if (b[i] === "") return false;
    return true;
}

// Score an empty cell i for mark `me` (the other mark is `op`).
var ATTACK = [0, 1, 6, 60, 1000];
function scoreCell(b, i, me, op) {
    var s = 0, ls = THROUGH[i];
    for (var k = 0; k < ls.length; k++) {
        var mine = 0, theirs = 0;
        for (var j = 0; j < 4; j++) { var c = b[ls[k][j]]; if (c === me) mine++; else if (c === op) theirs++ }
        if (theirs === 0) s += ATTACK[mine];
        if (mine === 0) s += ATTACK[theirs] * 0.9;
    }
    // a small bias towards the centre of the cube
    var x = i % 4, y = Math.floor(i / 4) % 4, z = Math.floor(i / 16);
    s += (1.5 - Math.abs(1.5 - x)) * 0.1 + (1.5 - Math.abs(1.5 - y)) * 0.1 + (1.5 - Math.abs(1.5 - z)) * 0.1;
    return s;
}

// Choose a cell for mark `me`. noise > 0 makes play weaker (random tie breaking / mistakes).
function choose(b, me, op, noise, rnd) {
    var best = -1, bv = -Infinity, R = rnd || Math.random;
    for (var i = 0; i < 64; i++) {
        if (b[i] !== "") continue;
        var v = scoreCell(b, i, me, op) + (noise ? R() * noise : 0);
        if (v > bv) { bv = v; best = i }
    }
    return best;
}

// Cells at the same position across layers are shown as a 2x2 grid of layers; helpers for the UI:
function layerOf(i) { return Math.floor(i / 16) }
function cellInLayer(i) { return i % 16 }

// ---- Hint: the cell the AI would play for O (you). { cell, why } or null on a full board ----
function hint(b) {
    var i = choose(b, "O", "X", 0); if (i < 0) return null;
    var t = b.slice(), why;
    t[i] = "O";
    if (winLineThrough(t, i)) why = "Completes four in a row";   // t: "Completes four in a row"
    else {
        t[i] = "X";
        if (winLineThrough(t, i)) why = "Blocks the tablet's four in a row";   // t: "Blocks the tablet's four in a row"
        else {
            var ls = THROUGH[i], open3 = false;
            for (var k = 0; k < ls.length; k++) {
                var mine = 0, theirs = 0;
                for (var j = 0; j < 4; j++) { var c = b[ls[k][j]]; if (c === "O") mine++; else if (c === "X") theirs++ }
                if (mine === 2 && theirs === 0) open3 = true;
            }
            why = open3 ? "Makes three in a row on an open line" : "The strongest cell on the cube";   // t: "Makes three in a row on an open line"  // t: "The strongest cell on the cube"
        }
    }
    return { cell: i, why: why };
}
if (typeof module !== "undefined") module.exports = { choose: choose, hint: hint, winLineThrough: winLineThrough, full: full };
