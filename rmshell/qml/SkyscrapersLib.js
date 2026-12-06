.pragma library
// Skyscrapers logic. An n x n grid (n = 4..6) of city blocks with heights 1..n.
// Every row and column holds each height once. A clue on the edge of the grid says how many
// skyscrapers are visible looking into that row or column: a building hides every shorter one behind it.
// clues layout: [top 0..n-1, bottom 0..n-1, left 0..n-1, right 0..n-1], 0 means no clue.

function rnd(k) { return Math.floor(Math.random() * k); }
function range(k) { var a = []; for (var i = 0; i < k; i++) a.push(i); return a; }
function zeros(k) { var a = []; for (var i = 0; i < k; i++) a.push(0); return a; }
function shuffle(a) {
    for (var i = a.length - 1; i > 0; i--) { var j = rnd(i + 1), t = a[i]; a[i] = a[j]; a[j] = t; }
    return a;
}

function latin(n) {
    var rp = shuffle(range(n)), cp = shuffle(range(n)), sp = shuffle(range(n)), L = [];
    for (var r = 0; r < n; r++) for (var c = 0; c < n; c++) L.push(sp[(rp[r] + cp[c]) % n] + 1);
    return L;
}

// Visible buildings for a line of heights read in order.
function visible(line) {
    var best = 0, cnt = 0;
    for (var i = 0; i < line.length; i++) if (line[i] > best) { best = line[i]; cnt++; }
    return cnt;
}

// Full clue set for a solved grid.
function cluesOf(n, g) {
    var cl = zeros(4 * n), r, c, col, row;
    for (c = 0; c < n; c++) {
        col = []; for (r = 0; r < n; r++) col.push(g[r * n + c]);
        cl[c] = visible(col);
        cl[n + c] = visible(col.slice().reverse());
    }
    for (r = 0; r < n; r++) {
        row = []; for (c = 0; c < n; c++) row.push(g[r * n + c]);
        cl[2 * n + r] = visible(row);
        cl[3 * n + r] = visible(row.slice().reverse());
    }
    return cl;
}

// Number of grids matching the clues, counted up to limit. Clues prune the search as it fills.
// Gives up after a node budget and returns limit (treated as "not unique").
function countSolutions(n, clues, limit) {
    var vals = zeros(n * n), rowU = zeros(n * (n + 1)), colU = zeros(n * (n + 1)), found = 0, nodes = 0;
    var rowMax = zeros(n), rowCnt = zeros(n), colMax = zeros(n), colCnt = zeros(n);
    function rec(i) {
        if (found >= limit || ++nodes > 2000000) return;
        if (i === n * n) { found++; return; }
        var r = Math.floor(i / n), c = i % n;
        for (var v = 1; v <= n; v++) {
            if (rowU[r * (n + 1) + v] || colU[c * (n + 1) + v]) continue;
            var oRM = rowMax[r], oRC = rowCnt[r], oCM = colMax[c], oCC = colCnt[c];
            var nRC = oRC + (v > oRM ? 1 : 0), nCC = oCC + (v > oCM ? 1 : 0);
            if (clues[c] && nCC > clues[c]) continue;               // seen from the top
            if (clues[2 * n + r] && nRC > clues[2 * n + r]) continue; // seen from the left
            vals[i] = v; rowU[r * (n + 1) + v] = 1; colU[c * (n + 1) + v] = 1;
            rowMax[r] = Math.max(oRM, v); rowCnt[r] = nRC; colMax[c] = Math.max(oCM, v); colCnt[c] = nCC;
            var ok = true;
            if (c === n - 1 && clues[3 * n + r]) {
                var row = []; for (var q = 0; q < n; q++) row.push(vals[r * n + q]);
                if (visible(row.reverse()) !== clues[3 * n + r]) ok = false; // seen from the right
            }
            if (r === n - 1 && ok) {
                if (clues[c] && nCC !== clues[c]) ok = false;
                if (ok && clues[n + c]) {
                    var col = []; for (var k = 0; k < n; k++) col.push(vals[k * n + c]);
                    if (visible(col.reverse()) !== clues[n + c]) ok = false; // seen from the bottom
                }
            }
            if (ok && c === n - 1 && clues[2 * n + r] && nRC !== clues[2 * n + r]) ok = false;
            if (ok) rec(i + 1);
            vals[i] = 0; rowU[r * (n + 1) + v] = 0; colU[c * (n + 1) + v] = 0;
            rowMax[r] = oRM; rowCnt[r] = oRC; colMax[c] = oCM; colCnt[c] = oCC;
            if (found >= limit) return;
        }
    }
    rec(0);
    return nodes > 2000000 ? limit : found;
}

