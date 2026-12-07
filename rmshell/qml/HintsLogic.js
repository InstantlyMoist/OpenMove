.pragma library
// Hints for the marking puzzles: Nonogram, Mines, Hitori, Star Battle, Tents, Light Up, Bridges.
// Pure: no Qt, no root. Every function returns { kind, cells: [cells to mark], refs?: [cells that explain it], text }.
// A hint never changes the board. Deductions are logical (never a guess) unless kind is "guess".

function zeros(k) { var a = []; for (var i = 0; i < k; i++) a.push(0); return a }
function none(text) { return { kind: "none", cells: [], text: text } }

function nbrs4(n, i) {
    var r = Math.floor(i / n), c = i % n, o = []
    if (r > 0) o.push(i - n)
    if (c > 0) o.push(i - 1)
    if (c < n - 1) o.push(i + 1)
    if (r < n - 1) o.push(i + n)
    return o
}
function nbrs8(n, i) {
    var r = Math.floor(i / n), c = i % n, o = []
    for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) {
        if (!dr && !dc) continue
        var rr = r + dr, cc = c + dc
        if (rr >= 0 && rr < n && cc >= 0 && cc < n) o.push(rr * n + cc)
    }
    return o
}

// ───────────────────────── Nonogram ─────────────────────────
function cluesOf(line) {
    var out = [], run = 0
    for (var i = 0; i < line.length; i++) { if (line[i] === 1) run++; else if (run) { out.push(run); run = 0 } }
    if (run) out.push(run)
    return out
}
// line: 0 unknown, 1 filled, 2 crossed. -> { count, canFill[], canEmpty[], capped }
function lineAnalyze(clue, line) {
    var n = line.length, ks = clue.filter(function (x) { return x > 0 }), count = 0, canF = zeros(n), canE = zeros(n), cur = zeros(n), work = 0, capped = false
    var minLen = []
    for (var b = 0; b < ks.length; b++) { var t = 0; for (var q = b; q < ks.length; q++) t += ks[q]; minLen.push(t + ks.length - b - 1) }
    function rec(b, pos) {
        if (capped) return
        if (b === ks.length) {
            for (var j = pos; j < n; j++) if (line[j] === 1) return
            for (j = pos; j < n; j++) cur[j] = 0
            count++
            for (j = 0; j < n; j++) { if (cur[j]) canF[j] = 1; else canE[j] = 1 }
            return
        }
        var len = ks[b]
        for (var s = pos; s + minLen[b] <= n; s++) {
            if (++work > 200000) { capped = true; return }
            if (s > pos && line[s - 1] === 1) break
            var ok = true
            for (var j2 = s; j2 < s + len; j2++) if (line[j2] === 2) { ok = false; break }
            if (!ok) continue
            if (s + len < n && line[s + len] === 1) continue
            for (j2 = pos; j2 < s; j2++) cur[j2] = 0
            for (j2 = s; j2 < s + len; j2++) cur[j2] = 1
            if (s + len < n) cur[s + len] = 0
            rec(b + 1, Math.min(n, s + len + 1))
        }
    }
    rec(0, 0)
    return { count: count, canFill: canF, canEmpty: canE, capped: capped }
}
// cells: 0 / 1 / 2 per cell, sol: 0/1 picture, n: size. Mistake = a line whose marks can't match its numbers.
function nonogram(n, cells, sol) {
    var lines = [], k, j
    for (k = 0; k < n; k++) {
        var rc = [], cc = []
        for (j = 0; j < n; j++) { rc.push(k * n + j); cc.push(j * n + k) }
        lines.push({ name: "Row " + (k + 1), idx: rc }, { name: "Column " + (k + 1), idx: cc })
    }
    var best = null
    for (var li = 0; li < lines.length; li++) {
        var L = lines[li], line = L.idx.map(function (c) { return cells[c] || 0 })
        var clue = cluesOf(L.idx.map(function (c) { return sol[c] }))
        var a = lineAnalyze(clue, line)
        if (a.capped) continue
        if (a.count === 0) {
            var marked = L.idx.filter(function (c) { return cells[c] })
            return { kind: "wrong", cells: marked, text: L.name + " can't match its numbers. One of its marks is wrong" }
        }
        var fills = [], empties = []
        for (j = 0; j < n; j++) if (line[j] === 0) {
            if (a.canFill[j] && !a.canEmpty[j]) fills.push(L.idx[j])
            else if (!a.canFill[j] && a.canEmpty[j]) empties.push(L.idx[j])
        }
        if (!fills.length && !empties.length) continue
        var untouched = line.every(function (x) { return x === 0 })
        var total = clue.reduce(function (s, x) { return s + x }, 0) + clue.length - 1
        var text
        if (fills.length) {
            if (untouched && clue.length === 1) text = L.name + ": the " + clue[0] + " has only " + (n - clue[0]) + " square" + (n - clue[0] === 1 ? "" : "s") + " to slide, so these are always filled"
            else if (untouched) text = L.name + ": its numbers take " + total + " of " + n + " squares, so these are always filled"
            else text = L.name + ": only one place fits its numbers and your marks, so these are filled"
        } else text = L.name + ": no number can reach these squares, so cross them"
        var cand = { kind: "line", cells: fills.length ? fills : empties, fill: fills.length > 0, text: text, score: (fills.length ? 100 : 0) + (untouched ? 50 : 0) + (fills.length || empties.length) }
        if (!best || cand.score > best.score) best = cand
    }
    if (best) { delete best.score; return best }
    var unknown = []
    for (j = 0; j < n * n; j++) if (!cells[j]) unknown.push(j)
    if (!unknown.length) return none("No hint: nothing is left to mark")
    for (j = 0; j < n * n; j++) if (cells[j] && (cells[j] === 1) !== (sol[j] === 1))
        return none("No hint: nothing is forced yet. Check your marks against the numbers")
    var pick = unknown[0]
    for (j = 0; j < unknown.length; j++) if (sol[unknown[j]] === 1) { pick = unknown[j]; break }
    return { kind: "reveal", cells: [pick], fill: sol[pick] === 1, text: "Reveal: " + (sol[pick] === 1 ? "this square is filled" : "this square stays empty") }
}

