.pragma library
var COLS = 40, ROWS = 60
function empty() { return new Array(COLS * ROWS).fill(0) }
function step(g) {
    var n = empty()
    for (var r = 0; r < ROWS; r++) for (var c = 0; c < COLS; c++) {
        var k = 0
        for (var dr = -1; dr <= 1; dr++) { var rr = r + dr; if (rr < 0 || rr >= ROWS) continue
            for (var dc = -1; dc <= 1; dc++) { if (!dr && !dc) continue
                var cc = c + dc; if (cc < 0 || cc >= COLS) continue
                k += g[rr * COLS + cc] } }
        var a = g[r * COLS + c]
        n[r * COLS + c] = (k === 3 || (a && k === 2)) ? 1 : 0
    }
    return n
}
function stamp(cells, r0, c0) {
    var g = empty()
    for (var i = 0; i < cells.length; i++) g[(r0 + cells[i][0]) * COLS + c0 + cells[i][1]] = 1
    return g
}
function glider() { return stamp([[0,1],[1,2],[2,0],[2,1],[2,2]], 4, 4) }
function pulsar() {
    var cs = [], rowsA = [0, 5, 7, 12], rowsB = [2, 3, 4, 8, 9, 10], ca = [2, 3, 4, 8, 9, 10], cb = [0, 5, 7, 12], i, j
    for (i = 0; i < rowsA.length; i++) for (j = 0; j < ca.length; j++) cs.push([rowsA[i], ca[j]])
    for (i = 0; i < rowsB.length; i++) for (j = 0; j < cb.length; j++) cs.push([rowsB[i], cb[j]])
    return stamp(cs, 24, 13)
}
function gun() {
    var rows = [[24], [22,24], [12,13,20,21,34,35], [11,15,20,21,34,35], [10,16,20,21,0,1], [0,1,10,14,16,17,22,24], [10,16,24], [11,15], [12,13]]
    var cs = []
    for (var r = 0; r < rows.length; r++) for (var j = 0; j < rows[r].length; j++) cs.push([r, rows[r][j]])
    return stamp(cs, 3, 2)
}
function random() { var g = empty(); for (var i = 0; i < g.length; i++) g[i] = Math.random() < 0.25 ? 1 : 0; return g }
function count(g) { var k = 0; for (var i = 0; i < g.length; i++) k += g[i]; return k }
