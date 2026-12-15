.pragma library
// Regions: fill every cell with a number; each connected group of equal numbers has exactly that many cells.
// Numbers are 1-9; 0 means empty. Two groups of the same size never touch (they would be one group).

var SIZES = [6, 8, 10]
var LEVELS = ["easy", "medium", "hard"]
var MAX_SIZE = { easy: 5, medium: 7, hard: 9 }          // biggest group the generator makes
var KEEP = { easy: 0.55, medium: 0.47, hard: 0 }          // share of the cells that keep their number at least (0: take away as many as possible)
var NODE_CAP = 100000                                   // search steps per uniqueness check: keeps every check short
var RETRY_CAP = { 6: 100000, 8: 250000, 10: 250000 }   // a removal that hit NODE_CAP is tried again with this many

function neighbours(n) {
    var nb = []
    for (var i = 0; i < n * n; i++) {
        var r = Math.floor(i / n), c = i % n, a = []
        if (r > 0) a.push(i - n)
        if (c > 0) a.push(i - 1)
        if (c < n - 1) a.push(i + 1)
        if (r < n - 1) a.push(i + n)
        nb.push(a)
    }
    return nb
}

// Connected groups of equal non-zero numbers: { id: group of each cell (-1 empty), cells: [[cell...]], val: [number] }.
function groups(n, vals) {
    var nb = neighbours(n), id = [], cells = [], val = []
    for (var i = 0; i < n * n; i++) id.push(-1)
    for (var s = 0; s < n * n; s++) {
        if (!vals[s] || id[s] >= 0) continue
        var g = cells.length, list = [s], k = 0
        id[s] = g
        while (k < list.length) {
            nb[list[k++]].forEach(function (u) { if (id[u] < 0 && vals[u] === vals[s]) { id[u] = g; list.push(u) } })
        }
        cells.push(list); val.push(vals[s])
    }
    return { id: id, cells: cells, val: val }
}

// Every cell filled and every group exactly as big as its number.
function isSolved(n, vals) {
    for (var i = 0; i < n * n; i++) if (!vals[i]) return false
    var g = groups(n, vals)
    return g.cells.every(function (c, k) { return c.length === g.val[k] })
}

// ── solver ──
// Counts the ways to complete the grid (up to limit), by placing the group of the first empty cell: every shape
// (Redelmeier's walk over polyominoes) that fits the numbers given. cap bounds the work; capped = not finished.
function solve(n, clues, limit, cap) {
    var N = n * n, nb = neighbours(n), v = [], count = 0, nodes = 0, capped = false, sol = null
    for (var i = 0; i < N; i++) v.push(0)
    function stop() { return capped || count >= limit }
    function place(poly) {
        var s = poly.length
        for (var a = 0; a < s; a++) {
            var list = nb[poly[a]]
            for (var b = 0; b < list.length; b++) {
                var u = list[b]
                if (v[u] === s) return                                   // would join another group of the same size
                if (!v[u] && clues[u] === s && poly.indexOf(u) < 0) return
            }
        }
        poly.forEach(function (c) { v[c] = s })
        search()
        poly.forEach(function (c) { v[c] = 0 })
    }
    function visit(poly, untried, need, seen) {
        var k = poly.length
        if (!need || k === need) place(poly)
        if (stop() || k >= (need || 9)) return
        var local = untried.slice()
        while (local.length && !stop()) {
            var c = local.pop()
            if (++nodes > cap) { capped = true; return }
            var q = clues[c]
            if (q && need && q !== need) continue
            var nn = need || q
            if (nn && k + 1 > nn) continue                               // the shape would get bigger than its number
            var child = local.slice(), added = []
            nb[c].forEach(function (u) { if (!v[u] && !seen[u]) { seen[u] = 1; added.push(u); child.push(u) } })
            poly.push(c)
            visit(poly, child, nn, seen)
            poly.pop()
            added.forEach(function (u) { seen[u] = 0 })
        }
    }
    function search() {
        var p = 0
        while (p < N && v[p]) p++
        if (p === N) { count++; if (!sol) sol = v.slice(); return }
        var seen = new Uint8Array(N), first = []
        seen[p] = 1
        nb[p].forEach(function (u) { if (!v[u]) { seen[u] = 1; first.push(u) } })
        visit([p], first, clues[p], seen)
    }
    search()
    return { count: count, capped: capped, sol: sol }
}

