.pragma library
// Sudoku variants: Jigsaw, Kropki, Arrow, Diagonal and Even-Odd. Pure: no Qt, no root.
// A puzzle spec: { variant, reg: region id (0-8) of each cell, diag: both long diagonals count as a unit,
//   dots: [[cellA, cellB, kind]] (kind 1 white = consecutive, 2 black = one is double the other),
//   allDots: every pair of neighbours without a dot is known to be neither, arrows: [{ b: bulb cell, p: [cells] }],
//   even: [cells that must hold an even digit] }. Cells are 0..80 (row * 9 + col), digits 1..9.
// A "domain" is a bitmask with bit v set while digit v is still possible in a cell.

var VARIANTS = ["jigsaw", "kropki", "arrow", "diagonal", "evenodd"]
var LEVELS = ["easy", "medium", "hard"]
var ALL = 0x3fe                      // digits 1..9
var EVEN = 0x154                     // digits 2, 4, 6, 8
var NONE = 3                         // the "no dot" relation, next to kind 1 white and 2 black
// Digits left at most, by variant and level (easy, medium, hard): removal stops at this many. 0 = as few as stay unique.
var TARGET = { jigsaw: [40, 32, 0], kropki: [14, 6, 0], arrow: [34, 26, 0], diagonal: [34, 26, 0], evenodd: [32, 24, 0] }

var POP = new Uint8Array(1024), MINV = new Uint8Array(1024), MAXV = new Uint8Array(1024)
var RNG = new Uint16Array(100)       // RNG[lo * 10 + hi]: digits lo..hi
var KT = [null, new Uint16Array(10), new Uint16Array(10), new Uint16Array(10)]   // KT[kind][v]: the digits a neighbour may hold
var SUPP = [null, new Uint16Array(1024), new Uint16Array(1024), new Uint16Array(1024)]   // SUPP[kind][mask]: digits supported by any in mask
;(function () {
    var m, v, w, k
    for (m = 0; m < 1024; m++) {
        if (m & 1) continue                              // bit 0 is never used
        var lo = 0, hi = 0, n = 0
        for (v = 1; v <= 9; v++) if (m & (1 << v)) { if (!lo) lo = v; hi = v; n++ }
        POP[m] = n; MINV[m] = lo; MAXV[m] = hi
    }
    for (var a = 1; a <= 9; a++) for (var b = a; b <= 9; b++) {
        var mk = 0
        for (v = a; v <= b; v++) mk |= 1 << v
        RNG[a * 10 + b] = mk
    }
    for (v = 1; v <= 9; v++) for (w = 1; w <= 9; w++) {
        if (w === v) continue
        var white = Math.abs(v - w) === 1, black = !white && (v === 2 * w || w === 2 * v)
        if (white) KT[1][v] |= 1 << w
        else if (black) KT[2][v] |= 1 << w
        else KT[3][v] |= 1 << w
    }
    for (k = 1; k <= 3; k++) for (m = 0; m < 1024; m++) for (v = 1; v <= 9; v++) if (m & (1 << v)) SUPP[k][m] |= KT[k][v]
})()

function rangeMask(lo, hi) {
    if (lo < 1) lo = 1
    if (hi > 9) hi = 9
    return lo > hi ? 0 : RNG[lo * 10 + hi]
}
function shuffle(a, rnd) {
    for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)), x = a[i]; a[i] = a[j]; a[j] = x }
    return a
}
function range(n) { var a = []; for (var i = 0; i < n; i++) a.push(i); return a }
function boxes() { var a = []; for (var i = 0; i < 81; i++) a.push(Math.floor(i / 27) * 3 + Math.floor((i % 9) / 3)); return a }

