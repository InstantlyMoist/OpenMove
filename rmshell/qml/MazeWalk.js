.pragma library
// Maze helpers: walls are bitmasks per cell (N=1, E=2, S=4, W=8).
var DX = [0, 1, 0, -1]
var DY = [-1, 0, 1, 0]
var BIT = [1, 2, 4, 8]
var OPP = [4, 8, 1, 2]

// Perfect maze (every cell reachable, no loops) by randomised depth-first carving.
function generate(w, h) {
    var walls = [], seen = [], i
    for (i = 0; i < w * h; i++) { walls.push(15); seen.push(false) }
    var stack = [0]
    seen[0] = true
    while (stack.length > 0) {
        var c = stack[stack.length - 1]
        var x = c % w, y = Math.floor(c / w)
        var opts = []
        for (var d = 0; d < 4; d++) {
            var nx = x + DX[d], ny = y + DY[d]
            if (nx >= 0 && ny >= 0 && nx < w && ny < h && !seen[ny * w + nx]) opts.push(d)
        }
        if (opts.length === 0) { stack.pop(); continue }
        var pick = opts[Math.floor(Math.random() * opts.length)]
        var n2 = (y + DY[pick]) * w + (x + DX[pick])
        walls[c] = walls[c] & ~BIT[pick]
        walls[n2] = walls[n2] & ~OPP[pick]
        seen[n2] = true
        stack.push(n2)
    }
    return walls
}

// True when a step from cell i in direction d stays on the grid and crosses no wall.
function open(walls, w, h, i, d) {
    var x = i % w, y = Math.floor(i / w)
    var nx = x + DX[d], ny = y + DY[d]
    if (nx < 0 || ny < 0 || nx >= w || ny >= h) return false
    return (walls[i] & BIT[d]) === 0
}

// Shortest path (list of cell indices, start to goal inclusive) by breadth-first search.
function solve(walls, w, h, s, g) {
    var prev = [], i
    for (i = 0; i < w * h; i++) prev.push(-1)
    prev[s] = s
    var q = [s], head = 0
    while (head < q.length) {
        var c = q[head]; head++
        if (c === g) break
        for (var d = 0; d < 4; d++) {
            if (!open(walls, w, h, c, d)) continue
            var n = (Math.floor(c / w) + DY[d]) * w + (c % w + DX[d])
            if (prev[n] < 0) { prev[n] = c; q.push(n) }
        }
    }
    if (prev[g] < 0) return []
    var path = [], k = g
    while (k !== s) { path.unshift(k); k = prev[k] }
    path.unshift(s)
    return path
}