// ───────────────────────── Mines ─────────────────────────
// o: cols, rows, count, open[], flag[], mine[] (the real mines; only used to keep a wrongly flagged cell from fooling a hint), game (0 = fresh)
function mines(o) {
    var cols = o.cols, rows = o.rows, N = cols * rows
    function nb(i) {
        var r = Math.floor(i / cols), c = i % cols, out = []
        for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) {
            if (!dr && !dc) continue
            var rr = r + dr, cc = c + dc
            if (rr >= 0 && rr < rows && cc >= 0 && cc < cols) out.push(rr * cols + cc)
        }
        return out
    }
    function numAt(i) { var k = 0; nb(i).forEach(function (x) { if (o.mine[x]) k++ }); return k }
    if (o.game === 0) {
        var mid = Math.floor(rows / 2) * cols + Math.floor(cols / 2)
        return { kind: "start", cells: [mid], text: "Start anywhere: the first square is always safe" }
    }
    var numbered = []
    for (var i = 0; i < N; i++) if (o.open[i] && !o.mine[i]) { var k = numAt(i); if (k > 0) numbered.push({ cell: i, n: k, nb: nb(i) }) }
    function solve(trustFlags) {
        var state = {}                              // 1 mine, 2 safe
        if (trustFlags) for (var f = 0; f < N; f++) if (o.flag[f] && !o.open[f]) state[f] = 1
        for (var depth = 0; depth < 12; depth++) {
            var cons = []
            numbered.forEach(function (c) {
                var U = [], m = 0
                c.nb.forEach(function (x) { if (o.open[x]) return; if (state[x] === 1) m++; else if (state[x] !== 2) U.push(x) })
                if (U.length) cons.push({ cell: c.cell, n: c.n - m, U: U })
            })
            var found = null, changed = false
            function mark(cells, st, c, why) {
                cells.forEach(function (x) {
                    if (state[x]) return
                    state[x] = st; changed = true
                    if (!found && st === 2) found = { cell: x, refs: c, depth: depth, why: why }
                })
            }
            cons.forEach(function (c) {
                if (c.n === 0) mark(c.U, 2, [c.cell], "zero")
                else if (c.n === c.U.length) mark(c.U, 1, [c.cell], "full")
            })
            for (var a = 0; a < cons.length; a++) for (var b = 0; b < cons.length; b++) {
                if (a === b || cons[a].U.length >= cons[b].U.length) continue
                if (!cons[a].U.every(function (x) { return cons[b].U.indexOf(x) >= 0 })) continue
                var diff = cons[b].U.filter(function (x) { return cons[a].U.indexOf(x) < 0 }), kk = cons[b].n - cons[a].n
                if (kk === 0) mark(diff, 2, [cons[a].cell, cons[b].cell], "subset")
                else if (kk === diff.length) mark(diff, 1, [cons[a].cell, cons[b].cell], "subset")
            }
            if (found) return { found: found, state: state, cons: cons }
            if (!changed) return { found: null, state: state, cons: cons }
        }
        return { found: null, state: state, cons: [] }
    }
    var res = o.flag.some(function (f) { return f }) ? solve(true) : null
    if (res && res.found && o.mine[res.found.cell]) res = null          // a wrong flag misled it: ignore the flags
    if (!res || !res.found) res = solve(false)
    if (res.found) {
        var fd = res.found, c0 = fd.refs[0], nOf = function (x) { return numAt(x) }
        var text
        if (fd.depth === 0 && fd.why === "zero") text = "The " + nOf(c0) + " here already has all its mines flagged, so this square is safe"
        else if (fd.depth === 0 && fd.why === "subset") text = "Compare the " + nOf(fd.refs[0]) + " and the " + nOf(fd.refs[1]) + ": this square can't hold a mine"
        else text = "Following the numbers around it, this square can't hold a mine"
        return { kind: "safe", cells: [fd.cell], refs: fd.refs, text: text }
    }
    // no sure move: the lowest-risk guess
    var closedUnknown = [], knownMines = 0
    for (i = 0; i < N; i++) if (!o.open[i]) { if (res.state[i] === 1) knownMines++; else closedUnknown.push(i) }
    var risk = {}, front = {}
    res.cons.forEach(function (c) { c.U.forEach(function (x) { front[x] = true; risk[x] = Math.max(risk[x] || 0, c.n / c.U.length) }) })
    var unconstrained = closedUnknown.filter(function (x) { return !front[x] })
    var frontRisk = 0
    Object.keys(front).forEach(function (x) { frontRisk += risk[x] })
    var p0 = unconstrained.length ? Math.max(0.02, Math.min(1, (o.count - knownMines - frontRisk) / unconstrained.length)) : 1
    var bestC = -1, bestP = 2
    closedUnknown.forEach(function (x) {
        var p = front[x] ? risk[x] : p0
        if (p < bestP) { bestP = p; bestC = x }
    })
    if (bestC < 0) return none("No hint: nothing is left to open")
    var odds = bestP > 0 ? Math.max(2, Math.round(1 / bestP)) : 0
    return { kind: "guess", cells: [bestC], refs: [], text: "Guess: no sure move" + (odds ? ". This square is about 1 in " + odds + " to hold a mine" : "") }
}