// ── compiling a spec into the tables the solver uses ──
// Units: rows 0-8, columns 9-17, regions 18-26, then the diagonals.
function compile(spec) {
    var units = [], r, c, i, j, k
    for (r = 0; r < 9; r++) { var row = []; for (c = 0; c < 9; c++) row.push(r * 9 + c); units.push(row) }
    for (c = 0; c < 9; c++) { var col = []; for (r = 0; r < 9; r++) col.push(r * 9 + c); units.push(col) }
    for (k = 0; k < 9; k++) { var rg = []; for (i = 0; i < 81; i++) if (spec.reg[i] === k) rg.push(i); units.push(rg) }
    if (spec.diag) {
        var d1 = [], d2 = []
        for (i = 0; i < 9; i++) { d1.push(i * 10); d2.push(i * 8 + 8) }
        units.push(d1, d2)
    }
    var mark = new Uint8Array(81 * 81), peers = []
    units.forEach(function (u) { u.forEach(function (a) { u.forEach(function (b) { if (a !== b) mark[a * 81 + b] = 1 }) }) })
    for (i = 0; i < 81; i++) { var pl = []; for (j = 0; j < 81; j++) if (mark[i * 81 + j]) pl.push(j); peers.push(pl) }
    var kro = [], dotted = {}
    ;(spec.dots || []).forEach(function (d) { kro.push({ a: d[0], b: d[1], k: d[2] }); dotted[d[0] * 81 + d[1]] = 1 })
    if (spec.allDots) {
        for (i = 0; i < 81; i++) {
            if (i % 9 < 8 && !dotted[i * 81 + i + 1]) kro.push({ a: i, b: i + 1, k: NONE })
            if (i < 72 && !dotted[i * 81 + i + 9]) kro.push({ a: i, b: i + 9, k: NONE })
        }
    }
    var init = new Uint16Array(81)
    for (i = 0; i < 81; i++) init[i] = ALL
    ;(spec.even || []).forEach(function (e) { init[e] = ALL & EVEN })
    return { spec: spec, units: units, peers: peers, kro: kro, arrows: spec.arrows || [], init: init }
}

// ── solver ──
var applied = new Uint8Array(81)
// Narrows the domains (in place) with singles, hidden singles and the variant's rules until nothing changes.
// Returns false when some cell or digit has nowhere to go.
function propagate(c, dom) {
    applied.fill(0)
    var units = c.units, peers = c.peers, kro = c.kro, arrows = c.arrows, i, k, m
    for (;;) {
        var changed = false
        for (i = 0; i < 81; i++) {
            m = dom[i]
            if (m === 0) return false
            if (!applied[i] && (m & (m - 1)) === 0) {
                applied[i] = 1
                var pl = peers[i]
                for (k = 0; k < pl.length; k++) {
                    var p = pl[k]
                    if (dom[p] & m) { dom[p] &= ~m; if (dom[p] === 0) return false; changed = true }
                }
            }
        }
        for (var u = 0; u < units.length; u++) {
            var cells = units[u], once = 0, twice = 0
            for (k = 0; k < 9; k++) { var d = dom[cells[k]]; twice |= once & d; once |= d }
            if (once !== ALL) return false
            var uniq = once & ~twice
            if (uniq) for (k = 0; k < 9; k++) {
                var cell = cells[k], d2 = dom[cell] & uniq
                if (d2 && d2 !== dom[cell]) {
                    if (d2 & (d2 - 1)) return false          // two digits that can only go here
                    dom[cell] = d2; changed = true
                }
            }
        }
        for (k = 0; k < kro.length; k++) {
            var q = kro[k], S = SUPP[q.k], na = dom[q.a] & S[dom[q.b]], nb = dom[q.b] & S[dom[q.a]]
            if (na !== dom[q.a] || nb !== dom[q.b]) {
                if (!na || !nb) return false
                dom[q.a] = na; dom[q.b] = nb; changed = true
            }
        }
        for (k = 0; k < arrows.length; k++) {
            var ar = arrows[k], pa = ar.p, smin = 0, smax = 0, j
            for (j = 0; j < pa.length; j++) { smin += MINV[dom[pa[j]]]; smax += MAXV[dom[pa[j]]] }
            var bm = dom[ar.b], nbm = bm & rangeMask(smin, smax)
            if (!nbm) return false
            if (nbm !== bm) { dom[ar.b] = nbm; changed = true }
            var bmin = MINV[nbm], bmax = MAXV[nbm]
            for (j = 0; j < pa.length; j++) {
                var dj = dom[pa[j]], mn = MINV[dj], mx = MAXV[dj]
                var nm = dj & rangeMask(bmin - (smax - mx), bmax - (smin - mn))
                if (!nm) return false
                if (nm !== dj) { dom[pa[j]] = nm; changed = true }
            }
        }
        if (!changed) return true
    }
}