// ── generator ──
// Cuts the grid into groups of at most maxSize cells, no two of the same size touching; null when it got stuck.
// Returns the grid of numbers (each cell holds the size of its group).
function tile(n, maxSize, rand) {
    var N = n * n, nb = neighbours(n), val = []
    for (var i = 0; i < N; i++) val.push(0)
    for (var s = 0; s < N; s++) {
        if (val[s]) continue
        var done = false
        for (var attempt = 0; attempt < 12 && !done; attempt++) {
            var target = rand() < 0.1 ? 1 : 2 + Math.floor(rand() * (maxSize - 1)), cells = [s], inSet = {}
            inSet[s] = true
            while (cells.length < target) {
                var open = []
                cells.forEach(function (c) { nb[c].forEach(function (u) { if (!val[u] && !inSet[u] && open.indexOf(u) < 0) open.push(u) }) })
                if (!open.length) break
                var pick = open[Math.floor(rand() * open.length)]
                cells.push(pick); inSet[pick] = true
            }
            var size = cells.length
            if (cells.some(function (c) { return nb[c].some(function (u) { return val[u] === size }) })) continue
            cells.forEach(function (c) { val[c] = size })
            done = true
        }
        if (!done) return null
    }
    return val
}

// generator(n, level, rand) makes a puzzle in slices: call step(ms) until it returns true, then read puzzle = { n, clues, sol }.
// It tiles the grid, then takes numbers away in random order while the solver still finds exactly one solution.
function generator(n, level, rand) {
    rand = rand || Math.random
    if (LEVELS.indexOf(level) < 0) level = "medium"
    var N = n * n, g = { puzzle: null }, sol = null, clues = null, order = [], at = 0, left = 0, retry = [], rat = 0
    var keep = Math.ceil(N * KEEP[level])
    g.step = function (ms) {
        var end = Date.now() + ms
        while (!g.puzzle) {
            if (Date.now() > end) return false
            if (!sol) {
                sol = tile(n, MAX_SIZE[level], rand)
                if (sol) {
                    clues = sol.slice(); left = N
                    for (var i = 0; i < N; i++) order.push(i)
                    for (var j = N - 1; j > 0; j--) { var r = Math.floor(rand() * (j + 1)), t = order[j]; order[j] = order[r]; order[r] = t }
                }
            } else if (left <= keep || (at >= N && rat >= retry.length)) {
                g.puzzle = { n: n, clues: clues, sol: sol }
            } else {
                // first pass: every number once; those whose check hit the cap get a second try with a bigger cap (Hard only)
                var first = at < N
                var c = first ? order[at++] : retry[rat++], was = clues[c]
                clues[c] = 0
                var s = solve(n, clues, 2, first ? NODE_CAP : RETRY_CAP[n])
                if (s.count === 1 && !s.capped) left--
                else { clues[c] = was; if (first && s.capped && level === "hard") retry.push(c) }
            }
        }
        return true
    }
    return g
}

function generate(n, level, rand) {
    var g = generator(n, level, rand)
    g.step(1e9)
    return g.puzzle
}