// Returns { n, clues, sol } with a unique solution. Clues are removed at random while the answer stays unique.
function generate(n) {
    var sol = null, clues = null;
    // Some Latin squares have ambiguous full clue sets; redraw until the full set is unique.
    for (var attempt = 0; attempt < 40; attempt++) {
        sol = latin(n);
        clues = cluesOf(n, sol);
        if (countSolutions(n, clues, 2) === 1) break;
    }
    var order = shuffle(range(4 * n));
    for (var k = 0; k < order.length; k++) {
        var idx = order[k], save = clues[idx];
        clues[idx] = 0;
        if (countSolutions(n, clues, 2) !== 1) clues[idx] = save;
    }
    return { n: n, clues: clues, sol: sol };
}

// vals: player's heights (0 = empty). Returns flags (1 = mistake), ok (solved) and a message.
function check(n, clues, vals) {
    var bad = zeros(n * n), dup = false, clueWrong = false, full = true, i, j, r, c;
    for (i = 0; i < n * n; i++) if (!vals[i]) full = false;
    for (i = 0; i < n; i++) {
        for (j = 0; j < n; j++) for (var m = j + 1; m < n; m++) {
            var a = i * n + j, b = i * n + m, x = j * n + i, y = m * n + i;
            if (vals[a] && vals[b] && vals[a] === vals[b]) { bad[a] = 1; bad[b] = 1; dup = true; }
            if (vals[x] && vals[y] && vals[x] === vals[y]) { bad[x] = 1; bad[y] = 1; dup = true; }
        }
    }
    // a clue is checked only once its whole line is filled
    function lineCells(kind, k) {
        var cells = [];
        for (var t = 0; t < n; t++) cells.push(kind === "col" ? t * n + k : k * n + t);
        return cells;
    }
    function lineOk(cells) { for (var q = 0; q < cells.length; q++) if (!vals[cells[q]]) return false; return true; }
    for (c = 0; c < n; c++) {
        var colCells = lineCells("col", c);
        if (!lineOk(colCells)) continue;
        var seq = colCells.map(function (p) { return vals[p]; });
        var topWrong = clues[c] && visible(seq) !== clues[c];
        var botWrong = clues[n + c] && visible(seq.slice().reverse()) !== clues[n + c];
        if (topWrong || botWrong) { clueWrong = true; colCells.forEach(function (p) { bad[p] = 1; }); }
    }
    for (r = 0; r < n; r++) {
        var rowCells = lineCells("row", r);
        if (!lineOk(rowCells)) continue;
        var seqR = rowCells.map(function (p) { return vals[p]; });
        var leftWrong = clues[2 * n + r] && visible(seqR) !== clues[2 * n + r];
        var rightWrong = clues[3 * n + r] && visible(seqR.slice().reverse()) !== clues[3 * n + r];
        if (leftWrong || rightWrong) { clueWrong = true; rowCells.forEach(function (p) { bad[p] = 1; }); }
    }
    var ok = full && !dup && !clueWrong;
    var msg = "";
    if (dup) msg = "A height repeats in a row or column";
    else if (clueWrong) msg = "A full row or column breaks its clue";
    else if (!full) msg = "Fill every block";
    return { bad: bad, ok: ok, msg: msg };
}
