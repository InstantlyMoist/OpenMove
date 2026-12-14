.pragma library
// Loop: draw one closed loop along the grid lines so that every number says how many of its cell's four sides the loop uses.
// Edges of an n x n grid are numbered: the n+1 rows of horizontal edges first (row r, column c = r*n+c),
// then the n rows of n+1 vertical edges (H + r*(n+1)+c, H = (n+1)*n). Dots are r*(n+1)+c.
// An edge is 0 unknown, 1 line, 2 cross (a line that is known not to be there). clues[cell] is 0-3, or -1 for no number.

var topoCache = {}

function topo(n) {
    if (topoCache[n]) return topoCache[n]
    var H = (n + 1) * n, E = 2 * H, nd = (n + 1) * (n + 1)
    var cellE = [], dotE = [], ends = []
    var r, c
    for (r = 0; r < n; r++) for (c = 0; c < n; c++) cellE.push([r * n + c, (r + 1) * n + c, H + r * (n + 1) + c, H + r * (n + 1) + c + 1])
    for (var d = 0; d < nd; d++) dotE.push([])
    for (var i = 0; i < E; i++) {
        var a, b
        if (i < H) { r = Math.floor(i / n); c = i % n; a = r * (n + 1) + c; b = a + 1 }
        else { var j = i - H; r = Math.floor(j / (n + 1)); c = j % (n + 1); a = r * (n + 1) + c; b = a + n + 1 }
        ends.push([a, b]); dotE[a].push(i); dotE[b].push(i)
    }
    return (topoCache[n] = { n: n, H: H, E: E, nd: nd, cellE: cellE, dotE: dotE, ends: ends })
}

// Joins the line edges into paths. Returns { lines, loop } where loop is the number of edges of a closed loop
// (0 if there is none) or -1 when a dot has more than two lines or there are two closed loops.
function paths(t, e) {
    var par = [], i, lines = 0
    for (i = 0; i < t.nd; i++) par.push(i)
    function find(x) { while (par[x] !== x) { par[x] = par[par[x]]; x = par[x] } return x }
    for (i = 0; i < t.E; i++) if (e[i] === 1) { lines++; par[find(t.ends[i][0])] = find(t.ends[i][1]) }
    var edges = {}, open = {}
    for (i = 0; i < t.E; i++) if (e[i] === 1) { var q = find(t.ends[i][0]); edges[q] = (edges[q] || 0) + 1 }
    for (var d = 0; d < t.nd; d++) {
        var deg = 0
        for (var k = 0; k < t.dotE[d].length; k++) if (e[t.dotE[d][k]] === 1) deg++
        if (deg > 2) return { lines: lines, loop: -1 }
        if (deg === 1) open[find(d)] = true
    }
    var loop = 0
    for (var root in edges) if (!open[root]) { if (loop) return { lines: lines, loop: -1 }; loop = edges[root] }
    return { lines: lines, loop: loop }
}

// How many sides of each clued cell carry a line.
function counts(n, e) {
    var t = topo(n)
    return t.cellE.map(function (s) { return (e[s[0]] === 1) + (e[s[1]] === 1) + (e[s[2]] === 1) + (e[s[3]] === 1) })
}

// true when the lines form exactly one closed loop and every number is right.
function isSolved(n, clues, e) {
    var t = topo(n), p = paths(t, e)
    if (p.loop <= 0 || p.loop !== p.lines) return false
    var cnt = counts(n, e)
    for (var c = 0; c < n * n; c++) if (clues[c] >= 0 && clues[c] !== cnt[c]) return false
    return true
}

