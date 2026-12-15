.pragma library
// Rectangles (Shikaku): cut the grid into rectangles so that each holds exactly one number, equal to its area.
// A rectangle is [r0, c0, r1, c1] (inclusive corners, r0 <= r1, c0 <= c1). clues[i] is the number in cell i, or 0.

var SIZES = [6, 8, 10]
var LEVELS = ["easy", "medium", "hard"]
// Largest rectangle the generator cuts, per level: bigger pieces make the numbers less forced.
var MAX_AREA = { easy: 6, medium: 9, hard: 14 }

function rect(r0, c0, r1, c1) { return [Math.min(r0, r1), Math.min(c0, c1), Math.max(r0, r1), Math.max(c0, c1)] }
function area(r) { return (r[2] - r[0] + 1) * (r[3] - r[1] + 1) }
function hasCell(r, row, col) { return row >= r[0] && row <= r[2] && col >= r[1] && col <= r[3] }
function overlap(a, b) { return a[0] <= b[2] && b[0] <= a[2] && a[1] <= b[3] && b[1] <= a[3] }
function same(a, b) { return a[0] === b[0] && a[1] === b[1] && a[2] === b[2] && a[3] === b[3] }
function cellsOf(n, r) {
    var o = []
    for (var y = r[0]; y <= r[2]; y++) for (var x = r[1]; x <= r[3]; x++) o.push(y * n + x)
    return o
}
// The numbers inside a rectangle, as [{ i, v }].
function cluesIn(n, clues, r) {
    var o = []
    for (var y = r[0]; y <= r[2]; y++) for (var x = r[1]; x <= r[3]; x++) if (clues[y * n + x]) o.push({ i: y * n + x, v: clues[y * n + x] })
    return o
}
// A finished rectangle holds exactly one number and has that area.
function isDone(n, clues, r) {
    var c = cluesIn(n, clues, r)
    return c.length === 1 && c[0].v === area(r)
}

// Every rectangle that could belong to the number at cell i: right area, contains the cell, no other number inside.
function candidatesFor(n, clues, i) {
    var v = clues[i], row = Math.floor(i / n), col = i % n, out = []
    for (var h = 1; h <= v && h <= n; h++) {
        if (v % h) continue
        var w = v / h
        if (w > n) continue
        for (var r0 = Math.max(0, row - h + 1); r0 <= Math.min(row, n - h); r0++) {
            for (var c0 = Math.max(0, col - w + 1); c0 <= Math.min(col, n - w); c0++) {
                var r = [r0, c0, r0 + h - 1, c0 + w - 1]
                if (cluesIn(n, clues, r).length === 1) out.push(r)
            }
        }
    }
    return out
}

// cands: { cell: [rect, ...] } for every numbered cell. Returns null when it is contradictory, else a reduced copy:
// a number with one rectangle left owns it (others lose what overlaps), and a cell only one rectangle can cover forces that rectangle.
function propagate(n, cands) {
    var keys = Object.keys(cands), cur = {}
    keys.forEach(function (k) { cur[k] = cands[k].slice() })
    var changed = true
    while (changed) {
        changed = false
        for (var a = 0; a < keys.length; a++) {
            var ka = keys[a]
            if (!cur[ka].length) return null
            if (cur[ka].length !== 1) continue
            var own = cur[ka][0]
            for (var b = 0; b < keys.length; b++) {
                if (b === a) continue
                var kb = keys[b], before = cur[kb].length
                cur[kb] = cur[kb].filter(function (r) { return !overlap(r, own) })
                if (cur[kb].length !== before) changed = true
            }
        }
        var cover = []
        for (var i = 0; i < n * n; i++) cover.push([])
        keys.forEach(function (k) { cur[k].forEach(function (r, ri) { cellsOf(n, r).forEach(function (c) { cover[c].push([k, ri]) }) }) })
        for (var c = 0; c < n * n; c++) {
            if (!cover[c].length) return null
            var firstKey = cover[c][0][0]
            var one = cover[c].every(function (e) { return e[0] === firstKey && e[1] === cover[c][0][1] })
            if (one && cur[firstKey].length > 1) { cur[firstKey] = [cur[firstKey][cover[c][0][1]]]; changed = true }
        }
    }
    return cur
}

