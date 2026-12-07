.pragma library
// Hints for the digit-grid puzzles: Sudoku, Killer Sudoku, Calcudoku, Futoshiki, Skyscrapers, Kakuro, Binary.
// Pure: no Qt, no root. Every function returns { kind, cells: [cell indexes to mark], v?, text } where kind is
// "single" / "hidden" / "cage" / "wrong" / "reveal" / "none". A hint never changes the board.
// Cells hold 0 for empty. An entry that differs from the solution is treated as empty when deducing, so a wrong
// entry can never lead a deduction astray.

function digitsTo(n) { var a = []; for (var d = 1; d <= n; d++) a.push(d); return a }
function plural(n, w) { return n + " " + w + (n === 1 ? "" : "s") }

// rows, columns and (when br/bc > 0) boxes as arrays of cell indexes
function unitsOf(n, br, bc) {
    var out = [], r, c, k, u
    for (r = 0; r < n; r++) { u = []; for (c = 0; c < n; c++) u.push(r * n + c); out.push({ name: "row", cells: u }) }
    for (c = 0; c < n; c++) { u = []; for (r = 0; r < n; r++) u.push(r * n + c); out.push({ name: "column", cells: u }) }
    if (br && bc) for (var b = 0; b < n; b++) {
        var r0 = Math.floor(b / (n / bc)) * br, c0 = (b % (n / bc)) * bc
        u = []; for (r = 0; r < br; r++) for (k = 0; k < bc; k++) u.push((r0 + r) * n + c0 + k)
        out.push({ name: "box", cells: u })
    }
    return out
}

// candidates from rows / columns / boxes only: cand[i] = digits not yet used by a peer
function baseCands(n, units, cv) {
    var N = n * n, cand = [], i, k
    var used = []
    for (i = 0; i < N; i++) used.push({})
    units.forEach(function (u) {
        var seen = {}
        u.cells.forEach(function (c) { if (cv[c]) seen[cv[c]] = true })
        u.cells.forEach(function (c) { for (var d in seen) used[c][d] = true })
    })
    for (i = 0; i < N; i++) {
        if (cv[i]) { cand.push([cv[i]]); continue }
        var a = []
        for (k = 1; k <= n; k++) if (!used[i][k]) a.push(k)
        cand.push(a)
    }
    return cand
}

// The shared engine. o: n, br, bc (box size, 0 = none), vals, sol, locked, sel, why, filter(i, d, cand, cv) -> keep?,
// base(cv, units) -> cand (replaces the row/column/box rule), pre(cv, cand) -> hint | null
function latinHint(o) {
    var n = o.n, N = n * n, vals = o.vals, sol = o.sol, locked = o.locked || [], sel = o.sel === undefined ? -1 : o.sel
    var i, cv = []
    for (i = 0; i < N; i++) cv.push(vals[i] && (!sol || vals[i] === sol[i]) ? vals[i] : 0)
    var units = unitsOf(n, o.br, o.bc)
    var cand = o.base ? o.base(cv, units) : baseCands(n, units, cv)
    if (o.filter) for (var pass = 0; pass < 2; pass++)
        for (i = 0; i < N; i++) if (!cv[i]) cand[i] = cand[i].filter(function (d) { return o.filter(i, d, cand, cv) })
    function target(i) { return !cv[i] && !locked[i] }
    function wrongPrefix(i, d) { return vals[i] && vals[i] !== d ? "This " + vals[i] + " is wrong. " : "" }
    if (o.pre) { var p = o.pre(cv, cand, target); if (p) return p }
    var order = [], k
    if (sel >= 0) order.push(sel)
    for (i = 0; i < N; i++) if (i !== sel) order.push(i)
    for (k = 0; k < order.length; k++) {
        i = order[k]
        if (target(i) && cand[i].length === 1 && (!sol || sol[i] === cand[i][0]))
            return { kind: "single", cells: [i], v: cand[i][0], text: wrongPrefix(i, cand[i][0]) + "Only " + cand[i][0] + " fits here: " + o.why }
    }
    for (var ui = 0; ui < units.length; ui++) {
        var u = units[ui], inUnit = {}
        u.cells.forEach(function (c) { if (cv[c]) inUnit[cv[c]] = true })
        for (var d = 1; d <= n; d++) {
            if (inUnit[d]) continue
            var spots = u.cells.filter(function (c) { return !cv[c] && cand[c].indexOf(d) >= 0 })
            if (spots.length === 1 && target(spots[0]) && (!sol || sol[spots[0]] === d))
                return { kind: "hidden", cells: [spots[0]], v: d, text: wrongPrefix(spots[0], d) + "Only this square in its " + u.name + " can be " + d + ": the others are blocked" }
        }
    }
    if (sol) {
        var bad = -1
        if (sel >= 0 && vals[sel] && !locked[sel] && vals[sel] !== sol[sel]) bad = sel
        for (i = 0; i < N && bad < 0; i++) if (vals[i] && !locked[i] && vals[i] !== sol[i]) bad = i
        if (bad >= 0) return { kind: "wrong", cells: [bad], text: "This " + vals[bad] + " is wrong. Clear it and try again" }
        var t = sel >= 0 && target(sel) ? sel : -1
        for (i = 0; i < N && t < 0; i++) if (target(i) && (t < 0 || cand[i].length < cand[t].length)) t = i
        if (t >= 0) return { kind: "reveal", cells: [t], v: sol[t], text: "Reveal: this square is " + sol[t] }
    }
    return { kind: "none", cells: [], text: "No hint: nothing is left to fill" }
}