// Counts solutions of the domains dom (copied before use by the callers), up to limit. ctl: { rand, maxNodes, deadline,
// nodes, sol, aborted }: the first solution found goes in ctl.sol; ctl.aborted is set when the node budget or the
// deadline (a Date.now() time) ran out, and the count then isn't final.
function search(c, dom, limit, ctl) {
    ctl.nodes++
    if ((ctl.maxNodes && ctl.nodes > ctl.maxNodes) || (ctl.deadline && (ctl.nodes & 15) === 0 && Date.now() > ctl.deadline)) { ctl.aborted = true; return 0 }
    if (!propagate(c, dom)) return 0
    var best = -1, bn = 10, i
    for (i = 0; i < 81; i++) {
        var n = POP[dom[i]]
        if (n > 1 && n < bn) { bn = n; best = i; if (n === 2) break }
    }
    if (best < 0) {
        if (!ctl.sol) { ctl.sol = []; for (i = 0; i < 81; i++) ctl.sol.push(MINV[dom[i]]) }
        return 1
    }
    var vals = [], total = 0, v
    for (v = 1; v <= 9; v++) if (dom[best] & (1 << v)) vals.push(v)
    if (ctl.rand) shuffle(vals, ctl.rand)
    for (var j = 0; j < vals.length && total < limit && !ctl.aborted; j++) {
        var t = dom.slice()
        t[best] = 1 << vals[j]
        total += search(c, t, limit - total, ctl)
    }
    return total
}

// Domains for a grid where 0 means empty.
function domains(c, grid) {
    var dom = c.init.slice()
    for (var i = 0; i < 81; i++) if (grid[i]) dom[i] = 1 << grid[i]
    return dom
}
function newCtl(extra) {
    var ctl = { nodes: 0, aborted: false, sol: null, rand: null, maxNodes: 0, deadline: 0, probes: 0 }
    for (var k in extra) ctl[k] = extra[k]
    return ctl
}
// How many solutions a grid has, up to limit (20000 nodes at most; more reports -1).
function countSolutions(c, grid, limit) {
    var ctl = newCtl({ maxNodes: 20000 }), n = search(c, domains(c, grid), limit, ctl)
    return ctl.aborted ? -1 : n
}

// Solves with deductions only, and optionally one level of "what if": try each remaining digit of a cell and drop it when
// that breaks a rule. depth 0: singles and the variant's rules. depth 1: also one "what if". Returns 1 when the grid is
// completely solved, 0 when stuck, -1 when the deadline ran out (ctl.aborted), -2 when the grid has no solution.
function logic(c, dom, depth, ctl) {
    if (!propagate(c, dom)) return -2
    for (;;) {
        var i, open = false
        for (i = 0; i < 81; i++) if (POP[dom[i]] > 1) { open = true; break }
        if (!open) return 1
        if (depth < 1) return 0
        var progress = false
        for (i = 0; i < 81; i++) {
            var m = dom[i]
            if (POP[m] < 2) continue
            for (var v = 1; v <= 9; v++) {
                if (!(m & (1 << v))) continue
                if (ctl && ctl.deadline && (++ctl.probes & 3) === 0 && Date.now() > ctl.deadline) { ctl.aborted = true; return -1 }
                var t = dom.slice()
                t[i] = 1 << v
                if (!propagate(c, t)) { dom[i] &= ~(1 << v); progress = true }
            }
            if (dom[i] === 0) return -2
        }
        if (!progress) return 0
        if (!propagate(c, dom)) return -2
    }
}