function allCandidates(n, clues) {
    var c = {}
    for (var i = 0; i < n * n; i++) if (clues[i]) c[i] = candidatesFor(n, clues, i)
    return c
}

// Counts solutions up to limit (propagation plus guessing). Returns { count, first } where first is the rectangles of the first
// solution found, and { forced } says whether propagation alone solved it.
function solve(n, clues, limit) {
    var found = [], root = propagate(n, allCandidates(n, clues))
    function walk(cur) {
        if (found.length >= limit) return
        var best = null, keys = Object.keys(cur)
        for (var k = 0; k < keys.length; k++) if (cur[keys[k]].length > 1 && (best === null || cur[keys[k]].length < cur[best].length)) best = keys[k]
        if (best === null) { found.push(keys.map(function (q) { return cur[q][0] })); return }
        for (var j = 0; j < cur[best].length; j++) {
            var t = {}
            keys.forEach(function (q) { t[q] = cur[q] })
            t[best] = [cur[best][j]]
            var p = propagate(n, t)
            if (p) walk(p)
        }
    }
    if (root) walk(root)
    var forced = !!root && Object.keys(root).every(function (k) { return root[k].length === 1 })
    return { count: found.length, first: found[0] || null, forced: forced }
}

// Random cut of the whole grid into rectangles no bigger than maxArea.
function partition(n, maxArea, rand) {
    var out = []
    function cut(r) {
        var h = r[2] - r[0] + 1, w = r[3] - r[1] + 1, a = h * w
        if (a <= maxArea && (a === 1 || rand() < (a <= 3 ? 0.75 : 0.45))) { out.push(r); return }
        var horiz = h === 1 ? false : w === 1 ? true : rand() < h / (h + w)       // cut across the longer side more often
        if (horiz) { var y = r[0] + Math.floor(rand() * (h - 1)); cut([r[0], r[1], y, r[3]]); cut([y + 1, r[1], r[2], r[3]]) }
        else { var x = r[1] + Math.floor(rand() * (w - 1)); cut([r[0], r[1], r[2], x]); cut([r[0], x + 1, r[2], r[3]]) }
    }
    cut([0, 0, n - 1, n - 1])
    return out
}

// Makes a puzzle { n, clues, sol } with exactly one solution. easy: numbers force each other one by one;
// hard: needs a guess somewhere; medium: anything unique. Falls back to any unique puzzle if the level can't be hit in time
// (easy gets many more tries first, as its rules promise forced-only).
// generator() works in slices so the screen stays alive: call step(ms) until it returns true, then read puzzle.
function generator(n, level, rand) {
    rand = rand || Math.random
    var maxArea = MAX_AREA[level] || MAX_AREA.medium, fallback = null, tries = 0
    var maxTries = level === "easy" ? 3000 : 400, softAfter = level === "easy" ? 2000 : 60
    var g = { puzzle: null }
    function attempt() {
        var parts = partition(n, maxArea, rand)
        var ones = parts.filter(function (r) { return area(r) === 1 }).length
        if (ones > Math.ceil(n * n / 12)) return null
        for (var place = 0; place < 4; place++) {
            var clues = []
            for (var i = 0; i < n * n; i++) clues.push(0)
            parts.forEach(function (r) {
                var row = r[0] + Math.floor(rand() * (r[2] - r[0] + 1)), col = r[1] + Math.floor(rand() * (r[3] - r[1] + 1))
                clues[row * n + col] = area(r)
            })
            var s = solve(n, clues, 2)
            if (s.count !== 1) continue
            var p = { n: n, clues: clues, sol: parts }
            if (level === "medium" || (level === "easy" && s.forced) || (level === "hard" && !s.forced)) return p
            fallback = fallback || p
        }
        return null
    }
    g.step = function (ms) {
        var end = Date.now() + ms
        while (!g.puzzle) {
            if (Date.now() > end) return false
            var p = attempt()
            tries++
            if (!p && fallback && tries > softAfter) p = fallback
            if (!p && tries >= maxTries) p = fallback
            if (p) g.puzzle = p
        }
        return true
    }
    return g
}

function generate(n, level, rand) {
    for (;;) {
        var g = generator(n, level, rand)
        if (g.step(1e9)) return g.puzzle
    }
}