// ── Sudoku ──
function sudoku(vals, sol, given, sel) {
    return latinHint({ n: 9, br: 3, bc: 3, vals: vals, sol: sol, locked: given, sel: sel, why: "1-9 minus its row, column and box" })
}

// ── Killer Sudoku ── cages: [{cells, sum}], cage: cage id per cell
function sumPossible(k, sum, usedMask, maxD) {      // can k distinct unused digits (1..maxD) add up to sum?
    if (k === 0) return sum === 0
    if (sum <= 0) return false
    function rec(left, from, s) {
        if (left === 0) return s === 0
        for (var d = from; d <= maxD; d++) {
            if (usedMask & (1 << d)) continue
            if (d > s) break
            if (rec(left - 1, d + 1, s - d)) return true
        }
        return false
    }
    return rec(k, 1, sum)
}
function killer(vals, sol, given, cages, cage, sel) {
    return latinHint({ n: 9, br: 3, bc: 3, vals: vals, sol: sol, locked: given, sel: sel,
        why: "its row, column, box and cage rule out the rest",
        pre: function (cv, cand, target) {
            for (var g = 0; g < cages.length; g++) {
                var cg = cages[g], empty = cg.cells.filter(function (c) { return !cv[c] })
                if (empty.length !== 1 || cg.cells.length < 2 || !target(empty[0])) continue
                var rest = 0
                cg.cells.forEach(function (c) { rest += cv[c] })
                var v = cg.sum - rest
                if (v >= 1 && v <= 9 && (!sol || sol[empty[0]] === v))
                    return { kind: "cage", cells: [empty[0]], v: v, text: "The cage adds up to " + cg.sum + " and the rest of it makes " + rest + ", so this square is " + v }
            }
            return null
        },
        filter: function (i, d, cand, cv) {
            var cg = cages[cage[i]], used = 0, filled = 0, empties = 0
            for (var j = 0; j < cg.cells.length; j++) {
                var c = cg.cells[j]
                if (c === i) continue
                if (cv[c]) { filled += cv[c]; used |= 1 << cv[c] } else empties++
            }
            if (used & (1 << d)) return false
            return sumPossible(empties, cg.sum - filled - d, used | (1 << d), 9)
        } })
}

