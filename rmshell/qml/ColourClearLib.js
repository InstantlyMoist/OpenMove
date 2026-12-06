.pragma library
// Colour Clear: grid helpers. Cells are a flat array, row-major, row 0 at the top. 0 = empty, 1..n = colour.

function newBoard(cols, rows, rng, ncol) {
    var g = [];
    for (var i = 0; i < cols * rows; i++) g.push(1 + Math.floor(rng() * ncol));
    return g;
}

// Connected group of same-coloured cells containing index i (empty array for an empty cell).
function group(g, cols, rows, i) {
    var col = g[i];
    if (!col) return [];
    var seen = {}, out = [], stack = [i];
    seen[i] = true;
    while (stack.length) {
        var k = stack.pop();
        out.push(k);
        var r = Math.floor(k / cols), c = k % cols, nb = [];
        if (r > 0) nb.push(k - cols);
        if (r < rows - 1) nb.push(k + cols);
        if (c > 0) nb.push(k - 1);
        if (c < cols - 1) nb.push(k + 1);
        for (var j = 0; j < nb.length; j++) {
            var n = nb[j];
            if (!seen[n] && g[n] === col) { seen[n] = true; stack.push(n); }
        }
    }
    return out;
}

// Remove the given cells, let blocks fall down their column, then slide non-empty columns to the left.
function removeGroup(g, cols, rows, cells) {
    var h = g.slice(), i, c, r, k;
    for (i = 0; i < cells.length; i++) h[cells[i]] = 0;
    var columns = [];
    for (c = 0; c < cols; c++) {
        var stack = [];
        for (r = rows - 1; r >= 0; r--) if (h[r * cols + c]) stack.push(h[r * cols + c]);
        if (stack.length) columns.push(stack);
    }
    var out = [];
    for (i = 0; i < cols * rows; i++) out.push(0);
    for (c = 0; c < columns.length; c++)
        for (k = 0; k < columns[c].length; k++)
            out[(rows - 1 - k) * cols + c] = columns[c][k];
    return out;
}

function count(g) {
    var n = 0;
    for (var i = 0; i < g.length; i++) if (g[i]) n++;
    return n;
}

// True if at least one group of two or more same-coloured neighbours exists.
function hasMoves(g, cols, rows) {
    for (var i = 0; i < g.length; i++) {
        if (!g[i]) continue;
        var r = Math.floor(i / cols), c = i % cols;
        if (c < cols - 1 && g[i + 1] === g[i]) return true;
        if (r < rows - 1 && g[i + cols] === g[i]) return true;
    }
    return false;
}

// Points for removing n blocks at once.
function scoreFor(n) { return n * (n - 1); }
