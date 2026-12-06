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

// Warnsdorff's rule: move to the unvisited neighbour with the fewest onward moves.
function hint(n, path) {
    var L = legal(n, path)
    if (L.length === 0) return -1
    var used = {}
    for (var k = 0; k < path.length; k++) used[path[k]] = true
    var best = -1, bestCount = 99
    for (var a = 0; a < L.length; a++) {
        var c = neighbours(n, L[a]).filter(function (q) { return !used[q] }).length
        if (c < bestCount) { bestCount = c; best = L[a] }
    }
    return best
}