// ───────────────────────── Hitori ─────────────────────────
// st: 0 blank, 1 shaded, 2 circled. sol: shade[] of one solution (may differ from other solutions)
function hitori(n, nums, st, sol) {
    var N = n * n, i, k, lines = []
    for (k = 0; k < n; k++) {
        var rc = [], cc = []
        for (var j = 0; j < n; j++) { rc.push(k * n + j); cc.push(j * n + k) }
        lines.push(rc, cc)
    }
    // two shaded squares touching: always wrong
    for (i = 0; i < N; i++) if (st[i] === 1) {
        var t = nbrs4(n, i).filter(function (x) { return st[x] === 1 })
        if (t.length) return { kind: "wrong", cells: [i, t[0]], text: "Shaded squares can't touch. Clear one of these" }
    }
    var state = {}, why = {}, depthOf = {}                  // 1 shaded, 2 white
    function force(c, s, w, d) { if (!state[c]) { state[c] = s; why[c] = w; depthOf[c] = d; return true } return false }
    function round(useUser, d, limit) {
        var changed = false
        if (d === 0 || useUser === false) lines.forEach(function (L) {
            for (var m = 1; m + 1 < n; m++) if (nums[L[m - 1]] === nums[L[m + 1]]) {
                if (nums[L[m]] === nums[L[m - 1]]) { changed = force(L[m], 2, "triple", d) || changed; changed = force(L[m - 1], 1, "triple", d) || changed; changed = force(L[m + 1], 1, "triple", d) || changed }
                else changed = force(L[m], 2, "sandwich", d) || changed
            }
            for (m = 0; m + 1 < n; m++) if (nums[L[m]] === nums[L[m + 1]])
                for (var q = 0; q < n; q++) if (q !== m && q !== m + 1 && nums[L[q]] === nums[L[m]]) changed = force(L[q], 1, "pair", d) || changed
        })
        var shaded = []
        for (var c = 0; c < N; c++) if (state[c] === 1 || (useUser && st[c] === 1)) shaded.push(c)
        shaded.forEach(function (s) { nbrs4(n, s).forEach(function (x) { if (!(useUser && st[x] === 1)) changed = force(x, 2, "beside", d) || changed }) })
        for (c = 0; c < N; c++) if (state[c] === 2) lines.forEach(function (L) {
            if (L.indexOf(c) < 0) return
            L.forEach(function (x) { if (x !== c && nums[x] === nums[c]) changed = force(x, 1, "dup", d) || changed })
        })
        // shading a square must not cut the white squares in two
        var isShaded = {}
        shaded.forEach(function (s) { isShaded[s] = true })
        for (c = 0; c < N; c++) {
            if (state[c] || isShaded[c]) continue
            isShaded[c] = true
            var start = -1, total = 0
            for (var x = 0; x < N; x++) if (!isShaded[x]) { total++; if (start < 0) start = x }
            var seen = {}, stack = [start], cnt = 0
            while (start >= 0 && stack.length) { var y = stack.pop(); if (seen[y]) continue; seen[y] = true; cnt++; nbrs4(n, y).forEach(function (z) { if (!isShaded[z] && !seen[z]) stack.push(z) }) }
            delete isShaded[c]
            if (start >= 0 && cnt < total) changed = force(c, 2, "connect", d) || changed
        }
        return changed
    }
    // first the deductions that need only the numbers (so a wrong mark can't mislead them)
    var base = {}, d0
    for (d0 = 0; d0 < 6; d0++) if (!round(false, d0)) break
    for (i = 0; i < N; i++) base[i] = state[i]
    for (i = 0; i < N; i++) {
        if (base[i] === 2 && st[i] === 1) return { kind: "wrong", cells: [i], text: "This shaded " + nums[i] + " has to stay white. Clear it" }
        if (base[i] === 1 && st[i] === 2) return { kind: "wrong", cells: [i], text: "This circled " + nums[i] + " has to be shaded. Clear the circle" }
    }
    // then add the player's shaded squares as facts, only the ones that agree with the deductions so far
    state = {}; why = {}; depthOf = {}
    for (i = 0; i < N; i++) if (base[i]) { state[i] = base[i]; why[i] = "x"; depthOf[i] = 0 }
    for (var d = 0; d < 8; d++) {
        var before = Object.keys(state).length
        round(true, d + 1)
        if (Object.keys(state).length === before) break
    }
    // choose the lowest-depth forced square the player hasn't marked
    function textFor(c, base0) {
        var w = why[c], v = nums[c]
        if (w === "triple") return state[c] === 2 ? "Three " + v + "s in a row: the middle one stays white, so circle it" : "Three " + v + "s in a row: shade the ends"
        if (w === "sandwich") return "Squeezed between two " + v + "s: shading it would leave both " + v + "s, so it stays white. Circle it"
        if (w === "pair") return "Two " + v + "s sit side by side, so every other " + v + " in that line must be shaded"
        if (w === "beside") return "Next to a shaded square, so it stays white. Circle it"
        if (w === "dup") return "A white " + v + " is already in this line, so this " + v + " must be shaded"
        if (w === "connect") return "Shading this would cut the white squares in two, so it stays white. Circle it"
        return state[c] === 1 ? "Working through the numbers, this " + v + " must be shaded" : "Working through the numbers, this " + v + " stays white. Circle it"
    }
    var pick = -1
    for (i = 0; i < N; i++) {
        if (!state[i]) continue
        var needs = state[i] === 1 ? st[i] !== 1 : st[i] === 0
        if (!needs) continue
        if (pick < 0 || (depthOf[i] || 0) < (depthOf[pick] || 0)) pick = i
    }
    if (pick >= 0) return { kind: "single", cells: [pick], act: state[pick] === 1 ? "shade" : "circle", text: textFor(pick) }
    if (sol) {
        for (i = 0; i < N; i++) if ((st[i] === 1 && !sol[i]) || (st[i] === 2 && sol[i]))
            return none("No sure move. Some marks may not belong: try undoing the last one")
        for (i = 0; i < N; i++) if (sol[i] && st[i] !== 1) return { kind: "reveal", cells: [i], act: "shade", text: "Reveal: shade this square" }
    }
    return none("No hint: nothing is left to mark")
}