// ── making a puzzle ──
// Nine connected regions of nine cells, grown from one seed in each row. Every growth step must leave each pocket of
// free cells next to regions that still have room for it. Returns null when 40 tries all got stuck (ask again).
function sidesOf(i) {
    var r = Math.floor(i / 9), c = i % 9, out = []
    if (r > 0) out.push(i - 9)
    if (r < 8) out.push(i + 9)
    if (c > 0) out.push(i - 1)
    if (c < 8) out.push(i + 1)
    return out
}
function pocketsFit(reg, size) {
    var seen = new Uint8Array(81)
    for (var i = 0; i < 81; i++) {
        if (reg[i] >= 0 || seen[i]) continue
        var stack = [i], n = 0, room = 0, touched = {}
        seen[i] = 1
        while (stack.length) {
            var x = stack.pop(), nb = sidesOf(x)
            n++
            for (var k = 0; k < nb.length; k++) {
                var y = nb[k]
                if (reg[y] < 0) { if (!seen[y]) { seen[y] = 1; stack.push(y) } }
                else if (!touched[reg[y]]) { touched[reg[y]] = 1; room += 9 - size[reg[y]] }
            }
        }
        if (room < n) return false
    }
    return true
}
function jigsawRegions(rnd) {
    for (var attempt = 0; attempt < 40; attempt++) {
        var reg = [], size = [], k, i
        for (i = 0; i < 81; i++) reg.push(-1)
        for (k = 0; k < 9; k++) { reg[k * 9 + Math.floor(rnd() * 9)] = k; size.push(1) }
        var left = 72, stuck = false
        while (left > 0 && !stuck) {
            var order = shuffle(range(9), rnd).sort(function (a, b) { return size[a] - size[b] }), grown = false
            for (var oi = 0; oi < 9 && !grown; oi++) {
                k = order[oi]
                if (size[k] >= 9) continue
                var seenCell = {}, list = []
                for (i = 0; i < 81; i++) if (reg[i] === k) sidesOf(i).forEach(function (j) { if (reg[j] < 0 && !seenCell[j]) { seenCell[j] = 1; list.push(j) } })
                shuffle(list, rnd)
                if (rnd() < 0.7) {                      // prefer a cell with few free neighbours: it would soon be cut off
                    var free = function (j) { return sidesOf(j).filter(function (q) { return reg[q] < 0 }).length }
                    list.sort(function (a, b) { return free(a) - free(b) })
                }
                for (var li = 0; li < list.length && !grown; li++) {
                    reg[list[li]] = k; size[k]++
                    if (pocketsFit(reg, size)) { grown = true; left-- } else { reg[list[li]] = -1; size[k]-- }
                }
            }
            if (!grown) stuck = true
        }
        if (stuck) continue
        var flat = false                                // no region may be a single row or column
        for (k = 0; k < 9; k++) {
            var rows = {}, cols = {}
            for (i = 0; i < 81; i++) if (reg[i] === k) { rows[Math.floor(i / 9)] = 1; cols[i % 9] = 1 }
            if (Object.keys(rows).length === 1 || Object.keys(cols).length === 1) flat = true
        }
        if (!flat) return reg
    }
    return null
}

function neighbours8(i) {
    var r = Math.floor(i / 9), c = i % 9, out = []
    for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) {
        var rr = r + dr, cc = c + dc
        if ((dr || dc) && rr >= 0 && rr < 9 && cc >= 0 && cc < 9) out.push(rr * 9 + cc)
    }
    return out
}
// every pair of neighbouring cells with consecutive digits (white) or one double the other (black)
function makeDots(sol, all, rnd) {
    var dots = []
    for (var i = 0; i < 81; i++) {
        var pairs = []
        if (i % 9 < 8) pairs.push(i + 1)
        if (i < 72) pairs.push(i + 9)
        pairs.forEach(function (j) {
            var a = sol[i], b = sol[j], k = Math.abs(a - b) === 1 ? 1 : (a === 2 * b || b === 2 * a) ? 2 : 0
            if (k && (all || rnd() < 0.55)) dots.push([i, j, k])
        })
    }
    return dots
}
// up to 11 arrows that don't share cells: a bulb whose digit equals the sum along 2-4 cells that touch in a line
function makeArrows(sol, rnd) {
    var used = new Uint8Array(81), out = [], steps = {}
    // a diagonal step a-b: the other diagonal of its 2x2 block (r(a),c(b)) - (r(b),c(a)) must not be a step already (no X)
    function diagKey(a, b) { return Math.min(a, b) * 81 + Math.max(a, b) }
    function otherDiag(a, b) {
        var ra = Math.floor(a / 9), rb = Math.floor(b / 9), ca = a % 9, cb = b % 9
        return diagKey(ra * 9 + cb, rb * 9 + ca)
    }
    function isDiag(a, b) { return Math.floor(a / 9) !== Math.floor(b / 9) && a % 9 !== b % 9 }
    shuffle(range(81), rnd).forEach(function (b) {
        if (out.length >= 11 || used[b] || sol[b] < 3) return
        for (var attempt = 0; attempt < 30; attempt++) {
            var path = [], cur = b, sum = 0, len = 2 + Math.floor(rnd() * 3), mine = {}
            while (path.length < len) {
                var from = cur
                var opts = neighbours8(cur).filter(function (j) {
                    return !used[j] && j !== b && path.indexOf(j) < 0 && !(isDiag(from, j) && (steps[otherDiag(from, j)] || mine[otherDiag(from, j)]))
                })
                if (!opts.length) break
                var ahead = path.length ? opts.filter(function (j) { return j - cur === cur - (path.length > 1 ? path[path.length - 2] : b) }) : []
                cur = ahead.length && rnd() < 0.7 ? ahead[0] : opts[Math.floor(rnd() * opts.length)]       // lines mostly run straight on
                if (isDiag(from, cur)) mine[diagKey(from, cur)] = 1
                path.push(cur); sum += sol[cur]
                if (sum >= sol[b]) break
            }
            if (path.length >= 2 && sum === sol[b]) {
                used[b] = 1; path.forEach(function (j) { used[j] = 1 })
                for (var k in mine) steps[k] = 1
                out.push({ b: b, p: path })
                return
            }
        }
    })
    return out
}
function makeEven(sol, rnd) {
    var out = []
    for (var i = 0; i < 81; i++) if (sol[i] % 2 === 0 && rnd() < 0.7) out.push(i)
    return out
}

