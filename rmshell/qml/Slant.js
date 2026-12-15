.pragma library
// Slant (Gokigen Naname): fill every cell with \ or / so that each number on a grid point equals the number
// of diagonals touching that point, and the diagonals never close a loop.
// Cells: row * n + col, value 0 empty, 1 "\" (top-left to bottom-right), 2 "/" (top-right to bottom-left).
// Points: (n + 1) x (n + 1) grid corners, index row * (n + 1) + col; a clue is 0-4, or -1 for none.

var SIZES = [5, 8, 10]
var LEVELS = ["easy", "medium", "hard"]
var SEARCH_NODES = 4000          // a uniqueness check that needs more nodes than this counts as "not unique"

var geoCache = {}
// Per size: adj[p] = [[cell, value that touches p], ...], ends[cell] = [[p, q] for "\", [p, q] for "/"].
function geo(n) {
    if (geoCache[n]) return geoCache[n]
    var P = n + 1, adj = [], ends = [], p, r, c
    for (p = 0; p < P * P; p++) adj.push([])
    for (r = 0; r < n; r++) for (c = 0; c < n; c++) {
        var tl = r * P + c, tr = tl + 1, bl = tl + P, br = bl + 1, i = r * n + c
        ends.push([[tl, br], [tr, bl]])
        adj[tl].push([i, 1]); adj[br].push([i, 1]); adj[tr].push([i, 2]); adj[bl].push([i, 2])
    }
    geoCache[n] = { P: P, adj: adj, ends: ends }
    return geoCache[n]
}

function find(d, x) { while (d[x] !== x) { d[x] = d[d[x]]; x = d[x] } return x }
function newDsu(len) { var d = []; for (var i = 0; i < len; i++) d.push(i); return d }

// Union-find of the placed diagonals, skipping cell `skip`; null when they already close a loop.
function dsuOf(g, cells, skip) {
    var d = newDsu(g.P * g.P)
    for (var i = 0; i < cells.length; i++) {
        if (!cells[i] || i === skip) continue
        var e = g.ends[i][cells[i] - 1], a = find(d, e[0]), b = find(d, e[1])
        if (a === b) return null
        d[a] = b
    }
    return d
}

// Fills the cells the clues force (by counting; with useLoop also "this diagonal would close a loop") until
// nothing more follows. Returns false when the cells contradict the clues. Changes `cells` in place.
function propagate(g, clues, cells, useLoop) {
    var changed = true, p, k, a
    while (changed) {
        changed = false
        for (p = 0; p < clues.length; p++) {
            var cl = clues[p]
            if (cl < 0) continue
            a = g.adj[p]
            var cnt = 0, unk = 0
            for (k = 0; k < a.length; k++) { var x = cells[a[k][0]]; if (x === 0) unk++; else if (x === a[k][1]) cnt++ }
            if (cnt > cl || cnt + unk < cl) return false
            if (unk && (cnt === cl || cnt + unk === cl)) {
                var touch = cnt !== cl
                for (k = 0; k < a.length; k++) if (cells[a[k][0]] === 0) cells[a[k][0]] = touch ? a[k][1] : 3 - a[k][1]
                changed = true
            }
        }
        if (!useLoop) continue
        var d = dsuOf(g, cells, -1)
        if (!d) return false
        for (var i = 0; i < cells.length; i++) {
            if (cells[i]) continue
            var e1 = g.ends[i][0], e2 = g.ends[i][1]
            var c1 = find(d, e1[0]) === find(d, e1[1]), c2 = find(d, e2[0]) === find(d, e2[1])
            if (c1 && c2) return false
            if (c1 || c2) {
                var v = c1 ? 2 : 1, e = g.ends[i][v - 1]
                cells[i] = v; d[find(d, e[0])] = find(d, e[1]); changed = true
            }
        }
    }
    return true
}

function zeros(len) { var a = []; for (var i = 0; i < len; i++) a.push(0); return a }

// Depth-first search with propagation; counts solutions up to 2 and remembers the first.
function search(g, clues, cells, st) {
    if (st.count >= 2 || st.nodes >= st.limit) return
    st.nodes++
    if (!propagate(g, clues, cells, true)) return
    var i = cells.indexOf(0)
    if (i < 0) { st.count++; if (!st.sol) st.sol = cells.slice(); return }
    for (var v = 1; v <= 2; v++) {
        var c = cells.slice(); c[i] = v
        search(g, clues, c, st)
    }
}

