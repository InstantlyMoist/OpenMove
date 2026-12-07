.pragma library
function press(b, i) {
    var a = b.slice(), r = Math.floor(i / 5), c = i % 5
    a[i] ^= 1
    if (r > 0) a[i - 5] ^= 1
    if (r < 4) a[i + 5] ^= 1
    if (c > 0) a[i - 1] ^= 1
    if (c < 4) a[i + 1] ^= 1
    return a
}
function parFor(level) { return Math.min(2 + level, 15) }
// Start from all-dark and press k distinct random cells: solvable in at most k presses by construction.
function generate(level) {
    var k = parFor(level)
    for (;;) {
        var b = new Array(25).fill(0), cells = []
        for (var i = 0; i < 25; i++) cells.push(i)
        for (i = 0; i < k; i++) { var j = i + Math.floor(Math.random() * (25 - i)); var t = cells[i]; cells[i] = cells[j]; cells[j] = t; b = press(b, cells[i]) }
        if (b.some(function(v) { return v })) return { b: b, par: k }
    }
}
function solved(b) { return b.every(function(v) { return !v }) }

// Fewest-press solution of a 5x5 board by Gaussian elimination over GF(2): returns the cells to press (sorted), or null
// if the board cannot be cleared. The press matrix has a 2-dimensional null space, so four solutions exist; the lightest is kept.
function solution(b) {
    var n = 25, rows = [], i, j
    for (i = 0; i < n; i++) {                     // row i: which presses toggle light i, then the light's state
        var p = press(new Array(25).fill(0), i)   // pressing i toggles j exactly when pressing j toggles i (symmetric)
        var r = p.slice()
        r.push(b[i] ? 1 : 0)
        rows.push(r)
    }
    var pivotCol = [], rank = 0
    for (var c = 0; c < n && rank < n; c++) {
        var pr = -1
        for (i = rank; i < n; i++) if (rows[i][c]) { pr = i; break }
        if (pr < 0) continue
        var t = rows[rank]; rows[rank] = rows[pr]; rows[pr] = t
        for (i = 0; i < n; i++) if (i !== rank && rows[i][c]) for (j = c; j <= n; j++) rows[i][j] ^= rows[rank][j]
        pivotCol.push(c); rank++
    }
    for (i = rank; i < n; i++) if (rows[i][n]) return null
    var free = [], isPivot = {}
    pivotCol.forEach(function(pc) { isPivot[pc] = true })
    for (c = 0; c < n; c++) if (!isPivot[c]) free.push(c)
    var best = null
    for (var mask = 0; mask < (1 << free.length); mask++) {
        var x = new Array(n).fill(0)
        free.forEach(function(f, k) { x[f] = (mask >> k) & 1 })
        for (i = 0; i < rank; i++) {
            var v = rows[i][n]
            for (j = 0; j < free.length; j++) if (rows[i][free[j]] && x[free[j]]) v ^= 1
            x[pivotCol[i]] = v
        }
        var cells = []
        for (j = 0; j < n; j++) if (x[j]) cells.push(j)
        if (best === null || cells.length < best.length) best = cells
    }
    return best
}
// A cell to press next: { cell, left } where left is the number of presses the lightest solution needs, or null.
function hint(b) {
    var s = solution(b)
    return s && s.length ? { cell: s[0], left: s.length } : null
}
if (typeof module !== "undefined") module.exports = { press: press, generate: generate, solved: solved, solution: solution, hint: hint }