// ── solver ──
// Fills in every edge the rules force. The rules: a number's remaining sides are all lines or all crosses once the count
// is reached or only just possible; a dot has 0 or 2 lines; a closed loop must be the only line. false on a contradiction.
function propagate(t, clues, e) {
    var changed = true, c, d, k, s, v
    while (changed) {
        changed = false
        for (c = 0; c < t.cellE.length; c++) {
            var cl = clues[c]
            if (cl < 0) continue
            var l = 0, u = 0
            s = t.cellE[c]
            for (k = 0; k < 4; k++) { if (e[s[k]] === 1) l++; else if (e[s[k]] === 0) u++ }
            if (l > cl || l + u < cl) return false
            if (u > 0 && (l === cl || l + u === cl)) {
                v = l === cl ? 2 : 1
                for (k = 0; k < 4; k++) if (e[s[k]] === 0) e[s[k]] = v
                changed = true
            }
        }
        for (d = 0; d < t.nd; d++) {
            var dl = 0, du = 0
            s = t.dotE[d]
            for (k = 0; k < s.length; k++) { if (e[s[k]] === 1) dl++; else if (e[s[k]] === 0) du++ }
            if (dl > 2) return false
            if (dl === 2 && du > 0) { for (k = 0; k < s.length; k++) if (e[s[k]] === 0) e[s[k]] = 2; changed = true }
            else if (dl === 1) {
                if (du === 0) return false
                if (du === 1) { for (k = 0; k < s.length; k++) if (e[s[k]] === 0) e[s[k]] = 1; changed = true }
            } else if (dl === 0 && du === 1) { for (k = 0; k < s.length; k++) if (e[s[k]] === 0) e[s[k]] = 2; changed = true }
        }
        if (!changed) {
            var p = paths(t, e)
            if (p.loop < 0 || (p.loop > 0 && p.loop !== p.lines)) return false
            if (p.loop > 0) for (var i = 0; i < t.E; i++) if (e[i] === 0) { e[i] = 2; changed = true }
        }
    }
    return true
}

function hasLoose(t, e, d) {
    var l = 0, s = t.dotE[d]
    for (var k = 0; k < s.length; k++) if (e[s[k]] === 1) l++
    return l === 1
}

function search(t, clues, e, st) {
    if (++st.nodes > st.limit) { st.aborted = true; return }
    if (!propagate(t, clues, e)) return
    // branch on an edge next to a loose end if there is one, so a wrong guess fails quickly
    var x = -1, i
    for (i = 0; i < t.E; i++) if (e[i] === 0) {
        if (x < 0) x = i
        if (hasLoose(t, e, t.ends[i][0]) || hasLoose(t, e, t.ends[i][1])) { x = i; break }
    }
    if (x < 0) {
        var p = paths(t, e)
        if (p.loop > 0 && p.loop === p.lines) { st.count++; if (!st.sol) st.sol = e.slice() }
        return
    }
    if (!st.guess) { st.stuck = true; return }
    for (var v = 1; v <= 2; v++) {
        var f = e.slice(); f[x] = v
        search(t, clues, f, st)
        if (st.count >= st.max || st.aborted) return
    }
}

// Counts the solutions of a puzzle, up to max. guess false: only the forced deductions (count is 0 if they get stuck).
// limit is the most search steps to spend; { aborted: true } means it was not decided.
function solve(n, clues, max, guess, limit) {
    var t = topo(n), e = new Array(t.E)
    for (var i = 0; i < t.E; i++) e[i] = 0
    var st = { count: 0, max: max, guess: guess, nodes: 0, limit: limit || 1500, sol: null, aborted: false, stuck: false }
    search(t, clues, e, st)
    return st
}

// ── generator ──
function shuffle(a, rnd) {
    for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)), x = a[i]; a[i] = a[j]; a[j] = x }
    return a
}

// A region of cells with no holes and no spots where it only touches itself at a corner has a boundary that is one loop.
function regionOk(inside, W) {
    var x, y
    for (y = 0; y < W - 1; y++) for (x = 0; x < W - 1; x++) {
        var a = inside[y * W + x], b = inside[y * W + x + 1], c = inside[(y + 1) * W + x], d = inside[(y + 1) * W + x + 1]
        if (a === d && b === c && a !== b) return false
    }
    var seen = new Uint8Array(W * W), stack = [0], reached = 0, outs = 0
    for (x = 0; x < W * W; x++) if (!inside[x]) outs++
    seen[0] = 1
    while (stack.length) {
        var p = stack.pop(), px = p % W, py = Math.floor(p / W)
        reached++
        var nb = [px > 0 ? p - 1 : -1, px < W - 1 ? p + 1 : -1, py > 0 ? p - W : -1, py < W - 1 ? p + W : -1]
        for (var k = 0; k < 4; k++) if (nb[k] >= 0 && !seen[nb[k]] && !inside[nb[k]]) { seen[nb[k]] = 1; stack.push(nb[k]) }
    }
    return reached === outs
}