// A puzzle made in slices (so the screen stays alive): call step(ms) until it returns true, then read puzzle =
// { spec, sol, puz } (puz: the given digits, 0 elsewhere). opts.allDots: Kropki shows every dot (default true).
// Clues are taken away in random order while the puzzle still has one solution that is found by
// easy: singles and the variant's rules, medium: also one "what if", hard: any search.
function generator(variant, level, opts, rnd) {
    rnd = rnd || Math.random; opts = opts || {}
    var lv = Math.max(0, LEVELS.indexOf(level)), target = TARGET[variant][lv]
    var spec = { variant: variant, reg: boxes(), diag: variant === "diagonal", dots: [], allDots: false, arrows: [], even: [] }
    var g = { puzzle: null }, phase = 0, c, sol, puz, order, pos, givens, fails = 0, tries = 0, simple = true
    function regrid() { spec.dots = []; spec.allDots = false; spec.arrows = []; spec.even = []; c = compile(spec); phase = 1 }     // a new full grid: forget the old clues
    g.step = function (ms) {
        var end = Date.now() + ms, fresh = true
        for (;;) {
            if (phase === 0) {
                var reg = variant === "jigsaw" ? jigsawRegions(rnd) : boxes()
                if (reg) { spec.reg = reg; c = compile(spec); phase = 1 }
            } else if (phase === 1) {                                  // a full grid
                var ctl = newCtl({ rand: rnd, maxNodes: 3000, deadline: end })
                search(c, c.init.slice(), 1, ctl)
                if (ctl.sol) { sol = ctl.sol; phase = 2 }
                else if (++fails > 8 && variant === "jigsaw") { fails = 0; phase = 0 }
            } else if (phase === 2) {                                  // the variant's clues, taken from the grid
                if (variant === "kropki") { spec.allDots = opts.allDots !== false; spec.dots = makeDots(sol, spec.allDots, rnd) }
                else if (variant === "arrow") spec.arrows = makeArrows(sol, rnd)
                else if (variant === "evenodd") spec.even = makeEven(sol, rnd)
                if (variant === "arrow" && spec.arrows.length < 6) regrid()
                else { c = compile(spec); phase = 3; tries = 0; simple = true; puz = null }
            } else {
                if (!puz) { puz = sol.slice(); givens = 81; order = shuffle(range(81), rnd); pos = 0; simple = true }
                // easy: stop at the target. medium and hard: also go on until the singles alone no longer solve it
                var finished = pos >= 81 || (lv === 0 ? givens <= target : lv === 1 ? givens <= target && !simple : false)
                if (finished) {
                    if (lv === 0 || !simple || ++tries > 12) { g.puzzle = { spec: spec, sol: sol, puz: puz }; return true }
                    puz = null                                       // too easy for this level: another order, and every third time another grid
                    if (tries % 3 === 0) regrid()
                    continue
                }
                var cell = order[pos], keep = puz[cell]
                puz[cell] = 0
                var cx = newCtl({ deadline: end, maxNodes: 4000 }), dom = domains(c, puz)
                var ok = lv === 0 ? logic(c, dom, 0, cx) === 1 : logic(c, dom, 1, cx) === 1       // medium and hard: at most one level of what-if
                if (cx.aborted && !fresh) { puz[cell] = keep; return false }   // out of time for this one: try it again next slice
                if (ok && !cx.aborted) { givens--; if (lv > 0) simple = logic(c, domains(c, puz), 0, null) === 1 } else puz[cell] = keep
                pos++
                fresh = false
            }
            if (Date.now() >= end) return false
        }
    }
    return g
}
function generate(variant, level, opts, rnd) {
    var g = generator(variant, level, opts, rnd)
    while (!g.step(1000)) { /* keep going */ }
    return g.puzzle
}

