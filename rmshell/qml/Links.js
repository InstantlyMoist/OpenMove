.pragma library
// Links: join each pair of equal numbers with a path along the grid. Paths never cross or branch, and (option) fill every cell.
// Cells are numbered row*n+col. dots[c] = [a, b] are the two cells of pair c (shown as the number c+1).
// A path is the list of cells from one dot on; paths[c] is [] when pair c has no path yet. sol[c] is the full path of pair c
// from dots[c][0] to dots[c][1]; together the sol paths cover every cell.

var SIZES = [5, 7, 9]
// pairs per size and level: [pairs to start from, fewest, most]. Fewer, longer paths leave more ways to go wrong.
var PAIRS = { 5: { easy: [6, 7, 9], medium: [4, 5, 6], hard: [3, 3, 4] },
              7: { easy: [11, 11, 14], medium: [7, 9, 10], hard: [5, 5, 8] },
              9: { easy: [14, 19, 23], medium: [9, 16, 18], hard: [11, 8, 15] } }
var LEVELS = { easy: true, medium: true, hard: true }

var nbCache = {}
function neighbours(n) {
    if (nbCache[n]) return nbCache[n]
    var out = []
    for (var i = 0; i < n * n; i++) {
        var r = Math.floor(i / n), c = i % n, a = []
        if (r > 0) a.push(i - n)
        if (c > 0) a.push(i - 1)
        if (c < n - 1) a.push(i + 1)
        if (r < n - 1) a.push(i + n)
        out.push(a)
    }
    return (nbCache[n] = out)
}
function adjacent(n, a, b) { return neighbours(n)[a].indexOf(b) >= 0 }

// ── paths held by the player ──

// The pair that has a dot on cell, or -1.
function dotAt(dots, cell) {
    for (var c = 0; c < dots.length; c++) if (dots[c][0] === cell || dots[c][1] === cell) return c
    return -1
}
// Which pair's path covers each cell (-1 for none).
function owners(n, paths) {
    var o = []
    for (var i = 0; i < n * n; i++) o.push(-1)
    paths.forEach(function (p, c) { p.forEach(function (x) { o[x] = c }) })
    return o
}
// true when path p joins the two dots of pair c
function isComplete(dots, c, p) {
    return p.length >= 2 && ((p[0] === dots[c][0] && p[p.length - 1] === dots[c][1]) || (p[0] === dots[c][1] && p[p.length - 1] === dots[c][0]))
}
function doneCount(dots, paths) {
    var k = 0
    for (var c = 0; c < dots.length; c++) if (paths[c] && isComplete(dots, c, paths[c])) k++
    return k
}
function coveredCount(paths) {
    var k = 0
    paths.forEach(function (p) { k += p.length })
    return k
}
// true when every pair is joined and, with fill, every cell is used
function isSolved(n, dots, paths, fill) {
    if (doneCount(dots, paths) !== dots.length) return false
    return !fill || coveredCount(paths) === n * n
}
function emptyPaths(k) {
    var p = []
    for (var c = 0; c < k; c++) p.push([])
    return p
}
function copyPaths(paths) { return paths.map(function (p) { return p.slice() }) }
function encode(paths) { return paths.map(function (p) { return p.join(",") }).join(";") }
// Inverse of encode; null when the text is not k lists of cell numbers.
function decode(text, k) {
    if (typeof text !== "string") return null
    var parts = text.split(";")
    if (parts.length !== k) return null
    var out = []
    for (var i = 0; i < k; i++) {
        var p = parts[i] === "" ? [] : parts[i].split(",").map(Number)
        for (var j = 0; j < p.length; j++) if (!(p[j] >= 0) || Math.floor(p[j]) !== p[j]) return null
        out.push(p)
    }
    return out
}

// Cells of the path from `from` toward `to` that the pointer crosses, one adjacent step at a time (the longer way first).
function route(n, from, to) {
    var out = [], r = Math.floor(from / n), c = from % n, tr = Math.floor(to / n), tc = to % n
    while (r !== tr || c !== tc) {
        if (Math.abs(tr - r) >= Math.abs(tc - c)) r += tr > r ? 1 : -1
        else c += tc > c ? 1 : -1
        out.push(r * n + c)
    }
    return out
}