// { count: 0-2, sol: first solution or null, over: true when the node limit stopped the search early }
function countSolutions(n, clues, limit) {
    var st = { count: 0, sol: null, nodes: 0, limit: limit || SEARCH_NODES }
    search(geo(n), clues, zeros(n * n), st)
    return { count: st.count, sol: st.sol, over: st.nodes >= st.limit && st.count < 2 }
}

// Does a solver of this level (1 counting only, 2 + loop rule, 3 + guessing) find the one solution?
function solvable(n, clues, level) {
    var g = geo(n)
    if (level >= 3) { var r = countSolutions(n, clues); return r.count === 1 && !r.over }
    var cells = zeros(n * n)
    return propagate(g, clues, cells, level === 2) && cells.indexOf(0) < 0
}

function shuffle(a, rnd) {
    for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)), t = a[i]; a[i] = a[j]; a[j] = t }
    return a
}

// A random loop-free fill (retries in the rare case a cell has no loop-free choice left).
function randomFill(n, rnd) {
    var g = geo(n)
    for (;;) {
        var cells = zeros(n * n), d = newDsu(g.P * g.P), ok = true, order = []
        for (var i = 0; i < n * n; i++) order.push(i)
        shuffle(order, rnd)
        for (var k = 0; k < order.length && ok; k++) {
            var cell = order[k], v = rnd() < 0.5 ? 1 : 2, e = g.ends[cell][v - 1]
            if (find(d, e[0]) === find(d, e[1])) { v = 3 - v; e = g.ends[cell][v - 1]; if (find(d, e[0]) === find(d, e[1])) ok = false }
            if (!ok) break
            cells[cell] = v; d[find(d, e[0])] = find(d, e[1])
        }
        if (ok) return cells
    }
}

// The clue of every point for a full fill.
function cluesOf(n, cells) {
    var g = geo(n), out = []
    for (var p = 0; p < g.P * g.P; p++) {
        var cnt = 0
        g.adj[p].forEach(function (a) { if (cells[a[0]] === a[1]) cnt++ })
        out.push(cnt)
    }
    return out
}

// Generation runs in steps so the UI can breathe: start() makes the full clue set, step() removes clues
// (a clue stays when the puzzle would no longer be solvable at this difficulty) and returns true when done.
function start(n, diff, rnd) {
    rnd = rnd || Math.random
    var sol = randomFill(n, rnd), clues = cluesOf(n, sol), order = []
    for (var p = 0; p < clues.length; p++) order.push(p)
    return { n: n, level: LEVELS.indexOf(diff) + 1, sol: sol, clues: clues, order: shuffle(order, rnd), pos: 0 }
}
function step(st, ms) {
    var end = Date.now() + ms
    while (st.pos < st.order.length && Date.now() < end) {
        var p = st.order[st.pos++], keep = st.clues[p]
        st.clues[p] = -1
        if (!solvable(st.n, st.clues, st.level)) st.clues[p] = keep
    }
    return st.pos >= st.order.length
}
function generate(n, diff, rnd) {
    var st = start(n, diff, rnd)
    step(st, 1e9)
    return { n: n, clues: st.clues, sol: st.sol }
}

// Is sol a loop-free full fill that meets every clue? (used to validate saved games)
function validSolution(n, clues, sol) {
    var g = geo(n)
    if (!Array.isArray(sol) || sol.length !== n * n || !Array.isArray(clues) || clues.length !== g.P * g.P) return false
    for (var i = 0; i < sol.length; i++) if (sol[i] !== 1 && sol[i] !== 2) return false
    if (!dsuOf(g, sol, -1)) return false
    var real = cluesOf(n, sol)
    for (var p = 0; p < clues.length; p++) {
        if (!(clues[p] >= -1 && clues[p] <= 4 && Math.floor(clues[p]) === clues[p])) return false
        if (clues[p] >= 0 && clues[p] !== real[p]) return false
    }
    return true
}

// State of the board: per point cnt (touching), unk (empty cells beside it), sat (clue met and all its cells
// filled), bad (clue can no longer be met); per cell loop (its diagonal lies on a closed loop); solved.
function analyze(n, clues, cells) {
    var g = geo(n), np = g.P * g.P, cnt = [], unk = [], sat = [], bad = [], loop = [], p, i
    var solved = true
    for (p = 0; p < np; p++) {
        var c = 0, u = 0
        g.adj[p].forEach(function (a) { var x = cells[a[0]]; if (x === 0) u++; else if (x === a[1]) c++ })
        cnt.push(c); unk.push(u)
        var cl = clues[p]
        sat.push(cl >= 0 && u === 0 && c === cl)
        bad.push(cl >= 0 && (c > cl || c + u < cl))
        if (cl >= 0 && !sat[p]) solved = false
    }
    for (i = 0; i < cells.length; i++) {
        if (!cells[i]) { loop.push(false); solved = false; continue }
        var d = dsuOf(g, cells, i), e = g.ends[i][cells[i] - 1]
        var inLoop = !!d && find(d, e[0]) === find(d, e[1])
        loop.push(inLoop)
        if (inLoop) solved = false
    }
    return { cnt: cnt, unk: unk, sat: sat, bad: bad, loop: loop, solved: solved }
}