// ── playing ──
function solved(val, sol) { if (val.length !== 81) return false; for (var i = 0; i < 81; i++) if (val[i] !== sol[i]) return false; return true }

// Digits that can still go in each empty cell (0 for filled cells), from what the cell sees and the grey squares.
function candidates(c, val) {
    var out = []
    for (var i = 0; i < 81; i++) {
        if (val[i]) { out.push(0); continue }
        var m = c.init[i], pl = c.peers[i]
        for (var k = 0; k < pl.length; k++) if (val[pl[k]]) m &= ~(1 << val[pl[k]])
        out.push(m)
    }
    return out
}
// Pencil notes (one bitmask per cell, bit v = candidate v): placing v in cell i drops v from every cell that sees i.
function dropNotes(c, notes, i, v) {
    var a = notes.slice(), pl = c.peers[i]
    a[i] = 0
    for (var k = 0; k < pl.length; k++) a[pl[k]] &= ~(1 << v)
    return a
}

function unitName(c, u) {
    // t: "row"
    // t: "column"
    // t: "box"
    // t: "shape"
    // t: "diagonal"
    return u < 9 ? "row" : u < 18 ? "column" : u < 27 ? (c.spec.variant === "jigsaw" ? "shape" : "box") : "diagonal"
}
var CLUE_NAME = { jigsaw: "shapes", kropki: "dots", arrow: "arrows", diagonal: "diagonals", evenodd: "grey squares" }
// One step to help with: { cells, text, args, kind }. text is a root.t key; string args are words to translate too.
function hint(c, val, sol, sel) {
    var i, w = -1, empty = []
    for (i = 0; i < 81; i++) {
        if (val[i] && val[i] !== sol[i] && (w < 0 || i === sel)) w = i
        if (!val[i]) empty.push(i)
    }
    // t: "This %1 is wrong. Clear it and try again"
    if (w >= 0) return { cells: [w], text: "This %1 is wrong. Clear it and try again", args: [val[w]], kind: "wrong" }
    // t: "No hint: nothing is left to fill"
    if (!empty.length) return { cells: [], text: "No hint: nothing is left to fill", args: [], kind: "none" }
    var list = empty.slice()
    if (sel >= 0 && !val[sel]) list = [sel].concat(empty.filter(function (j) { return j !== sel }))
    var cand = candidates(c, val), k, u, d
    // t: "Only %1 fits here: the rest are taken by the squares it sees"
    for (k = 0; k < list.length; k++) if (POP[cand[list[k]]] === 1) return { cells: [list[k]], text: "Only %1 fits here: the rest are taken by the squares it sees", args: [MINV[cand[list[k]]]], kind: "single" }
    // t: "Only this square in its %1 can be %2: the others are blocked"
    for (u = 0; u < c.units.length; u++) {
        var cells = c.units[u]
        for (d = 1; d <= 9; d++) {
            var spots = [], placed = false
            for (k = 0; k < 9; k++) { if (val[cells[k]] === d) placed = true; else if (cand[cells[k]] & (1 << d)) spots.push(cells[k]) }
            if (!placed && spots.length === 1) return { cells: spots, text: "Only this square in its %1 can be %2: the others are blocked", args: [unitName(c, u), d], kind: "hidden" }
        }
    }
    var dom = c.init.slice()
    for (i = 0; i < 81; i++) dom[i] = val[i] ? 1 << val[i] : cand[i]
    // t: "The %1 narrow this square down to %2"
    // t: "Any other digit here breaks a rule further on, so this square is %1"
    // t: "shapes"
    // t: "dots"
    // t: "arrows"
    // t: "diagonals"
    // t: "grey squares"
    if (propagate(c, dom)) {
        for (k = 0; k < list.length; k++) if (POP[dom[list[k]]] === 1) return { cells: [list[k]], text: "The %1 narrow this square down to %2", args: [CLUE_NAME[c.spec.variant], MINV[dom[list[k]]]], kind: "rule" }
        for (k = 0; k < list.length; k++) {
            var m = dom[list[k]], left = m
            for (d = 1; d <= 9; d++) {
                if (!(m & (1 << d))) continue
                var t = dom.slice()
                t[list[k]] = 1 << d
                if (!propagate(c, t)) left &= ~(1 << d)
            }
            if (POP[left] === 1) return { cells: [list[k]], text: "Any other digit here breaks a rule further on, so this square is %1", args: [MINV[left]], kind: "lookahead" }
        }
    }
    // t: "Reveal: this square is %1"
    return { cells: [list[0]], text: "Reveal: this square is %1", args: [sol[list[0]]], kind: "reveal" }
}