// What pressing on cell does: the paths with that pair's path cut back to the cell (a dot starts the pair afresh),
// and the pair that is now being drawn. null when the cell is empty.
function startDrag(n, dots, paths, cell) {
    var d = dotAt(dots, cell), c = d, np = copyPaths(paths)
    if (d >= 0) {
        var p = paths[d]
        if (p.length && p[p.length - 1] === cell && !isComplete(dots, d, p)) return { paths: np, c: d }
        np[d] = [cell]
        return { paths: np, c: d }
    }
    c = owners(n, paths)[cell]
    if (c < 0) return null
    np[c] = paths[c].slice(0, paths[c].indexOf(cell) + 1)
    return { paths: np, c: c }
}

// One step of the pointer: the path of pair c reaches for the adjacent cell x. Backing up, or running into the path itself,
// cuts it back; a dot of another pair stops it; another pair's path is cut where it is crossed.
// Returns the new paths, or the same object when the step is not allowed.
function stepTo(n, dots, paths, c, x) {
    var p = paths[c]
    if (!p.length || !adjacent(n, p[p.length - 1], x)) return paths
    var np = copyPaths(paths), i = p.indexOf(x)
    if (i >= 0) { np[c] = p.slice(0, i + 1); return np }
    if (isComplete(dots, c, p)) return paths
    var d = dotAt(dots, x)
    if (d >= 0 && d !== c) return paths
    var o = owners(n, paths)[x]
    if (o >= 0) np[o] = np[o].slice(0, np[o].indexOf(x))
    np[c] = p.concat([x])
    return np
}

// While one stroke draws pair c: every other pair's path as it was when the stroke began (base), cut only where the
// path of c now lies. Backing off restores what was cut earlier in the same stroke. The same object when nothing changes.
function restoreCuts(n, base, paths, c) {
    var cov = {}, np = null
    paths[c].forEach(function (x) { cov[x] = true })
    for (var d = 0; d < base.length; d++) {
        if (d === c) continue
        var orig = base[d], at = orig.length
        for (var i = 0; i < orig.length; i++) if (cov[orig[i]]) { at = i; break }
        if (paths[d].length !== at) {
            if (!np) np = copyPaths(paths)
            np[d] = orig.slice(0, at)
        }
    }
    return np || paths
}

// Drops paths that are only a lone dot.
function tidy(paths) { return paths.map(function (p) { return p.length > 1 ? p : [] }) }

// Cells where the player's paths differ from the solution.
function wrongCells(n, sol, paths) {
    var a = owners(n, sol), b = owners(n, paths), out = []
    for (var i = 0; i < n * n; i++) if (b[i] >= 0 && b[i] !== a[i]) out.push(i)
    return out
}

// The next hint: the whole solution path of one pair that is not right yet, taking the one that cuts the fewest other
// paths. Returns { c, paths } or null when every pair is right.
function hint(n, dots, sol, paths) {
    var best = -1, bestCost = 1e9, o = owners(n, paths)
    for (var c = 0; c < dots.length; c++) {
        var s = sol[c], p = paths[c]
        var same = p.length === s.length && (p.join() === s.join() || p.slice().reverse().join() === s.join())
        if (same) continue
        var cost = 0
        s.forEach(function (x) { if (o[x] >= 0 && o[x] !== c) cost++ })
        if (cost < bestCost) { best = c; bestCost = cost }
    }
    if (best < 0) return null
    var np = copyPaths(paths), inSol = {}
    sol[best].forEach(function (x) { inSol[x] = true })
    np[best] = sol[best].slice()
    for (var d = 0; d < np.length; d++) {
        if (d === best) continue
        for (var i = 0; i < np[d].length; i++) if (inSol[np[d][i]]) { np[d] = np[d].slice(0, i); break }
    }
    return { c: best, paths: tidy(np) }
}