// A random loop: grow a region of about half the cells and take its boundary. Returns the 0/1 edge array.
function randomLoop(n, rnd) {
    var t = topo(n), W = n + 2, inside = new Uint8Array(W * W)
    var size = 1, target = Math.round(n * n * (0.5 + 0.12 * rnd()))
    inside[(1 + Math.floor(rnd() * n)) * W + 1 + Math.floor(rnd() * n)] = 1
    while (size < target) {
        var front = [], x, y
        for (y = 1; y <= n; y++) for (x = 1; x <= n; x++) {
            var p = y * W + x
            if (inside[p]) continue
            var nb = inside[p - 1] + inside[p + 1] + inside[p - W] + inside[p + W]
            if (nb > 0) front.push([p, nb])
        }
        shuffle(front, rnd)
        // mostly extend with cells that touch the region once (a winding shape), the rest fill gaps
        var thin = front.filter(function (f) { return f[1] === 1 }), rest = front.filter(function (f) { return f[1] > 1 })
        var order = rnd() < 0.75 ? thin.concat(rest) : rest.concat(thin), done = false
        for (var i = 0; i < order.length && !done; i++) {
            inside[order[i][0]] = 1
            if (regionOk(inside, W)) done = true; else inside[order[i][0]] = 0
        }
        if (!done) break
        size++
    }
    var e = new Array(t.E)
    for (var k = 0; k < t.E; k++) e[k] = 0
    for (var c = 0; c < n * n; c++) {
        var q = (Math.floor(c / n) + 1) * W + (c % n) + 1, s = t.cellE[c], nbs = [q - W, q + W, q - 1, q + 1]
        for (var m = 0; m < 4; m++) if (inside[q] !== inside[nbs[m]]) e[s[m]] = 1
    }
    return e
}

// Difficulty: how many numbers may go and which deductions the player needs.
//   easy   keeps at least 65% of the numbers, solvable by the forced rules alone
//   medium removes as many as the forced rules allow
//   hard   removes as many as keeps the solution unique, which can take guessing
var LEVELS = { easy: { keep: 0.65, guess: false }, medium: { keep: 0, guess: false }, hard: { keep: 0, guess: true } }

// A generator that works in slices (so the screen stays alive): call step(ms) until it returns true, then read puzzle.
function generator(n, level, rnd) {
    rnd = rnd || Math.random
    var lv = LEVELS[level] || LEVELS.medium, g = { n: n, puzzle: null }, sol, clues, order, pos, kept
    function start() {
        for (;;) {
            sol = randomLoop(n, rnd)
            clues = counts(n, sol)
            var r0 = solve(n, clues, 2, lv.guess, 4000)
            if (r0.count === 1 && !r0.aborted) break     // a full set of numbers must itself be solvable
        }
        order = shuffle(clues.map(function (v, i) { return i }), rnd); pos = 0; kept = n * n
    }
    g.step = function (ms) {
        var end = Date.now() + ms
        if (!sol) start()
        while (pos < order.length) {
            if (Date.now() > end) return false
            var c = order[pos++]
            if (kept <= lv.keep * n * n) { pos = order.length; break }
            var old = clues[c]
            clues[c] = -1
            var r = solve(n, clues, 2, lv.guess, lv.guess ? 400 : 1)
            if (r.count === 1 && !r.aborted) kept--; else clues[c] = old
        }
        g.puzzle = { n: n, clues: clues, sol: sol }
        return true
    }
    return g
}

function generate(n, level, rnd) {
    var g = generator(n, level, rnd)
    while (!g.step(1000)) { /* keep going */ }
    return g.puzzle
}

// ── playing ──
// Marks edges that follow from the numbers and dots, for the "auto" options.
//   cells: cross the free sides of a number that already has all its lines (and of every 0)
//   dots:  cross free edges at a dot that already has two lines, or that would only have a dead end
function autoMark(n, clues, e, cells, dots) {
    var t = topo(n), out = e.slice(), changed = true, c, d, k, s
    while (changed) {
        changed = false
        if (cells) for (c = 0; c < n * n; c++) {
            if (clues[c] < 0) continue
            s = t.cellE[c]
            var l = 0
            for (k = 0; k < 4; k++) if (out[s[k]] === 1) l++
            if (l === clues[c]) for (k = 0; k < 4; k++) if (out[s[k]] === 0) { out[s[k]] = 2; changed = true }
        }
        if (dots) for (d = 0; d < t.nd; d++) {
            s = t.dotE[d]
            var dl = 0, du = 0
            for (k = 0; k < s.length; k++) { if (out[s[k]] === 1) dl++; else if (out[s[k]] === 0) du++ }
            if ((dl === 2 || (dl === 0 && du === 1)) && du > 0) for (k = 0; k < s.length; k++) if (out[s[k]] === 0) { out[s[k]] = 2; changed = true }
        }
    }
    return out
}