// Which cells hold a digit that breaks a rule the player can see: a repeat in a row, column, region or diagonal, a wrong Kropki
// dot, an arrow whose digits add up to more than its circle (or all filled in and not equal), an odd digit in a grey square.
// Returns an array of 81 booleans (true = involved in a break); the given cells are never marked.
function broken(c, val, puz) {
    var bad = new Array(81).fill(false), i, k, j
    function mark(a) { if (!(puz && puz[a])) bad[a] = true }
    for (i = 0; i < 81; i++) {
        if (!val[i]) continue
        if (!(c.init[i] & (1 << val[i]))) mark(i)
        var pl = c.peers[i]
        for (k = 0; k < pl.length; k++) if (val[pl[k]] === val[i]) { mark(i); mark(pl[k]) }
    }
    for (k = 0; k < c.kro.length; k++) {
        var q = c.kro[k]
        if (val[q.a] && val[q.b] && !(KT[q.k][val[q.a]] & (1 << val[q.b]))) { mark(q.a); mark(q.b) }
    }
    for (k = 0; k < c.arrows.length; k++) {
        var ar = c.arrows[k], sum = 0, full = !!val[ar.b]
        for (j = 0; j < ar.p.length; j++) { if (val[ar.p[j]]) sum += val[ar.p[j]]; else full = false }
        if ((val[ar.b] && sum > val[ar.b]) || (full && sum !== val[ar.b])) { mark(ar.b); ar.p.forEach(mark) }
    }
    return bad
}

// ── drawing the arrows ──
// Line pieces ({ x, y, len, ang in degrees }) for an arrow on a grid of cell-sized squares starting at (ox, oy):
// the line starts outside the bulb's circle (radius rad), runs through the path cells and ends in a head.
function arrowShape(ar, cell, ox, oy, rad) {
    var pts = [ar.b].concat(ar.p).map(function (i) { return { x: ox + (i % 9) * cell + cell / 2, y: oy + Math.floor(i / 9) * cell + cell / 2 } })
    var segs = [], k, n = pts.length - 1
    for (k = 0; k < n; k++) {
        var a = pts[k], b = pts[k + 1], dx = b.x - a.x, dy = b.y - a.y, len = Math.hypot(dx, dy), ux = dx / len, uy = dy / len
        var from = k === 0 ? rad : 0, over = k === n - 1 ? 4 : 0         // the last piece runs a little past the last square: that is the tip
        segs.push({ x: a.x + ux * from, y: a.y + uy * from, len: len - from + over, ang: Math.atan2(dy, dx) * 180 / Math.PI })
    }
    var last = segs[segs.length - 1], ra = last.ang * Math.PI / 180
    var tip = { x: last.x + Math.cos(ra) * last.len, y: last.y + Math.sin(ra) * last.len }
    ;[145, -145].forEach(function (turn) { segs.push({ x: tip.x, y: tip.y, len: 16, ang: last.ang + turn }) })
    return { bulb: pts[0], tip: tip, segs: segs }
}

// The thick lines between regions (and round the grid) as rectangles { x, y, w, h } for a grid of cell-sized squares at (ox, oy).
function regionEdges(reg, cell, ox, oy, thick) {
    var out = [], h = thick / 2
    for (var i = 0; i < 81; i++) {
        var r = Math.floor(i / 9), c = i % 9, x = ox + c * cell, y = oy + r * cell
        if (r === 0 || reg[i - 9] !== reg[i]) out.push({ x: x - h, y: y - h, w: cell + thick, h: thick })
        if (r === 8) out.push({ x: x - h, y: y + cell - h, w: cell + thick, h: thick })
        if (c === 0 || reg[i - 1] !== reg[i]) out.push({ x: x - h, y: y - h, w: thick, h: cell + thick })
        if (c === 8) out.push({ x: x + cell - h, y: y - h, w: thick, h: cell + thick })
    }
    return out
}