// The only way to finish pair c from where its path stops, over empty cells: the cells to add, or null when there is no
// route, several routes, or too many to count.
function onlyRoute(n, dots, paths, c) {
    var p = paths[c], head = p.length ? p[p.length - 1] : dots[c][0]
    var target = p.length ? (p[0] === dots[c][0] ? dots[c][1] : dots[c][0]) : dots[c][1]
    if (p.length && isComplete(dots, c, p)) return null
    var o = owners(n, paths), nb = neighbours(n), seen = [], found = null, count = 0, budget = 3000
    if (!p.length) o[head] = c
    function walk(cell, acc) {
        if (count > 1 || budget-- < 0) { count = 2; return }
        if (cell === target) { count++; found = acc.slice(); return }
        for (var i = 0; i < nb[cell].length; i++) {
            var x = nb[cell][i]
            if (seen[x] || (o[x] >= 0 && x !== target) || (x !== target && dotAt(dots, x) >= 0)) continue
            seen[x] = true; acc.push(x)
            walk(x, acc)
            acc.pop(); seen[x] = false
        }
    }
    seen[head] = true
    walk(head, [])
    if (count !== 1) return null
    return p.length ? found : [head].concat(found)
}
// Completes every pair that has only one route left (repeating, since each route changes the others). Returns the paths.
function autoComplete(n, dots, paths) {
    var np = copyPaths(paths), again = true
    while (again) {
        again = false
        for (var c = 0; c < dots.length; c++) {
            var r = onlyRoute(n, dots, np, c)
            if (r) { np[c] = np[c].concat(r); again = true }
        }
    }
    return np
}

// ── solver ──
// Counts the ways to join every pair and fill every cell, growing the paths from the first dot of each pair.
// A search step is one square tried; step(nodes) runs a slice and returns true when the search is over.
function newSearch(n, dots, limit, maxNodes) {
    var k = dots.length, nb = neighbours(n), N = n * n, i
    var grid = [], head = [], tgt = [], done = [], term = [], comp = []
    for (i = 0; i < N; i++) { grid.push(-1); term.push(0); comp.push(-1) }
    for (var c = 0; c < k; c++) { grid[dots[c][0]] = c; grid[dots[c][1]] = c; head.push(dots[c][0]); tgt.push(dots[c][1]); done.push(0) }
    var S = { sols: 0, nodes: 0, aborted: false, finished: false, found: [] }
    var empties = N - 2 * k, ndone = 0, stack = [], queue = []

    // null when the position is hopeless, otherwise the squares to try next (or [] for a finished position)
    function expand() {
        S.nodes++
        var x, y, j, c2
        for (x = 0; x < N; x++) term[x] = 0
        for (c2 = 0; c2 < k; c2++) if (!done[c2]) { term[head[c2]] = 1; term[tgt[c2]] = 1 }
        if (ndone === k) { if (empties === 0) { S.sols++; S.found.push(grid.slice()) } return null }
        var ncomp = 0
        for (x = 0; x < N; x++) comp[x] = -1
        for (x = 0; x < N; x++) {
            if (grid[x] !== -1) continue
            var open = 0
            for (j = 0; j < nb[x].length; j++) if (grid[nb[x][j]] === -1 || term[nb[x][j]]) open++
            if (open < 2) return null
            if (comp[x] < 0) {
                comp[x] = ncomp; queue.length = 0; queue.push(x)
                while (queue.length) {
                    y = queue.pop()
                    for (j = 0; j < nb[y].length; j++) if (grid[nb[y][j]] === -1 && comp[nb[y][j]] < 0) { comp[nb[y][j]] = ncomp; queue.push(nb[y][j]) }
                }
                ncomp++
            }
        }
        var touched = []
        for (j = 0; j < ncomp; j++) touched.push(false)
        var best = -1, bestOpts = null
        for (c2 = 0; c2 < k; c2++) {
            if (done[c2]) continue
            var h = head[c2], t = tgt[c2], hc = [], tc = [], opts = [], adj = nb[h].indexOf(t) >= 0
            for (j = 0; j < nb[h].length; j++) if (grid[nb[h][j]] === -1) { hc.push(comp[nb[h][j]]); opts.push(nb[h][j]) }
            for (j = 0; j < nb[t].length; j++) if (grid[nb[t][j]] === -1) tc.push(comp[nb[t][j]])
            for (j = 0; j < hc.length; j++) touched[hc[j]] = true
            if (adj) opts.push(t)
            else {
                var meet = false
                for (j = 0; j < hc.length; j++) if (tc.indexOf(hc[j]) >= 0) meet = true
                if (!meet) return null
            }
            if (!opts.length) return null
            if (best < 0 || opts.length < bestOpts.length) { best = c2; bestOpts = opts }
        }
        for (j = 0; j < ncomp; j++) if (!touched[j]) return null
        return { c: best, opts: bestOpts, i: -1, prev: -1 }
    }
    function apply(f) {
        var x = f.opts[f.i]
        f.prev = head[f.c]
        if (x === tgt[f.c]) { done[f.c] = 1; ndone++ } else { grid[x] = f.c; empties-- }
        head[f.c] = x
    }
    function undo(f) {
        var x = head[f.c]
        if (x === tgt[f.c] && done[f.c]) { done[f.c] = 0; ndone-- } else { grid[x] = -1; empties++ }
        head[f.c] = f.prev
    }
    var started = false
    S.step = function (nodes) {
        var end = S.nodes + nodes
        while (S.nodes < end && !S.finished) {
            var fr
            if (!started) { started = true; fr = expand(); if (fr) stack.push(fr) }
            else {
                var f = stack[stack.length - 1]
                if (f.i >= 0) undo(f)
                f.i++
                if (f.i >= f.opts.length) { stack.pop(); fr = null }
                else { apply(f); fr = expand(); if (fr) stack.push(fr) }
            }
            if (!stack.length || S.sols >= limit) S.finished = true
            if (S.nodes >= maxNodes && !S.finished) { S.finished = true; S.aborted = true }
        }
        return S.finished
    }
    return S
}
// Number of solutions up to limit: { count, aborted, nodes }.
function solve(n, dots, limit, maxNodes) {
    var s = newSearch(n, dots, limit, maxNodes || 1e9)
    s.step(1e9)
    return { count: s.sols, aborted: s.aborted, nodes: s.nodes }
}

