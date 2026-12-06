.pragma library
// Pipe puzzle helpers. Each tile has a set of open sides as a bitmask:
// N = 1, E = 2, S = 4, W = 8. Rotating a tile 90 degrees clockwise shifts the bits.
var DX = [0, 1, 0, -1]
var DY = [-1, 0, 1, 0]
var BIT = [1, 2, 4, 8]
var OPP = [4, 8, 1, 2]

function rot1(m) { return ((m << 1) | (m >> 3)) & 15 }

function rotated(m, r) {
    for (var k = 0; k < r; k++) m = rot1(m)
    return m
}

// A random spanning tree on an n x n grid (randomised depth-first carving).
// Returns the open sides of every tile in the tree. Every tile has at least one side.
function tree(n) {
    var open = [], seen = [], i
    for (i = 0; i < n * n; i++) { open.push(0); seen.push(false) }
    var stack = [Math.floor(Math.random() * n * n)]
    seen[stack[0]] = true
    while (stack.length > 0) {
        var c = stack[stack.length - 1]
        var x = c % n, y = Math.floor(c / n)
        var opts = []
        for (var d = 0; d < 4; d++) {
            var nx = x + DX[d], ny = y + DY[d]
            if (nx >= 0 && ny >= 0 && nx < n && ny < n && !seen[ny * n + nx]) opts.push(d)
        }
        if (opts.length === 0) { stack.pop(); continue }
        var pick = opts[Math.floor(Math.random() * opts.length)]
        var nn = (y + DY[pick]) * n + (x + DX[pick])
        open[c] = open[c] | BIT[pick]
        open[nn] = open[nn] | OPP[pick]
        seen[nn] = true
        stack.push(nn)
    }
    return open
}

// Cells reached from the source by following open sides through rotated tiles.
// base: open sides per tile (solution orientation), rot: rotation per tile.
function lit(n, base, rot, src) {
    var eff = []
    for (var i = 0; i < n * n; i++) eff.push(rotated(base[i], rot[i]))
    var seen = {}, q = [src], out = []
    seen[src] = true
    while (q.length > 0) {
        var c = q.shift()
        out.push(c)
        var x = c % n, y = Math.floor(c / n)
        for (var d = 0; d < 4; d++) {
            if ((eff[c] & BIT[d]) === 0) continue
            var nx = x + DX[d], ny = y + DY[d]
            if (nx < 0 || ny < 0 || nx >= n || ny >= n) continue
            var nn = ny * n + nx
            if (seen[nn]) continue
            if ((eff[nn] & OPP[d]) === 0) continue
            seen[nn] = true
            q.push(nn)
        }
    }
    return out
}