// Adds r, dropping every rectangle it overlaps.
function addRect(rects, r) { return rects.filter(function (o) { return !overlap(o, r) }).concat([r]) }
// The rectangle covering a cell, or -1.
function rectAt(rects, row, col) {
    for (var i = 0; i < rects.length; i++) if (hasCell(rects[i], row, col)) return i
    return -1
}

// Draws what the options ask for after a move: ones = every 1 gets its own cell; single = a number whose rectangle is the only
// one left (not overlapping what is drawn) gets it. Repeats while it finds more.
function autoFill(n, clues, rects, ones, single) {
    var cur = rects.slice(), again = true
    while (again) {
        again = false
        for (var i = 0; i < n * n; i++) {
            if (!clues[i] || rectAt(cur, Math.floor(i / n), i % n) >= 0) continue
            var list = candidatesFor(n, clues, i).filter(function (r) { return !cur.some(function (o) { return overlap(o, r) }) })
            if (list.length === 1 && ((ones && clues[i] === 1) || single)) { cur.push(list[0]); again = true }
        }
    }
    return cur
}

function isSolved(n, clues, rects) {
    var covered = 0
    for (var i = 0; i < rects.length; i++) { if (!isDone(n, clues, rects[i])) return false; covered += area(rects[i]) }
    return covered === n * n
}

// Which drawn rectangles are not part of the solution.
function wrongOnes(rects, sol) {
    return rects.map(function (r) { return !sol.some(function (s) { return same(s, r) }) })
}

// A hint for the position. { kind: "wrong", rect } a drawn rectangle that is not in the solution;
// { kind: "forced", rect } a number with only one rectangle left; { kind: "reveal", rect } one rectangle of the solution; { kind: "none" } when done.
function hint(n, clues, rects, sol) {
    var bad = wrongOnes(rects, sol)
    for (var i = 0; i < rects.length; i++) if (bad[i]) return { kind: "wrong", rect: rects[i] }
    var open = sol.filter(function (s) { return !rects.some(function (r) { return same(r, s) }) })
    if (!open.length) return { kind: "none" }
    var red = propagate(n, allCandidates(n, clues))
    if (red) for (var k = 0; k < open.length; k++) {
        for (var cell in red) if (red[cell].length === 1 && same(red[cell][0], open[k])) return { kind: "forced", rect: open[k] }
    }
    return { kind: "reveal", rect: open[0] }
}

// Saved game check: sizes and shapes only, plus that the saved solution really solves the clues.
function valid(o) {
    var n = o.n
    if (SIZES.indexOf(n) < 0 || LEVELS.indexOf(o.level) < 0) return false
    if (!Array.isArray(o.clues) || o.clues.length !== n * n || !Array.isArray(o.sol) || !Array.isArray(o.rects)) return false
    function okRect(r) {
        return Array.isArray(r) && r.length === 4 && r.every(function (v) { return typeof v === "number" && Math.floor(v) === v && v >= 0 && v < n }) && r[0] <= r[2] && r[1] <= r[3]
    }
    if (!o.clues.every(function (v) { return typeof v === "number" && Math.floor(v) === v && v >= 0 && v <= n * n })) return false
    if (!o.sol.every(okRect) || !o.rects.every(okRect)) return false
    if (o.hist !== undefined && (!Array.isArray(o.hist) || o.hist.length > 200 || !o.hist.every(function (h) { return Array.isArray(h) && h.every(okRect) }))) return false
    for (var i = 0; i < o.rects.length; i++) for (var j = i + 1; j < o.rects.length; j++) if (overlap(o.rects[i], o.rects[j])) return false
    return isSolved(n, o.clues, o.sol)
}

if (typeof module !== "undefined") module.exports = { SIZES: SIZES, LEVELS: LEVELS, rect: rect, area: area, overlap: overlap, same: same, cellsOf: cellsOf, cluesIn: cluesIn,
    isDone: isDone, candidatesFor: candidatesFor, propagate: propagate, allCandidates: allCandidates, solve: solve, partition: partition, generator: generator, generate: generate,
    addRect: addRect, rectAt: rectAt, autoFill: autoFill, isSolved: isSolved, wrongOnes: wrongOnes, hint: hint, valid: valid }