// ───────────────────────── Star Battle ─────────────────────────
// One star per row, column and colour, stars never touch. st: 0 / 1 star / 2 cross.
// Counts the arrangements that contain all the player's stars (up to a cap) and what they have in common.
function starSearch(n, reg, st, skip, nodeCap) {
    var N = n * n, colUsed = zeros(n), regUsed = {}, pos = [], nodes = 0, capped = false
    var res = { count: 0, and: null, or: zeros(N), first: null }
    function rec(r) {
        if (capped) return
        if (++nodes > nodeCap) { capped = true; return }
        if (r === n) {
            for (var c0 = 0; c0 < N; c0++) if (st[c0] === 1 && c0 !== skip && pos[Math.floor(c0 / n)] !== c0 % n) return
            var cur = zeros(N)
            for (var q = 0; q < n; q++) cur[q * n + pos[q]] = 1
            res.count++
            if (!res.first) res.first = cur
            if (!res.and) res.and = cur.slice(); else for (var z = 0; z < N; z++) if (!cur[z]) res.and[z] = 0
            for (z = 0; z < N; z++) if (cur[z]) res.or[z] = 1
            if (res.count >= 300) capped = true
            return
        }
        var mine = -1
        for (var c1 = 0; c1 < n; c1++) if (st[r * n + c1] === 1 && r * n + c1 !== skip) mine = c1
        for (var c = 0; c < n; c++) {
            if (mine >= 0 && c !== mine) continue
            if (colUsed[c] || regUsed[reg[r * n + c]]) continue
            if (r > 0 && Math.abs(pos[r - 1] - c) <= 1) continue
            colUsed[c] = 1; regUsed[reg[r * n + c]] = 1; pos[r] = c
            rec(r + 1)
            colUsed[c] = 0; regUsed[reg[r * n + c]] = 0
        }
    }
    rec(0)
    res.capped = capped
    return res
}
function starBattle(n, reg, st) {
    var N = n * n, i, units = []
    var regs = {}
    for (i = 0; i < N; i++) (regs[reg[i]] = regs[reg[i]] || []).push(i)
    for (var k = 0; k < n; k++) {
        var rc = [], cc = []
        for (var j = 0; j < n; j++) { rc.push(k * n + j); cc.push(j * n + k) }
        units.push({ name: "row", cells: rc }, { name: "column", cells: cc })
    }
    for (var g in regs) units.push({ name: "colour", cells: regs[g] })
    var s = starSearch(n, reg, st, -1, 150000)
    if (!s.capped && s.count === 0) {
        var marks = []
        for (i = 0; i < N; i++) if (st[i] === 1) marks.push(i)
        for (var m = 0; m < marks.length; m++) {
            var r2 = starSearch(n, reg, st, marks[m], 60000)
            if (!r2.capped && r2.count > 0) return { kind: "wrong", cells: [marks[m]], text: "This star can't be right: no board fits with it. Clear it" }
        }
        return { kind: "wrong", cells: marks.slice(0, 2), text: "These stars can't all be right. Clear one" }
    }
    var stars = []
    for (i = 0; i < N; i++) if (st[i] === 1) stars.push(i)
    var elim = zeros(N)
    stars.forEach(function (s0) {
        var r = Math.floor(s0 / n), c = s0 % n
        for (var x = 0; x < N; x++) if (x !== s0 && (Math.floor(x / n) === r || x % n === c || reg[x] === reg[s0])) elim[x] = 1
        nbrs8(n, s0).forEach(function (x) { elim[x] = 1 })
    })
    function hasStar(u) { return u.cells.some(function (c) { return stars.indexOf(c) >= 0 }) }
    for (var depth = 0; depth < 8; depth++) {
        for (var ui = 0; ui < units.length; ui++) {
            var u = units[ui]
            if (hasStar(u)) continue
            var cands = u.cells.filter(function (c) { return !elim[c] && st[c] !== 1 })
            if (cands.length === 1)
                return { kind: "single", cells: [cands[0]], text: depth === 0
                    ? "This " + u.name + " has only one free square left, so the star goes here"
                    : "Working through rows, columns and colours, this is the only square left for a star in its " + u.name }
        }
        var changed = false
        units.forEach(function (u) {
            if (hasStar(u)) return
            var cands = u.cells.filter(function (c) { return !elim[c] })
            if (cands.length < 2) return
            units.forEach(function (w) {
                if (w === u || w.name === u.name) return
                if (cands.every(function (c) { return w.cells.indexOf(c) >= 0 }))
                    w.cells.forEach(function (x) { if (!elim[x] && u.cells.indexOf(x) < 0) { elim[x] = 1; changed = true } })
            })
        })
        if (!changed) break
    }
    if (!s.capped && s.and) {
        for (i = 0; i < N; i++) if (s.and[i] && st[i] !== 1) return { kind: "single", cells: [i], text: "Every board that fits the stars so far has a star here" }
    }
    if (s.first) for (i = 0; i < N; i++) if (s.first[i] && st[i] !== 1) return { kind: "reveal", cells: [i], text: "Reveal: a star can go here" }
    return none("No hint: nothing is left to place")
}