// ── helping the player ──
// Fills what is forced. A group that is too small must grow into an empty cell next to it. If it has only one such cell
// (one that would not make it too big by joining another group of the same number), that cell is its. If the empty cells
// it can reach, none touching another group of its number, are just enough, they all are.
// Returns the first such step: { cells, value, from: the group, why: "one" | "all" } or null.
function forcedStep(n, vals) {
    var nb = neighbours(n), g = groups(n, vals)
    function sameNear(cell, k) {                          // the groups of group k's number around a cell (k itself included if it touches)
        var ids = []
        nb[cell].forEach(function (u) { var d = g.id[u]; if (d >= 0 && g.val[d] === g.val[k] && ids.indexOf(d) < 0) ids.push(d) })
        return ids
    }
    for (var k = 0; k < g.cells.length; k++) {
        var need = g.val[k] - g.cells[k].length
        if (need <= 0) continue
        var edge = []
        g.cells[k].forEach(function (c) {
            nb[c].forEach(function (u) {
                if (vals[u] || edge.indexOf(u) >= 0) return
                var size = 1
                sameNear(u, k).forEach(function (d) { size += g.cells[d].length })
                if (size <= g.val[k]) edge.push(u)
            })
        })
        if (edge.length === 1) return { cells: edge, value: g.val[k], from: g.cells[k], why: "one" }
        var reach = edge.slice(), at = 0, clean = true
        while (clean && at < reach.length) {
            if (sameNear(reach[at], k).some(function (d) { return d !== k })) clean = false
            else nb[reach[at++]].forEach(function (u) { if (!vals[u] && reach.indexOf(u) < 0) reach.push(u) })
        }
        if (clean && reach.length === need) return { cells: reach, value: g.val[k], from: g.cells[k], why: "all" }
    }
    return null
}

// vals with every forced step applied (repeatedly).
function autoFill(n, vals) {
    var out = vals.slice()
    for (var guard = 0; guard < n * n; guard++) {
        var f = forcedStep(n, out)
        if (!f) break
        f.cells.forEach(function (c) { out[c] = f.value })
    }
    return out
}

// The cells whose number differs from the solution.
function wrongCells(vals, sol) {
    var o = []
    vals.forEach(function (x, i) { if (x && x !== sol[i]) o.push(i) })
    return o
}

// The next hint: { kind: "wrong" | "forced" | "reveal" | "done", cells, from, value, why }.
function hint(n, clues, vals, sol) {
    var w = wrongCells(vals, sol)
    if (w.length) return { kind: "wrong", cells: [w[0]], from: [], value: vals[w[0]] }
    var f = forcedStep(n, vals)
    if (f) return { kind: "forced", cells: f.cells, from: f.from, value: f.value, why: f.why }
    var nb = neighbours(n), empty = []
    for (var i = 0; i < n * n; i++) if (!vals[i]) empty.push(i)
    if (!empty.length) return { kind: "done", cells: [], from: [] }
    // a cell next to a filled cell of the same group of the solution, else the first empty one
    var best = empty.filter(function (c) { return nb[c].some(function (u) { return vals[u] === sol[c] && sol[u] === sol[c] }) })
    var c0 = best.length ? best[0] : empty[0]
    return { kind: "reveal", cells: [c0], from: [], value: sol[c0] }
}

// ── saving ──
function encode(vals) { return vals.join("") }
function decode(s) { return s.split("").map(Number) }

// true when o is a saved game that is consistent: a legal size and level, a solution that solves the grid, clues taken
// from it, and the player's numbers (a string of digits) keeping every clue.
function valid(o) {
    if (!o || SIZES.indexOf(o.n) < 0 || LEVELS.indexOf(o.level) < 0) return false
    var N = o.n * o.n
    if (!Array.isArray(o.clues) || o.clues.length !== N || !Array.isArray(o.sol) || o.sol.length !== N) return false
    if (typeof o.vals !== "string" || o.vals.length !== N || !/^[0-9]+$/.test(o.vals)) return false
    if (!isSolved(o.n, o.sol)) return false
    var vals = decode(o.vals)
    for (var i = 0; i < N; i++) {
        if (typeof o.clues[i] !== "number" || (o.clues[i] && o.clues[i] !== o.sol[i])) return false
        if (o.clues[i] && vals[i] !== o.clues[i]) return false
    }
    if (o.hist !== undefined) {
        if (!Array.isArray(o.hist) || o.hist.length > 200) return false
        if (!o.hist.every(function (h) { return typeof h === "string" && h.length === N && /^[0-9]+$/.test(h) })) return false
    }
    return true
}

if (typeof module !== "undefined") module.exports = { SIZES: SIZES, LEVELS: LEVELS, MAX_SIZE: MAX_SIZE, NODE_CAP: NODE_CAP, neighbours: neighbours, groups: groups, isSolved: isSolved, solve: solve, tile: tile, generator: generator, generate: generate, forcedStep: forcedStep, autoFill: autoFill, wrongCells: wrongCells, hint: hint, encode: encode, decode: decode, valid: valid }