// ── saved games ──
function adjacent(a, b) { return Math.abs(a - b) === 9 || (Math.abs(a - b) === 1 && Math.floor(a / 9) === Math.floor(b / 9)) }
function isCell(v) { return typeof v === "number" && Math.floor(v) === v && v >= 0 && v <= 80 }
function digits(a, lo) { return Array.isArray(a) && a.length === 81 && a.every(function (v) { return typeof v === "number" && Math.floor(v) === v && v >= lo && v <= 9 }) }
function specOk(s) {
    if (!s || VARIANTS.indexOf(s.variant) < 0 || !Array.isArray(s.reg) || s.reg.length !== 81) return false
    var n = [0, 0, 0, 0, 0, 0, 0, 0, 0]
    for (var i = 0; i < 81; i++) { if (!(s.reg[i] >= 0 && s.reg[i] <= 8) || Math.floor(s.reg[i]) !== s.reg[i]) return false; n[s.reg[i]]++ }
    if (n.some(function (x) { return x !== 9 })) return false
    if (!Array.isArray(s.dots) || !s.dots.every(function (d) { return Array.isArray(d) && d.length === 3 && isCell(d[0]) && isCell(d[1]) && d[0] < d[1] && adjacent(d[0], d[1]) && (d[2] === 1 || d[2] === 2) })) return false
    if (!Array.isArray(s.arrows) || !s.arrows.every(function (a) { return a && isCell(a.b) && Array.isArray(a.p) && a.p.length >= 2 && a.p.length <= 4 && a.p.every(isCell) })) return false
    return Array.isArray(s.even) && s.even.every(isCell)
}
// whether a full grid obeys every rule of the compiled spec
function consistent(c, grid) {
    var i, k
    if (!grid.every(function (v) { return v >= 1 && v <= 9 })) return false
    for (i = 0; i < c.units.length; i++) {
        var seen = 0
        c.units[i].forEach(function (j) { seen |= 1 << grid[j] })
        if (seen !== ALL) return false
    }
    for (k = 0; k < c.kro.length; k++) if (!(KT[c.kro[k].k][grid[c.kro[k].a]] & (1 << grid[c.kro[k].b]))) return false
    for (k = 0; k < c.arrows.length; k++) if (c.arrows[k].p.reduce(function (s, j) { return s + grid[j] }, 0) !== grid[c.arrows[k].b]) return false
    return c.init.every(function (m, j) { return m & (1 << grid[j]) })
}
// A saved game: { spec, sol, puz, val, notes, hist, hints, el, level }
function validGame(o) {
    if (!o || !specOk(o.spec) || LEVELS.indexOf(o.level) < 0 || !digits(o.sol, 1) || !digits(o.puz, 0) || !digits(o.val, 0)) return false
    if (!Array.isArray(o.notes) || o.notes.length !== 81 || !o.notes.every(function (m) { return typeof m === "number" && Math.floor(m) === m && m >= 0 && m <= ALL && !(m & 1) })) return false
    if (!(Number.isInteger(o.hints) && o.hints >= 0 && Number.isInteger(o.el) && o.el >= 0)) return false
    if (!Array.isArray(o.hist) || o.hist.length > 60 || !o.hist.every(function (h) { return h && digits(h.v, 0) && Array.isArray(h.n) && h.n.length === 81 })) return false
    for (var i = 0; i < 81; i++) if (o.puz[i] && (o.puz[i] !== o.sol[i] || o.val[i] !== o.sol[i])) return false
    return consistent(compile(o.spec), o.sol)
}

if (typeof module !== "undefined") module.exports = {
    VARIANTS: VARIANTS, LEVELS: LEVELS, TARGET: TARGET, compile: compile, propagate: propagate, search: search, domains: domains, newCtl: newCtl,
    countSolutions: countSolutions, logic: logic, jigsawRegions: jigsawRegions, boxes: boxes, generator: generator, generate: generate,
    solved: solved, candidates: candidates, dropNotes: dropNotes, hint: hint, broken: broken, arrowShape: arrowShape, regionEdges: regionEdges, consistent: consistent, validGame: validGame
}