// ── Calcudoku ── cages: [{cells, op, t}], cageOf: cage id per cell
function cageValue(cg, vs) {
    if (cg.op === '=') return vs[0] === cg.t
    if (cg.op === '+') return vs.reduce(function (a, b) { return a + b }, 0) === cg.t
    if (cg.op === 'x') return vs.reduce(function (a, b) { return a * b }, 1) === cg.t
    var a = Math.max(vs[0], vs[1]), b = Math.min(vs[0], vs[1])
    return cg.op === '-' ? a - b === cg.t : a / b === cg.t
}
function calcudoku(n, cages, cageOf, vals, sol, sel) {
    return latinHint({ n: n, br: 0, bc: 0, vals: vals, sol: sol, locked: [], sel: sel,
        why: "its row, column and cage rule out the rest",
        filter: function (i, d, cand, cv) {
            var cg = cages[cageOf[i]], cells = cg.cells, lists = [], total = 1, pos = -1
            for (var j = 0; j < cells.length; j++) {
                var c = cells[j]
                if (c === i) { lists.push([d]); pos = j } else lists.push(cv[c] ? [cv[c]] : cand[c])
                total *= Math.max(1, lists[j].length)
            }
            if (total > 20000) return true
            var pick = []
            function rec(j) {
                if (j === cells.length) return cageValue(cg, pick)
                for (var q = 0; q < lists[j].length; q++) {
                    var x = lists[j][q], clash = false
                    for (var m = 0; m < j; m++) {
                        var a = cells[m], b = cells[j]
                        if (pick[m] === x && (Math.floor(a / n) === Math.floor(b / n) || a % n === b % n)) { clash = true; break }
                    }
                    if (clash) continue
                    pick[j] = x
                    if (rec(j + 1)) return true
                }
                return false
            }
            return rec(0)
        } })
}

// ── Futoshiki ── H[r*(n-1)+c]: 1 = left < right, 2 = left > right; V[r*n+c]: 1 = top < bottom, 2 = top > bottom
function futoshiki(n, givens, H, V, vals, sol, sel) {
    function rel(i, j) {            // relation of cell i to its neighbour j: -1 i<j, 1 i>j, 0 none
        var r = Math.floor(i / n), c = i % n, r2 = Math.floor(j / n), c2 = j % n, v = 0, flip = false
        if (r === r2) { var cc = Math.min(c, c2); v = H[r * (n - 1) + cc] || 0; flip = c2 < c }
        else { var rr = Math.min(r, r2); v = V[rr * n + c] || 0; flip = r2 < r }
        if (!v) return 0
        var lessFirst = v === 1                   // the lower-index cell is the smaller one
        var iSmaller = flip ? !lessFirst : lessFirst
        return iSmaller ? -1 : 1
    }
    return latinHint({ n: n, br: 0, bc: 0, vals: vals, sol: sol, locked: givens, sel: sel,
        why: "its row, column and the signs next to it rule out the rest",
        filter: function (i, d, cand) {
            var r = Math.floor(i / n), c = i % n, nbs = []
            if (c > 0) nbs.push(i - 1)
            if (c < n - 1) nbs.push(i + 1)
            if (r > 0) nbs.push(i - n)
            if (r < n - 1) nbs.push(i + n)
            for (var k = 0; k < nbs.length; k++) {
                var j = nbs[k], rl = rel(i, j)
                if (!rl) continue
                var ok = cand[j].some(function (x) { return rl < 0 ? d < x : d > x })
                if (!ok) return false
            }
            return true
        } })
}