// Edges that disagree with the solution: a line that isn't in it, or a cross over one that is.
function mistakes(sol, e) {
    var out = []
    for (var i = 0; i < e.length; i++) if ((e[i] === 1 && !sol[i]) || (e[i] === 2 && sol[i])) out.push(i)
    return out
}

// A hint for the current marks. kind: "wrong" (edges to clear), "cell" / "dot" (a forced step: edges to set to value,
// ref is the cell or dot it comes from, why says which rule), "reveal" (one edge of the solution), "done".
function hint(n, clues, sol, e) {
    var t = topo(n), bad = mistakes(sol, e), c, d, k, s
    if (bad.length) return { kind: "wrong", edges: [bad[0]] }
    var open = false
    for (k = 0; k < t.E; k++) if (e[k] === 0) open = true
    if (!open) return { kind: "done", edges: [] }
    for (c = 0; c < n * n; c++) {
        if (clues[c] < 0) continue
        s = t.cellE[c]
        var l = 0, free = []
        for (k = 0; k < 4; k++) { if (e[s[k]] === 1) l++; else if (e[s[k]] === 0) free.push(s[k]) }
        if (free.length && l === clues[c]) return { kind: "cell", why: "full", value: 2, ref: c, edges: free }
        if (free.length && l + free.length === clues[c]) return { kind: "cell", why: "needs", value: 1, ref: c, edges: free }
    }
    for (d = 0; d < t.nd; d++) {
        s = t.dotE[d]
        var dl = 0, df = []
        for (k = 0; k < s.length; k++) { if (e[s[k]] === 1) dl++; else if (e[s[k]] === 0) df.push(s[k]) }
        if (dl === 2 && df.length) return { kind: "dot", why: "two", value: 2, ref: d, edges: df }
        if (dl === 1 && df.length === 1) return { kind: "dot", why: "end", value: 1, ref: d, edges: df }
        if (dl === 0 && df.length === 1) return { kind: "dot", why: "dead", value: 2, ref: d, edges: df }
    }
    // nothing simple is left: show an edge of the solution
    for (k = 0; k < t.E; k++) if (e[k] === 0) return { kind: "reveal", value: sol[k] ? 1 : 2, edges: [k] }
    return { kind: "done", edges: [] }
}

// ── pen and finger strokes ──
// pts are board coordinates (the top-left dot is 0,0), cs the cell size. Returns what the stroke means:
//   { kind: "tap", edge }      a tap near an edge: cycle it
//   { kind: "run", edges }     a drag along the grid lines: every edge it covers at least half of, in order
//   { kind: "clear", edge }    a pen scribble over an edge
//   { kind: "strike", edge }   a short pen stroke across an edge: mark it with a cross
//   { kind: "none" }
function nearestEdge(n, cs, x, y) {
    var t = topo(n), best = null
    if (x < -0.3 * cs || y < -0.3 * cs || x > n * cs + 0.3 * cs || y > n * cs + 0.3 * cs) return null
    var c = Math.max(0, Math.min(n - 1, Math.floor(x / cs))), r = Math.max(0, Math.min(n - 1, Math.floor(y / cs)))
    var s = t.cellE[r * n + c]
    for (var k = 0; k < 4; k++) {
        var i = s[k], a = t.ends[i][0], b = t.ends[i][1]
        var ax = (a % (n + 1)) * cs, ay = Math.floor(a / (n + 1)) * cs, bx = (b % (n + 1)) * cs, by = Math.floor(b / (n + 1)) * cs
        var along = ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / (cs * cs)
        var cl = Math.max(0, Math.min(1, along))
        var d = Math.hypot(x - (ax + cl * (bx - ax)), y - (ay + cl * (by - ay)))
        if (!best || d < best.d) best = { edge: i, d: d, along: along * cs }
    }
    return best
}

function pathLength(pts) {
    var len = 0
    for (var i = 1; i < pts.length; i++) len += Math.hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y)
    return len
}

// sharp direction reversals along the stroke, ignoring wobble smaller than step
function reversals(pts, step) {
    var rev = 0, last = null, ref = pts[0]
    for (var i = 1; i < pts.length; i++) {
        var dx = pts[i].x - ref.x, dy = pts[i].y - ref.y
        if (Math.hypot(dx, dy) < step) continue
        if (last && last.x * dx + last.y * dy < 0) rev++
        last = { x: dx, y: dy }; ref = pts[i]
    }
    return rev
}