// ───────────────────────── Tents ─────────────────────────
// st: 0 / 1 tent / 2 grass. Searches the tent arrangements that fit the clues and the player's marks.
function tentSearch(n, trees, rows, cols, st, skip, nodeCap) {
    var N = n * n, T = []
    for (var i = 0; i < N; i++) if (trees[i]) T.push(i)
    var tent = zeros(N), rowN = zeros(n), colN = zeros(n), nodes = 0, capped = false
    var res = { count: 0, and: null, or: zeros(N), first: null }
    var tNb = T.map(function (t) { return nbrs4(n, t).filter(function (c) { return !trees[c] && (st[c] !== 2 || c === skip) }) })
    function touching(c) { return nbrs8(n, c).some(function (x) { return tent[x] }) }
    function rec(t) {
        if (capped) return
        if (++nodes > nodeCap) { capped = true; return }
        if (t === T.length) {
            for (var r = 0; r < n; r++) if (rowN[r] !== rows[r] || colN[r] !== cols[r]) return
            for (var c = 0; c < N; c++) if (st[c] === 1 && c !== skip && !tent[c]) return
            res.count++
            if (!res.first) res.first = tent.slice()
            if (!res.and) res.and = tent.slice(); else for (c = 0; c < N; c++) if (!tent[c]) res.and[c] = 0
            for (c = 0; c < N; c++) if (tent[c]) res.or[c] = 1
            if (res.count >= 400) capped = true
            return
        }
        var tr = Math.floor(T[t] / n)
        for (var rr = t > 0 ? Math.max(0, Math.floor(T[t - 1] / n) - 1) : 0; rr < tr - 1; rr++) if (rowN[rr] !== rows[rr]) return
        var opts = tNb[t]
        for (var q = 0; q < opts.length; q++) {
            var c2 = opts[q], r2 = Math.floor(c2 / n), cc = c2 % n
            if (tent[c2] || rowN[r2] >= rows[r2] || colN[cc] >= cols[cc] || touching(c2)) continue
            tent[c2] = 1; rowN[r2]++; colN[cc]++
            rec(t + 1)
            tent[c2] = 0; rowN[r2]--; colN[cc]--
        }
    }
    rec(0)
    res.capped = capped
    return res
}
function tents(n, trees, rows, cols, st) {
    var N = n * n, i, cap = 120000
    var s = tentSearch(n, trees, rows, cols, st, -1, cap)
    if (!s.capped && s.count === 0) {
        // the marks contradict the clues: find a mark that, removed, makes it solvable
        var marks = []
        for (i = 0; i < N; i++) if (st[i] === 1) marks.push(i)
        for (i = 0; i < N; i++) if (st[i] === 2) marks.push(i)
        for (var m = 0; m < marks.length && m < 14; m++) {
            var rs = tentSearch(n, trees, rows, cols, st, marks[m], 30000)
            if (!rs.capped && rs.count > 0) return { kind: "wrong", cells: [marks[m]], text: "This " + (st[marks[m]] === 1 ? "tent" : "grass mark") + " can't be right. Clear it" }
        }
        return { kind: "wrong", cells: marks.slice(0, 3), text: "Some of these marks can't all be right. Clear one" }
    }
    var tentAt = [], rowCnt = zeros(n), colCnt = zeros(n)
    for (i = 0; i < N; i++) if (st[i] === 1) { rowCnt[Math.floor(i / n)]++; colCnt[i % n]++ }
    function touchesTent(c) { return nbrs8(n, c).some(function (x) { return st[x] === 1 }) }
    function free(c) { return !trees[c] && st[c] === 0 && !touchesTent(c) }
    function lineFree(r, isRow) { var out = []; for (var x = 0; x < n; x++) { var c = isRow ? r * n + x : x * n + r; if (free(c) && nbrs4(n, c).some(function (y) { return trees[y] })) out.push(c) } return out }
    // a tree with no tent beside it and one square left
    for (i = 0; i < N; i++) {
        if (!trees[i] || nbrs4(n, i).some(function (x) { return st[x] === 1 })) continue
        var opts = nbrs4(n, i).filter(function (c) { return free(c) && rowCnt[Math.floor(c / n)] < rows[Math.floor(c / n)] && colCnt[c % n] < cols[c % n] })
        if (opts.length === 1) return { kind: "tent", cells: [opts[0]], refs: [i], act: "tent", text: "This tree has only one free square beside it: a tent goes there" }
    }
    // a row or column whose clue equals tents + open squares
    for (var r = 0; r < n; r++) for (var isRow = 1; isRow >= 0; isRow--) {
        var need = (isRow ? rows[r] - rowCnt[r] : cols[r] - colCnt[r]), open = lineFree(r, !!isRow)
        if (need > 0 && need === open.length) return { kind: "tent", cells: open, act: "tent", text: (isRow ? "Row " : "Column ") + (r + 1) + " needs " + need + " more tent" + (need === 1 ? "" : "s") + " and has just " + open.length + " open square" + (open.length === 1 ? "" : "s") + ": all tents" }
    }
    if (!s.capped && s.count > 0 && s.and) {
        for (i = 0; i < N; i++) if (s.and[i] && st[i] !== 1) return { kind: "tent", cells: [i], act: "tent", text: "Every arrangement that fits the numbers has a tent here" }
    }
    // squares that can't hold a tent: grass
    for (r = 0; r < n; r++) for (isRow = 1; isRow >= 0; isRow--) {
        var done = isRow ? rowCnt[r] === rows[r] : colCnt[r] === cols[r], rest = []
        for (var x = 0; x < n; x++) { var c = isRow ? r * n + x : x * n + r; if (!trees[c] && st[c] === 0) rest.push(c) }
        if (done && rest.length) return { kind: "grass", cells: rest, act: "grass", text: (isRow ? "Row " : "Column ") + (r + 1) + " has all its tents: the rest is grass" }
    }
    for (i = 0; i < N; i++) if (!trees[i] && st[i] === 0 && touchesTent(i)) return { kind: "grass", cells: [i], act: "grass", text: "A tent touches this square, so it can't hold one: grass" }
    if (!s.capped && s.count > 0) {
        for (i = 0; i < N; i++) if (!trees[i] && st[i] === 0 && !s.or[i]) return { kind: "grass", cells: [i], act: "grass", text: "No arrangement that fits the numbers puts a tent here: grass" }
        var f = s.first
        for (i = 0; i < N; i++) if (f[i] && st[i] !== 1) return { kind: "reveal", cells: [i], act: "tent", text: "Reveal: a tent can go here" }
    }
    if (s.capped && s.first) for (i = 0; i < N; i++) if (s.first[i] && st[i] !== 1) return { kind: "reveal", cells: [i], act: "tent", text: "Reveal: a tent can go here" }
    return none("No hint: nothing is forced yet")
}