// ── Skyscrapers ── clues: top 0..n-1, bottom n.., left 2n.., right 3n..
function permutations(n, ok) {
    var out = [], cur = [], used = {}
    function rec() {
        if (cur.length === n) { out.push(cur.slice()); return }
        for (var d = 1; d <= n; d++) {
            if (used[d]) continue
            cur.push(d); used[d] = true
            if (ok(cur)) rec()
            cur.pop(); used[d] = false
        }
    }
    rec()
    return out
}
function visibleCount(line) { var best = 0, cnt = 0; for (var i = 0; i < line.length; i++) if (line[i] > best) { best = line[i]; cnt++ } return cnt }
function skyscrapers(n, clues, vals, sol, sel) {
    var N = n * n
    return latinHint({ n: n, br: 0, bc: 0, vals: vals, sol: sol, locked: [], sel: sel,
        why: "its row, column and the clues rule out the rest",
        base: function (cv, units) {
            var cand = [], i
            for (i = 0; i < N; i++) cand.push(cv[i] ? [cv[i]] : digitsTo(n))
            var possible = {}      // per cell, digits some consistent line arrangement allows
            for (i = 0; i < N; i++) possible[i] = { r: {}, c: {} }
            function line(cells, c1, c2, key) {
                var perms = permutations(n, function (p) {
                    var j = p.length - 1
                    return !cv[cells[j]] || cv[cells[j]] === p[j]
                }).filter(function (p) {
                    return (!c1 || visibleCount(p) === c1) && (!c2 || visibleCount(p.slice().reverse()) === c2)
                })
                perms.forEach(function (p) { for (var j = 0; j < n; j++) possible[cells[j]][key][p[j]] = true })
            }
            for (var r = 0; r < n; r++) {
                var rc = [], cc = []
                for (var k = 0; k < n; k++) { rc.push(r * n + k); cc.push(k * n + r) }
                line(rc, clues[2 * n + r], clues[3 * n + r], "r")
                line(cc, clues[r], clues[n + r], "c")
            }
            for (i = 0; i < N; i++) if (!cv[i]) cand[i] = digitsTo(n).filter(function (d) { return possible[i].r[d] && possible[i].c[d] })
            return cand
        },
        filter: null })
}
// the clue-1 shortcut gets its own wording
function skyscrapersHint(n, clues, vals, sol, sel) {
    var h = skyscrapers(n, clues, vals, sol, sel)
    if ((h.kind === "single" || h.kind === "reveal") && h.v === n) {
        var i = h.cells[0], r = Math.floor(i / n), c = i % n
        if ((c === 0 && clues[2 * n + r] === 1) || (c === n - 1 && clues[3 * n + r] === 1) || (r === 0 && clues[c] === 1) || (r === n - 1 && clues[n + c] === 1))
            h.text = (vals[i] && vals[i] !== n ? "This " + vals[i] + " is wrong. " : "") + "A clue of 1 means the tallest tower, " + n + ", stands first: it goes here"
    }
    return h
}

// ── Kakuro ── puz: {cells: [{w, v} | {w:false, a, d}], runs: [{clue, dir, cells}]}, vals: {cell: digit}, bad: cells that break a rule
function kakuro(puz, vals, bad, sel) {
    var runs = puz.runs, N = puz.cells.length, cell = {}
    runs.forEach(function (rn, k) { rn.cells.forEach(function (c) { (cell[c] = cell[c] || []).push(k) }) })
    function target(rn) { return puz.cells[rn.clue][rn.dir] }
    var poss = runs.map(function (rn) {
        var sum = target(rn), used = 0, filled = 0, empties = 0
        rn.cells.forEach(function (c) { if (vals[c]) { used |= 1 << vals[c]; filled += vals[c] } else empties++ })
        var ds = []
        for (var d = 1; d <= 9; d++) if (!(used & (1 << d)) && sumPossible(empties - 1, sum - filled - d, used | (1 << d), 9)) ds.push(d)
        return { digits: ds, empties: empties, left: sum - filled, sum: sum }
    })
    if (bad && bad.length) {
        return { kind: "wrong", cells: bad.slice(), text: "These squares break a run: a repeat or a wrong total" }
    }
    var best = null
    for (var i = 0; i < N; i++) {
        if (!puz.cells[i].w || vals[i]) continue
        var cd = digitsTo(9)
        cell[i].forEach(function (k) { cd = cd.filter(function (d) { return poss[k].digits.indexOf(d) >= 0 }) })
        if (cd.length === 1 && (!best || i === sel)) {
            var lone = cell[i].filter(function (k) { return poss[k].empties === 1 })
            var text = lone.length ? "The rest of this run adds up to " + poss[lone[0]].left + ", so this square is " + cd[0]
                : "Only " + cd[0] + " fits here: the run totals and the digits already used rule out the rest"
            best = { kind: "single", cells: [i], v: cd[0], text: text }
        }
    }
    if (best) return best
    var t = sel >= 0 && puz.cells[sel].w && !vals[sel] ? sel : -1
    for (i = 0; i < N && t < 0; i++) if (puz.cells[i].w && !vals[i]) t = i
    if (t < 0) return { kind: "none", cells: [], text: "No hint: nothing is left to fill" }
    for (i = 0; i < N; i++) if (vals[i] && vals[i] !== puz.cells[i].v)
        return { kind: "none", cells: [], text: "No hint: nothing is forced yet. Check your digits" }
    return { kind: "reveal", cells: [t], v: puz.cells[t].v, text: "Reveal: this square is " + puz.cells[t].v }
}