// ── generator ──

// A random path through all cells (a snake, shuffled by moving one end next to another cell and turning the tail back).
function randomWalk(n, rand) {
    var N = n * n, P = [], pos = [], nb = neighbours(n), i, r, c
    for (r = 0; r < n; r++) for (c = 0; c < n; c++) P.push(r * n + (r % 2 ? n - 1 - c : c))
    for (i = 0; i < N; i++) pos[P[i]] = i
    function flip(a, b) {                     // reverse P[a..b]
        for (; a < b; a++, b--) { var t = P[a]; P[a] = P[b]; P[b] = t; pos[P[a]] = a; pos[P[b]] = b }
    }
    for (var m = 0; m < N * 12; m++) {
        if (rand() < 0.5) {
            var h = P[N - 1], y = nb[h][Math.floor(rand() * nb[h].length)], j = pos[y]
            if (j < N - 2) flip(j + 1, N - 1)
        } else {
            var s = P[0], z = nb[s][Math.floor(rand() * nb[s].length)], q = pos[z]
            if (q > 1) flip(0, q - 1)
        }
    }
    return P
}

// Cuts a path of N cells into k pieces of at least 3 cells each.
function cutPoints(N, k, rand) {
    var len = []
    for (var i = 0; i < k; i++) len.push(3)
    for (var left = N - 3 * k; left > 0; left--) len[Math.floor(rand() * k)]++
    return len
}