// ───────────────────────── Light Up ─────────────────────────
// st: 0 / 1 bulb / 2 dot. num[i]: -1 plain wall, else the number. sol: bulb[] of one solution.
function lightUp(n, black, num, st, sol, bad) {
    var N = n * n, i
    function seen(c) {
        var out = [c], r = Math.floor(c / n), cl = c % n, x
        for (x = cl - 1; x >= 0 && !black[r * n + x]; x--) out.push(r * n + x)
        for (x = cl + 1; x < n && !black[r * n + x]; x++) out.push(r * n + x)
        for (x = r - 1; x >= 0 && !black[x * n + cl]; x--) out.push(x * n + cl)
        for (x = r + 1; x < n && !black[x * n + cl]; x++) out.push(x * n + cl)
        return out
    }
    var badCells = []
    for (i = 0; i < N; i++) if (bad && bad[i]) badCells.push(i)
    if (badCells.length) return { kind: "wrong", cells: badCells, text: badCells.some(function (c) { return black[c] }) ? "This wall has too many bulbs. Clear one beside it" : "These bulbs shine on each other. Clear one" }
    var bulb = zeros(N), block = zeros(N), depthOf = {}
    for (i = 0; i < N; i++) if (st[i] === 1 && !black[i]) bulb[i] = 1
    function lit() {
        var l = zeros(N)
        for (var c = 0; c < N; c++) if (bulb[c]) seen(c).forEach(function (x) { l[x] = 1 })
        return l
    }
    var first = null
    for (var depth = 0; depth < 10; depth++) {
        var l = lit(), changed = false
        for (i = 0; i < N; i++) if (l[i] && !bulb[i]) block[i] = 1
        function add(c, text, refs) {
            if (bulb[c]) return
            bulb[c] = 1; changed = true
            if (!first) first = { kind: "single", cells: [c], refs: refs, act: "bulb", text: depth === 0 ? text : "Following the clues, a bulb must go here" }
        }
        for (i = 0; i < N; i++) {
            if (!black[i] || num[i] < 0) continue
            var nb = nbrs4(n, i), have = nb.filter(function (x) { return bulb[x] }).length
            var open = nb.filter(function (x) { return !black[x] && !bulb[x] && !block[x] })
            var needMore = num[i] - have
            if (needMore === 0) open.forEach(function (x) { if (!block[x]) { block[x] = 1; changed = true } })
            else if (needMore > 0 && needMore === open.length)
                open.forEach(function (x) { add(x, "The " + num[i] + " needs " + needMore + " more bulb" + (needMore === 1 ? "" : "s") + " and has just " + open.length + " free square" + (open.length === 1 ? "" : "s") + " beside it", [i]) })
        }
        l = lit()
        for (i = 0; i < N; i++) {
            if (black[i] || l[i]) continue
            var spots = seen(i).filter(function (x) { return !block[x] && !bulb[x] })
            if (spots.length === 1) add(spots[0], "Only one square can light this dark square: a bulb goes there", [i])
        }
        if (!first && !changed) {
            // look ahead: a bulb here would leave some dark square with nowhere to be lit
            l = lit()
            for (var c = 0; c < N && !changed; c++) {
                if (black[c] || bulb[c] || block[c]) continue
                var tl = l.slice(), cover = seen(c)
                cover.forEach(function (x) { tl[x] = 1 })
                var dead = false
                for (var d = 0; d < N && !dead; d++) {
                    if (black[d] || tl[d]) continue
                    var anyway = seen(d).some(function (x) { return !block[x] && !bulb[x] && !tl[x] })
                    if (!anyway) dead = true
                }
                if (!dead) for (var w = 0; w < N && !dead; w++) {
                    if (!black[w] || num[w] < 0 || nbrs4(n, w).indexOf(c) < 0) continue
                    if (nbrs4(n, w).filter(function (x) { return bulb[x] }).length >= num[w]) dead = true
                }
                if (dead) { block[c] = 1; changed = true }
            }
        }
        if (first || !changed) break
    }
    if (first) {
        var picked = first.cells[0]
        if (st[picked] !== 1) return first
        // chain found only squares already holding bulbs: look for any other new one
    }
    for (i = 0; i < N; i++) if (bulb[i] && st[i] !== 1 && !black[i]) return { kind: "single", cells: [i], refs: [], act: "bulb", text: "Following the clues, a bulb must go here" }
    if (sol) {
        for (i = 0; i < N; i++) if (st[i] === 1 && !sol[i]) return none("No sure move. A bulb may be misplaced: try removing the last one")
        for (i = 0; i < N; i++) if (sol[i] && st[i] !== 1) return { kind: "reveal", cells: [i], act: "bulb", text: "Reveal: a bulb goes here" }
    }
    return none("No hint: nothing is left to place")
}