// ── Binary puzzle ── cells: -1 empty, 0, 1; sol: full solution; given: locked cells
function binary(n, cells, sol, given) {
    var N = n * n, i, cv = []
    for (i = 0; i < N; i++) cv.push(cells[i] !== -1 && cells[i] === sol[i] ? cells[i] : -1)
    function at(r, c) { return r < 0 || c < 0 || r >= n || c >= n ? -2 : cv[r * n + c] }
    for (i = 0; i < N; i++) {
        if (cv[i] !== -1 || given[i]) continue
        var r = Math.floor(i / n), c = i % n
        // no three alike: two the same beside it, or one on each side
        var dirs = [[0, 1], [1, 0]], k
        for (k = 0; k < 2; k++) {
            var dr = dirs[k][0], dc = dirs[k][1]
            var a1 = at(r + dr, c + dc), a2 = at(r + 2 * dr, c + 2 * dc), b1 = at(r - dr, c - dc), b2 = at(r - 2 * dr, c - 2 * dc)
            var v = -1, why = ""
            if (a1 >= 0 && a1 === a2) { v = 1 - a1; why = "Two " + a1 + "s side by side: a third " + a1 + " is not allowed, so this is " + v }
            else if (b1 >= 0 && b1 === b2) { v = 1 - b1; why = "Two " + b1 + "s side by side: a third " + b1 + " is not allowed, so this is " + v }
            else if (a1 >= 0 && a1 === b1) { v = 1 - a1; why = "A " + a1 + " on each side: this can't be " + a1 + " too, so it is " + v }
            if (v >= 0 && v === sol[i]) return { kind: "single", cells: [i], v: v, text: why }
        }
    }
    // a full quota of one digit in a row or column
    for (var line = 0; line < 2 * n; line++) {
        var row = line < n, idx = row ? line : line - n, cs = []
        for (k = 0; k < n; k++) cs.push(row ? idx * n + k : k * n + idx)
        var cnt = [0, 0]
        cs.forEach(function (c) { if (cv[c] >= 0) cnt[cv[c]]++ })
        for (var d = 0; d < 2; d++) if (cnt[d] === n / 2) {
            var free = cs.filter(function (c) { return cv[c] === -1 && !given[c] })
            if (free.length && sol[free[0]] === 1 - d)
                return { kind: "single", cells: [free[0]], v: 1 - d, text: (row ? "Row " : "Column ") + (idx + 1) + " already has " + n / 2 + " " + d + "s, so the rest are " + (1 - d) }
        }
    }
    var bad = -1
    for (i = 0; i < N && bad < 0; i++) if (cells[i] !== -1 && !given[i] && cells[i] !== sol[i]) bad = i
    if (bad >= 0) return { kind: "wrong", cells: [bad], text: "This " + cells[bad] + " is wrong. Clear it and try again" }
    for (i = 0; i < N; i++) if (cells[i] === -1) return { kind: "reveal", cells: [i], v: sol[i], text: "Reveal: this square is " + sol[i] }
    return { kind: "none", cells: [], text: "No hint: nothing is left to fill" }
}

if (typeof module !== "undefined") module.exports = { latinHint: latinHint, sudoku: sudoku, killer: killer, calcudoku: calcudoku, futoshiki: futoshiki,
    skyscrapers: skyscrapersHint, kakuro: kakuro, binary: binary, sumPossible: sumPossible }
