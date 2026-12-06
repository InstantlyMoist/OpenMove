.pragma library
// Kakuro generator: N×N grid, row 0 / col 0 are clue cells. cell: {w: true, v} white or {w: false, a, d} clue.
function runs(white, N) {
    var out = []
    for (var r = 0; r < N; r++) for (var c = 0; c < N; c++) {
        if (white[r * N + c]) continue
        var a = [], d = []
        for (var k = c + 1; k < N && white[r * N + k]; k++) a.push(r * N + k)
        for (k = r + 1; k < N && white[k * N + c]; k++) d.push(k * N + c)
        if (a.length) out.push({ clue: r * N + c, dir: "a", cells: a })
        if (d.length) out.push({ clue: r * N + c, dir: "d", cells: d })
    }
    return out
}
function pattern(N) {
    for (var tries = 0; tries < 200; tries++) {
        var w = []; for (var i = 0; i < N * N; i++) { var r = Math.floor(i / N), c = i % N; w.push(r > 0 && c > 0 && Math.random() > 0.22) }
        var changed = true
        while (changed) { changed = false
            for (i = 0; i < N * N; i++) { if (!w[i]) continue; var r2 = Math.floor(i / N), c2 = i % N
                var h = (c2 > 0 && w[i - 1] ? 1 : 0) + (c2 < N - 1 && w[i + 1] ? 1 : 0), v = (r2 > 0 && w[i - N] ? 1 : 0) + (r2 < N - 1 && w[i + N] ? 1 : 0)
                if (!h || !v) { w[i] = false; changed = true } } }
        var rs = runs(w, N), ok = rs.every(function(x) { return x.cells.length <= 9 && x.cells.length >= 2 })
        var count = w.filter(function(x) { return x }).length
        if (ok && count >= N * N * 0.45) return w
    }
    return null
}
function fill(white, N) {
    var rs = runs(white, N), cellRuns = {}
    rs.forEach(function(rn, k) { rn.cells.forEach(function(ci) { (cellRuns[ci] = cellRuns[ci] || []).push(k) }) })
    var order = [], v = {}
    for (var i = 0; i < N * N; i++) if (white[i]) order.push(i)
    var steps = 0
    function rec(p) {
        if (++steps > 200000) return false
        if (p === order.length) return true
        var ci = order[p], used = {}
        cellRuns[ci].forEach(function(k) { rs[k].cells.forEach(function(o) { if (v[o]) used[v[o]] = true }) })
        var digits = [1, 2, 3, 4, 5, 6, 7, 8, 9].filter(function(d) { return !used[d] })
        for (var j = digits.length - 1; j > 0; j--) { var x = Math.floor(Math.random() * (j + 1)); var t = digits[j]; digits[j] = digits[x]; digits[x] = t }
        for (j = 0; j < digits.length; j++) { v[ci] = digits[j]; if (rec(p + 1)) return true }
        delete v[ci]; return false
    }
    return rec(0) ? { values: v, runs: rs } : null
}
function generate(N) {
    for (var t = 0; t < 30; t++) {
        var w = pattern(N); if (!w) continue
        var f = fill(w, N); if (!f) continue
        var cells = []
        for (var i = 0; i < N * N; i++) cells.push(w[i] ? { w: true, v: f.values[i] } : { w: false, a: 0, d: 0 })
        f.runs.forEach(function(rn) { var s = 0; rn.cells.forEach(function(ci) { s += f.values[ci] }); cells[rn.clue][rn.dir] = s })
        return { cells: cells, runs: f.runs }
    }
    return null
}
