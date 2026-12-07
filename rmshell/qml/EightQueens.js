.pragma library
// N-Queens helpers. Cells are indices r * n + c.
var TOTAL = { 4: 2, 5: 10, 6: 4, 7: 40, 8: 92, 9: 352, 10: 724 }

// Cells that are attacked by another queen (same row, column or diagonal).
function badCells(n, qs) {
    var bad = {}
    for (var i = 0; i < qs.length; i++) {
        var r1 = Math.floor(qs[i] / n), c1 = qs[i] % n
        for (var j = i + 1; j < qs.length; j++) {
            var r2 = Math.floor(qs[j] / n), c2 = qs[j] % n
            if (r1 === r2 || c1 === c2 || Math.abs(r1 - r2) === Math.abs(c1 - c2)) {
                bad[qs[i]] = true
                bad[qs[j]] = true
            }
        }
    }
    return Object.keys(bad).map(function (k) { return Number(k) })
}

// Backtracking solver that respects queens already placed. Returns the column of the
// queen in each row (a full solution), or null if the placed queens cannot be completed.
function solveWith(n, qs) {
    var fixed = [], r, k
    for (r = 0; r < n; r++) fixed.push(-1)
    for (k = 0; k < qs.length; k++) {
        var row = Math.floor(qs[k] / n), col = qs[k] % n
        if (fixed[row] >= 0 && fixed[row] !== col) return null
        fixed[row] = col
    }
    var cols = [], colUsed = [], d1 = [], d2 = []
    for (k = 0; k < n; k++) { colUsed.push(false); cols.push(-1) }
    for (k = 0; k < 2 * n; k++) { d1.push(false); d2.push(false) }
    function place(row) {
        if (row === n) return true
        for (var c = 0; c < n; c++) {
            if (fixed[row] >= 0 && fixed[row] !== c) continue
            if (colUsed[c] || d1[row + c] || d2[row - c + n]) continue
            colUsed[c] = true; d1[row + c] = true; d2[row - c + n] = true; cols[row] = c
            if (place(row + 1)) return true
            colUsed[c] = false; d1[row + c] = false; d2[row - c + n] = false; cols[row] = -1
        }
        return false
    }
    return place(0) ? cols : null
}

// Canonical key of a complete solution: column for each row.
function signature(n, qs) {
    var cols = []
    for (var r = 0; r < n; r++) cols.push(-1)
    for (var k = 0; k < qs.length; k++) cols[Math.floor(qs[k] / n)] = qs[k] % n
    return cols.join(",")
}

// Safe squares in a row: those not attacked by any placed queen.
function safeCells(n, qs, row) {
    var out = []
    for (var c = 0; c < n; c++) {
        var ok = true
        for (var k = 0; k < qs.length; k++) {
            var r2 = Math.floor(qs[k] / n), c2 = qs[k] % n
            if (r2 === row || c2 === c || Math.abs(r2 - row) === Math.abs(c2 - c)) { ok = false; break }
        }
        if (ok) out.push(row * n + c)
    }
    return out
}

// A queen to place next: { cell, row, forced, count } or null (queens clash, cannot be completed, or board full).
// Takes the empty row with the fewest safe squares: when only one is left (forced) that is the move; otherwise
// the square comes from a full solution that keeps every placed queen, so the board can still be finished.
function hint(n, qs) {
    if (qs.length >= n || badCells(n, qs).length > 0) return null
    var sol = solveWith(n, qs)
    if (!sol) return null
    var used = {}, best = -1, bestSafe = null, k
    for (k = 0; k < qs.length; k++) used[Math.floor(qs[k] / n)] = true
    for (var r = 0; r < n; r++) {
        if (used[r]) continue
        var safe = safeCells(n, qs, r)
        if (bestSafe === null || safe.length < bestSafe.length) { best = r; bestSafe = safe }
    }
    if (best < 0) return null
    return { cell: best * n + sol[best], row: best, forced: bestSafe.length === 1, count: bestSafe.length }
}
if (typeof module !== "undefined") module.exports = { TOTAL: TOTAL, badCells: badCells, solveWith: solveWith, signature: signature, safeCells: safeCells, hint: hint }