// Splits the solution path (pieces stay at least 3 cells long) at the first cell where an alternative solution (a grid of owners) disagrees: one more pair
// with two more dots, which rules that alternative out. Returns the new { dots, sol } or null when no path is long enough.
function split(puz, alt) {
    var o = owners(puz.n, puz.sol)
    for (var x = 0; x < o.length; x++) {
        if (alt[x] === o[x]) continue
        var s = puz.sol[o[x]], i = s.indexOf(x)
        if (s.length < 6) continue
        var j = Math.max(3, Math.min(s.length - 3, i + 1))
        var sol = puz.sol.slice(), dots = puz.dots.slice()
        sol[o[x]] = s.slice(0, j); dots[o[x]] = [s[0], s[j - 1]]
        sol.push(s.slice(j)); dots.push([s[j], s[s.length - 1]])
        return { n: puz.n, dots: dots, sol: sol }
    }
    return null
}

// true when two dots of one pair touch (a free pair: its path is just the two squares)
function hasAdjacentPair(n, dots) {
    for (var c = 0; c < dots.length; c++) if (adjacent(n, dots[c][0], dots[c][1])) return true
    return false
}

// generator() works in slices so the screen stays alive: call step(nodes) until it returns true, then read puzzle.
// A try cuts a random full-grid path into pieces; while the solver finds a second solution the pieces are cut finer
// where it differs, and the puzzle is kept once it has exactly one solution.
function generator(n, level, rand) {
    rand = rand || Math.random
    var lv = PAIRS[n][level] || PAIRS[n].medium, k = lv[0], g = { puzzle: null, tries: 0 }, cur = null, search = null
    g.step = function (nodes) {
        var left = nodes
        while (!g.puzzle) {
            if (left <= 0) return false
            if (!search) {
                var P = randomWalk(n, rand), len = cutPoints(n * n, k, rand), at = 0, sol = [], dots = []
                len.forEach(function (l) { var s = P.slice(at, at + l); at += l; sol.push(s); dots.push([s[0], s[l - 1]]) })
                cur = { n: n, dots: dots, sol: sol }
                search = newSearch(n, dots, 2, 4000)
                left -= 20
            }
            var before = search.nodes
            var over = search.step(left)
            left -= search.nodes - before
            if (!over) continue
            if (!search.aborted && search.sols === 1 && cur.dots.length >= lv[1] && !(level === "hard" && hasAdjacentPair(n, cur.dots))) g.puzzle = cur
            else if (!search.aborted && search.sols > 1 && cur.dots.length < lv[2] && (cur = split(cur, search.found[1]))) search = newSearch(n, cur.dots, 2, 4000)
            else { g.tries++; search = null }
        }
        return true
    }
    return g
}
function generate(n, level, rand) {
    var g = generator(n, level, rand)
    g.step(1e12)
    return g.puzzle
}

// ── saved games ──
function validPaths(n, dots, paths) {
    var N = n * n, seen = {}
    if (!Array.isArray(paths) || paths.length !== dots.length) return false
    for (var c = 0; c < paths.length; c++) {
        var p = paths[c]
        if (!Array.isArray(p)) return false
        for (var i = 0; i < p.length; i++) {
            var x = p[i]
            if (typeof x !== "number" || Math.floor(x) !== x || x < 0 || x >= N || seen[x]) return false
            seen[x] = true
            if (i === 0 && x !== dots[c][0] && x !== dots[c][1]) return false
            if (i > 0 && !adjacent(n, p[i - 1], x)) return false
            var d = dotAt(dots, x)
            if (d >= 0 && d !== c) return false                          // never over another pair's dot
            if (d === c && i > 0 && (i < p.length - 1 || x === p[0] || p.length < 2)) return false   // a dot ends the path
        }
    }
    return true
}
function validDots(n, dots) {
    if (!Array.isArray(dots) || dots.length < 2 || dots.length > 24) return false
    var seen = {}
    for (var c = 0; c < dots.length; c++) {
        if (!Array.isArray(dots[c]) || dots[c].length !== 2) return false
        for (var j = 0; j < 2; j++) {
            var x = dots[c][j]
            if (typeof x !== "number" || Math.floor(x) !== x || x < 0 || x >= n * n || seen[x]) return false
            seen[x] = true
        }
    }
    return true
}
// A saved game: { n, diff, dots, sol, paths, hist (encoded paths), hints, el }
function validGame(o) {
    if (SIZES.indexOf(o.n) < 0 || !LEVELS[o.diff] || !validDots(o.n, o.dots)) return false
    if (!validPaths(o.n, o.dots, o.sol) || coveredCount(o.sol) !== o.n * o.n) return false
    for (var c = 0; c < o.dots.length; c++) if (!isComplete(o.dots, c, o.sol[c])) return false
    if (!validPaths(o.n, o.dots, o.paths)) return false
    if (!Array.isArray(o.hist) || o.hist.length > 60) return false
    for (var i = 0; i < o.hist.length; i++) {
        var h = decode(o.hist[i], o.dots.length)
        if (!h || !validPaths(o.n, o.dots, h)) return false
    }
    return Number.isInteger(o.hints) && o.hints >= 0 && Number.isInteger(o.el) && o.el >= 0
}