// ───────────────────────── Bridges ─────────────────────────
// islands: [{x, y, d}], edges: [{a, b}], br: bridges per edge, sol: solution per edge, cross: crossings(edges) lists
function bridges(islands, edges, br, sol, cross) {
    var k, tot = islands.map(function () { return 0 })
    for (k = 0; k < edges.length; k++) { if (br[k] > sol[k]) return { kind: "wrong", cells: [edges[k].a, edges[k].b], edge: k, text: "This bridge is wrong. Take one away" } }
    edges.forEach(function (e, q) { tot[e.a] += br[q]; tot[e.b] += br[q] })
    function blocked(q) { return br[q] === 0 && cross[q].some(function (x) { return br[x] > 0 }) }
    function avail(q) {
        var e = edges[q]
        if (blocked(q)) return 0
        return Math.max(0, Math.min(2 - br[q], islands[e.a].d - tot[e.a], islands[e.b].d - tot[e.b]))
    }
    for (var i = 0; i < islands.length; i++) {
        var need = islands[i].d - tot[i]
        if (need <= 0) continue
        var inc = []
        edges.forEach(function (e, q) { if (e.a === i || e.b === i) inc.push(q) })
        var capAll = 0
        inc.forEach(function (q) { capAll += avail(q) })
        for (var m = 0; m < inc.length; m++) {
            var q = inc[m], a = avail(q)
            if (a <= 0) continue
            var others = capAll - a
            if (need - others > 0 && br[q] + 1 <= sol[q])
                return { kind: "forced", cells: [edges[q].a, edges[q].b], edge: q, text: need === capAll
                    ? "The " + islands[i].d + " needs " + need + " more and has room for exactly " + capAll + ": every line from it gets filled"
                    : "The " + islands[i].d + " needs " + need + " more and its other lines can carry only " + others + ": this line needs a bridge" }
        }
    }
    for (k = 0; k < edges.length; k++) if (br[k] < sol[k])
        return { kind: "reveal", cells: [edges[k].a, edges[k].b], edge: k, text: "Reveal: a bridge goes between these two" }
    return none("No hint: every bridge is placed")
}

if (typeof module !== "undefined") module.exports = { lineAnalyze: lineAnalyze, nonogram: nonogram, mines: mines, hitori: hitori, starBattle: starBattle,
    tents: tents, tentSearch: tentSearch, starSearch: starSearch, lightUp: lightUp, bridges: bridges }
