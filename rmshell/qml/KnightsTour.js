.pragma library
// Knight's tour helpers. Cells are indices r * n + c.
var KM = [[1, 2], [2, 1], [2, -1], [1, -2], [-1, -2], [-2, -1], [-2, 1], [-1, 2]]

function neighbours(n, i) {
    var x = i % n, y = Math.floor(i / n), out = []
    for (var k = 0; k < 8; k++) {
        var nx = x + KM[k][0], ny = y + KM[k][1]
        if (nx >= 0 && ny >= 0 && nx < n && ny < n) out.push(ny * n + nx)
    }
    return out
}

// Unvisited knight moves from the last square of the path.
function legal(n, path) {
    if (path.length === 0) return []
    var used = {}
    for (var k = 0; k < path.length; k++) used[path[k]] = true
    return neighbours(n, path[path.length - 1]).filter(function (j) { return !used[j] })
}

// Warnsdorff's rule with a safety net: try the unvisited neighbour with the fewest onward moves first, and check by a
// capped depth-first search that the tour can still be finished from there. Returns { cell, tour } where tour is true when a
// full tour was found through `cell` (false: search cap hit or none exists, `cell` is then just the Warnsdorff choice), or null.
function hintInfo(n, path, limit) {
    var L = legal(n, path)
    if (L.length === 0) return null
    var used = [], k
    for (k = 0; k < n * n; k++) used.push(false)
    for (k = 0; k < path.length; k++) used[path[k]] = true
    function onward(c) { var m = 0, nb = neighbours(n, c); for (var q = 0; q < nb.length; q++) if (!used[nb[q]]) m++; return m }
    function order(c) {
        return neighbours(n, c).filter(function (q) { return !used[q] }).sort(function (a, b) { return onward(a) - onward(b) })
    }
    var nodes = 0, total = n * n, over = false
    function dfs(c, depth) {
        if (depth === total) return true
        if (++nodes > limit) { over = true; return false }
        var o = order(c)
        for (var i = 0; i < o.length; i++) {
            used[o[i]] = true
            if (dfs(o[i], depth + 1)) return true
            used[o[i]] = false
            if (over) return false
        }
        return false
    }
    var first = order(path[path.length - 1])
    for (var a = 0; a < first.length; a++) {
        used[first[a]] = true
        if (dfs(first[a], path.length + 1)) return { cell: first[a], tour: true }
        used[first[a]] = false
        if (over) break
    }
    return { cell: first[0], tour: false }
}
function hint(n, path) {
    var h = hintInfo(n, path, 20000)
    return h ? h.cell : -1
}
if (typeof module !== "undefined") module.exports = { neighbours: neighbours, legal: legal, hint: hint, hintInfo: hintInfo }