// One pass of the counting rule on every clue (a met clue: the open cells beside it point away; a clue that
// needs every open cell: they all touch it). With an empty board this fills the 0s, the 4s and the edge and
// corner clues. Never touches cell `skip` (the one just played). Returns a new array.
function autoFill(n, clues, cells, skip) {
    var g = geo(n), out = cells.slice()
    for (var p = 0; p < clues.length; p++) {
        var cl = clues[p]
        if (cl < 0) continue
        var cnt = 0, unk = 0
        g.adj[p].forEach(function (a) { var x = cells[a[0]]; if (x === 0) unk++; else if (x === a[1]) cnt++ })
        if (!unk || cnt > cl || (cnt !== cl && cnt + unk !== cl)) continue
        var touch = cnt !== cl
        g.adj[p].forEach(function (a) { if (cells[a[0]] === 0 && a[0] !== skip) out[a[0]] = touch ? a[1] : 3 - a[1] })
    }
    return out
}

// The next hint: { kind, cell, v, point, cells } with kind "wrong" (a placed diagonal differs from the solution),
// "met" (a clue already has its diagonals: the open cells beside it point away), "needs" (a clue needs every open
// cell beside it), "loop" (the other diagonal would close a loop), "reveal" (nothing is forced: shown from the
// solution), or "none" (the board is full).
function hint(n, clues, sol, cells) {
    var g = geo(n), i, p
    for (i = 0; i < cells.length; i++) if (cells[i] && cells[i] !== sol[i]) return { kind: "wrong", cell: i, cells: [i], point: -1 }
    for (p = 0; p < clues.length; p++) {
        var cl = clues[p]
        if (cl < 0) continue
        var cnt = 0, open = []
        g.adj[p].forEach(function (a) { var x = cells[a[0]]; if (x === 0) open.push(a); else if (x === a[1]) cnt++ })
        if (!open.length || (cnt !== cl && cnt + open.length !== cl)) continue
        return { kind: cnt === cl ? "met" : "needs", cell: open[0][0], v: sol[open[0][0]], point: p, cells: open.map(function (a) { return a[0] }) }
    }
    var d = dsuOf(g, cells, -1)
    if (d) for (i = 0; i < cells.length; i++) {
        if (cells[i]) continue
        for (var v = 1; v <= 2; v++) {
            var e = g.ends[i][v - 1]
            if (find(d, e[0]) === find(d, e[1])) return { kind: "loop", cell: i, v: 3 - v, point: -1, cells: [i] }
        }
    }
    i = cells.indexOf(0)
    return i < 0 ? { kind: "none", cells: [], point: -1 } : { kind: "reveal", cell: i, v: sol[i], point: -1, cells: [i] }
}

// Which diagonal a pen stroke draws: 1 "\" (down to the right), 2 "/" , 0 when it is too flat, too upright or too short.
// strokes: [[{x, y}, ...], ...] (the longest one counts).
function strokeDir(strokes, cell) {
    var best = null, bl = 0
    strokes.forEach(function (s) {
        if (s.length < 2) return
        var l = Math.hypot(s[s.length - 1].x - s[0].x, s[s.length - 1].y - s[0].y)
        if (l > bl) { bl = l; best = s }
    })
    if (!best || bl < 0.3 * cell) return 0
    var dx = best[best.length - 1].x - best[0].x, dy = best[best.length - 1].y - best[0].y
    if (Math.min(Math.abs(dx), Math.abs(dy)) < 0.35 * Math.max(Math.abs(dx), Math.abs(dy))) return 0
    return dx * dy > 0 ? 1 : 2
}

if (typeof module !== "undefined") module.exports = { SIZES: SIZES, LEVELS: LEVELS, geo: geo, propagate: propagate, countSolutions: countSolutions,
    solvable: solvable, randomFill: randomFill, cluesOf: cluesOf, start: start, step: step, generate: generate, validSolution: validSolution,
    analyze: analyze, autoFill: autoFill, hint: hint, strokeDir: strokeDir, zeros: zeros }
