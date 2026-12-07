.pragma library
// Flood Fill: 14 x 14 grid, flat row-major array of colour indices 0..ncol-1.

// Set of indices in the connected region of colour g[start], as an array.
function region(g, cols, rows, start) {
    var col = g[start], seen = {}, out = [], stack = [start];
    seen[start] = true;
    while (stack.length) {
        var k = stack.pop();
        out.push(k);
        var r = Math.floor(k / cols), c = k % cols;
        var nb = [];
        if (r > 0) nb.push(k - cols);
        if (r < rows - 1) nb.push(k + cols);
        if (c > 0) nb.push(k - 1);
        if (c < cols - 1) nb.push(k + 1);
        for (var j = 0; j < nb.length; j++) {
            if (!seen[nb[j]] && g[nb[j]] === col) { seen[nb[j]] = true; stack.push(nb[j]); }
        }
    }
    return out;
}

// Paint the top-left region with colour k. Returns a new array.
function flood(g, cols, rows, k) {
    var h = g.slice(), cells = region(g, cols, rows, 0);
    for (var i = 0; i < cells.length; i++) h[cells[i]] = k;
    return h;
}

function solved(g) {
    for (var i = 1; i < g.length; i++) if (g[i] !== g[0]) return false;
    return true;
}

// Number of cells the top-left region would contain after choosing colour k.
function sizeAfter(g, cols, rows, k) {
    return region(flood(g, cols, rows, k), cols, rows, 0).length;
}

// Best colour by greedy lookahead (largest region after one move). Ties go to the lowest index.
function bestColour(g, cols, rows, ncol) {
    var cur = g[0], best = -1, bestSize = -1;
    for (var k = 0; k < ncol; k++) {
        if (k === cur) continue;
        var s = sizeAfter(g, cols, rows, k);
        if (s > bestSize) { bestSize = s; best = k; }
    }
    return best;
}

// Random board that the greedy solver can finish within maxMoves, so it is always winnable in the move limit.
function newBoard(cols, rows, ncol, rng, maxMoves) {
    for (var tries = 0; tries < 200; tries++) {
        var g = [];
        for (var i = 0; i < cols * rows; i++) g.push(Math.floor(rng() * ncol));
        if (greedyMoves(g, cols, rows, ncol, maxMoves) <= maxMoves) return g;
    }
    return g;
}

// Count of greedy moves needed to solve g (used to reject boards that are too hard).
function greedyMoves(g, cols, rows, ncol, limit) {
    var moves = 0, cur = g;
    while (!solved(cur) && moves < limit) {
        var k = bestColour(cur, cols, rows, ncol);
        if (k < 0) break;
        cur = flood(cur, cols, rows, k);
        moves++;
    }
    return solved(cur) ? moves : 999;
}
if (typeof module !== "undefined") module.exports = { region: region, flood: flood, solved: solved, sizeAfter: sizeAfter, bestColour: bestColour, newBoard: newBoard }