// ── looks ──
// Colours of the pairs (dot and path) and a light tint of each for the cells it covers; readable next to the number.
var COLOURS = ["#d4141c", "#1f5fbf", "#178a3c", "#d07a00", "#7a3fb0", "#0e8a8a", "#b0306b", "#6b5a2a", "#c9a400", "#2a9df4", "#6aa800", "#e85d9a", "#1c2d6b", "#e8603c", "#444444", "#9a7be0", "#8c1c1c", "#2c5c8c", "#3c7c2c", "#a85c00", "#5c2c8c", "#2c8c7c", "#8c2c5c", "#222222"]
// pairs 9 to 16 are drawn as rings (white inside, coloured number) and 17 to 24 as squares, so no pair looks like another
var TINTS = ["#f7d5d6", "#d7e2f3", "#d5eadc", "#f7e7d1", "#e7dcf1", "#d4eaea", "#f1dae4", "#e4e1d9", "#f5efd1", "#d9edfd", "#e4efd1", "#fbe2ed", "#d6d9e4", "#fbe2dc", "#dddddd", "#ede7f9", "#ead6d6", "#d9e2ea", "#dce7d9", "#efe2d1", "#e2d9ea", "#d9eae7", "#ead9e2", "#d7d7d7"]

// The little rectangles of every path (a square on each cell and a bar to the next one), as [{ x, y, w, h, c }].
function pathRects(paths, n, cs, thick) {
    var out = [], off = (cs - thick) / 2
    paths.forEach(function (p, c) {
        for (var i = 0; i < p.length; i++) {
            var x = (p[i] % n) * cs, y = Math.floor(p[i] / n) * cs
            out.push({ x: x + off, y: y + off, w: thick, h: thick, c: c })
            if (i + 1 < p.length) {
                var nx = (p[i + 1] % n) * cs, ny = Math.floor(p[i + 1] / n) * cs
                out.push({ x: Math.min(x, nx) + off, y: Math.min(y, ny) + off, w: Math.abs(nx - x) + thick, h: Math.abs(ny - y) + thick, c: c })
            }
        }
    })
    return out
}

if (typeof module !== "undefined") module.exports = {
    SIZES: SIZES, PAIRS: PAIRS, LEVELS: LEVELS, COLOURS: COLOURS, TINTS: TINTS,
    neighbours: neighbours, adjacent: adjacent, dotAt: dotAt, owners: owners, isComplete: isComplete, doneCount: doneCount,
    coveredCount: coveredCount, isSolved: isSolved, emptyPaths: emptyPaths, copyPaths: copyPaths, encode: encode, decode: decode,
    route: route, restoreCuts: restoreCuts, startDrag: startDrag, stepTo: stepTo, tidy: tidy, wrongCells: wrongCells, hint: hint, onlyRoute: onlyRoute,
    autoComplete: autoComplete, newSearch: newSearch, solve: solve, randomWalk: randomWalk, cutPoints: cutPoints,
    generator: generator, hasAdjacentPair: hasAdjacentPair, generate: generate, validPaths: validPaths, validDots: validDots, validGame: validGame, pathRects: pathRects
}