function readStroke(n, cs, pts, pen) {
    if (!pts.length) return { kind: "none" }
    var len = pathLength(pts), near = 0.28 * cs, tapNear = 0.4 * cs, i, p
    var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9, mx = 0, my = 0
    for (i = 0; i < pts.length; i++) {
        p = pts[i]; x0 = Math.min(x0, p.x); y0 = Math.min(y0, p.y); x1 = Math.max(x1, p.x); y1 = Math.max(y1, p.y); mx += p.x / pts.length; my += p.y / pts.length
    }
    var diag = Math.hypot(x1 - x0, y1 - y0)
    if (len < 0.25 * cs) {
        var hit = nearestEdge(n, cs, mx, my)
        return hit && hit.d < tapNear ? { kind: "tap", edge: hit.edge } : { kind: "none" }
    }
    // fill in the gaps of a fast stroke so no edge is jumped over
    var dense = [pts[0]]
    for (i = 1; i < pts.length; i++) {
        var a = pts[i - 1], b = pts[i], m = Math.max(1, Math.ceil(Math.hypot(b.x - a.x, b.y - a.y) / (cs / 8)))
        for (var q = 1; q <= m; q++) dense.push({ x: a.x + (b.x - a.x) * q / m, y: a.y + (b.y - a.y) * q / m })
    }
    var seen = {}, order = []
    for (i = 0; i < dense.length; i++) {
        var h = nearestEdge(n, cs, dense[i].x, dense[i].y)
        if (!h || h.d > near) continue
        var s = seen[h.edge]
        if (!s) { s = seen[h.edge] = { lo: h.along, hi: h.along, n: 0 }; order.push(h.edge) }
        s.lo = Math.min(s.lo, h.along); s.hi = Math.max(s.hi, h.along); s.n++
    }
    if (pen && diag < 1.6 * cs && len > 3 * diag && reversals(pts, 0.08 * cs) >= 3) {
        var most = -1
        order.forEach(function (ed) { if (most < 0 || seen[ed].n > seen[most].n) most = ed })
        return most < 0 ? { kind: "none" } : { kind: "clear", edge: most }
    }
    var run = order.filter(function (ed) { return seen[ed].hi - seen[ed].lo >= 0.5 * cs })
    if (run.length) return { kind: "run", edges: run }
    if (!pen) {
        if (len < 0.6 * cs) { var tp = nearestEdge(n, cs, mx, my); return tp && tp.d < tapNear ? { kind: "tap", edge: tp.edge } : { kind: "none" } }
        return { kind: "none" }
    }
    if (len <= 1.3 * diag && len <= 1.2 * cs) {
        var sk = nearestEdge(n, cs, mx, my)
        if (sk && sk.d < near) return { kind: "strike", edge: sk.edge }
    }
    return { kind: "none" }
}

// ── saving ──
function encode(e) { return e.join("") }
function decode(s, len) {
    if (typeof s !== "string" || s.length !== len || /[^012]/.test(s)) return null
    return s.split("").map(Number)
}

// true when o is a saved game that is sound: the right sizes, numbers that fit the solution, a solution that is one loop
function validGame(o, sizes) {
    if (!o || sizes.indexOf(o.n) < 0 || !LEVELS[o.diff]) return false
    var t = topo(o.n)
    if (!Array.isArray(o.clues) || o.clues.length !== o.n * o.n || !Array.isArray(o.sol) || o.sol.length !== t.E) return false
    if (!o.clues.every(function (v) { return v === -1 || (v >= 0 && v <= 3 && Math.floor(v) === v) })) return false
    if (!o.sol.every(function (v) { return v === 0 || v === 1 })) return false
    if (!isSolved(o.n, o.clues, o.sol)) return false
    if (!decode(o.e, t.E)) return false
    return Array.isArray(o.hist) && o.hist.every(function (h) { return decode(h, t.E) })
}

if (typeof module !== "undefined") module.exports = { topo: topo, paths: paths, counts: counts, isSolved: isSolved, propagate: propagate, solve: solve,
    randomLoop: randomLoop, generator: generator, generate: generate, autoMark: autoMark, mistakes: mistakes, hint: hint,
    nearestEdge: nearestEdge, readStroke: readStroke, encode: encode, decode: decode, validGame: validGame, LEVELS: LEVELS }
