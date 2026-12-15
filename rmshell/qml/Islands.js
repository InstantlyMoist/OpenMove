.pragma library
// Islands (a "Nurikabe" puzzle): the numbers are islands of that many squares, each with exactly one number; the rest is
// sea. All the sea is one connected area with no 2 x 2 pool, and two islands never touch along a side.
// Cells are numbered row * n + col. Solver values: UNK unknown, LAND island, SEA sea (the saved solution uses 0 and 1).
// The player's own marks (pm): 0 empty, 1 sea, 2 island dot, 3 cleared on purpose (the automatic options leave it empty).
// What the board shows (st) is pm plus the automatic marks, worked out again from pm every time (see display).
// The numbers are always island.

var UNK = -1, LAND = 0, SEA = 1
// maxSize: the biggest island the generator makes; merge / grow: how much land is joined into bigger islands (less on big
// boards, where such puzzles are slow to make unique); tries: unique puzzles rated before settling for an easier or harder one;
// repairs, budget: fixes and solver guesses spent on one layout; ones: the share of lone squares that are joined to a
// neighbour when the layout is made (the puzzle is then thinned of 1s again where it stays unique)
var LEVELS = {
    easy: { ones: 0.9, maxSize: 4, merge: 0.3, grow: 0.5, tries: 40, repairs: 30, budget: 250 },
    medium: { ones: 0.5, maxSize: 6, merge: 0.15, grow: 0.3, tries: 12, repairs: 30, budget: 250 },
    hard: { ones: 0.5, maxSize: 8, merge: 0.15, grow: 0.3, tries: 40, repairs: 30, budget: 250 }
}

var nbCache = {}
// the side neighbours of every cell on an n x n board
function nbrs(n) {
    if (nbCache[n]) return nbCache[n]
    var a = []
    for (var i = 0; i < n * n; i++) {
        var r = Math.floor(i / n), c = i % n, l = []
        if (r > 0) l.push(i - n)
        if (c > 0) l.push(i - 1)
        if (c < n - 1) l.push(i + 1)
        if (r < n - 1) l.push(i + n)
        a.push(l)
    }
    nbCache[n] = a
    return a
}

function shuffle(a, rnd) {
    for (var i = a.length - 1; i > 0; i--) {
        var j = Math.floor(rnd() * (i + 1)), t = a[i]; a[i] = a[j]; a[j] = t
    }
    return a
}

// ── analysis of a position v ──
// Island pieces (connected island squares) with their number, size and open neighbours.
function analyse(n, clues, v) {
    var nb = nbrs(n), N = n * n, id = [], pieces = [], total = 0, seaCount = 0, i, k, j
    var stamp = new Int32Array(N)
    for (i = 0; i < N; i++) { id.push(-1); total += clues[i]; if (v[i] === SEA) seaCount++ }
    var bad = seaCount > N - total, mark = 0
    for (i = 0; i < N && !bad; i++) {
        if (v[i] !== LAND || id[i] >= 0) continue
        var p = { cells: [i], num: 0, nums: 0, libs: [] }, pid = pieces.length
        mark++
        id[i] = pid
        for (k = 0; k < p.cells.length; k++) {
            var x = p.cells[k], l = nb[x]
            if (clues[x] > 0) { p.num = clues[x]; p.nums++ }
            for (j = 0; j < l.length; j++) {
                var y = l[j]
                if (v[y] === LAND) { if (id[y] < 0) { id[y] = pid; p.cells.push(y) } }
                else if (v[y] === UNK && stamp[y] !== mark) { stamp[y] = mark; p.libs.push(y) }
            }
        }
        if (p.nums > 1 || (p.num && p.cells.length > p.num)) bad = true
        pieces.push(p)
    }
    return { n: n, nb: nb, v: v, id: id, pieces: pieces, total: total, seaCount: seaCount, bad: bad }
}

// Groups of sea squares that touch along a side, with the unknown squares next to each.
function seaGroups(c) {
    var N = c.n * c.n, seen = new Uint8Array(N), lib = new Int32Array(N), groups = [], i, k, j, mark = 0
    for (i = 0; i < N; i++) {
        if (c.v[i] !== SEA || seen[i]) continue
        var g = { cells: [i], libs: [] }
        mark++
        seen[i] = 1
        for (k = 0; k < g.cells.length; k++) {
            var l = c.nb[g.cells[k]]
            for (j = 0; j < l.length; j++) {
                var y = l[j]
                if (c.v[y] === SEA) { if (!seen[y]) { seen[y] = 1; g.cells.push(y) } }
                else if (c.v[y] === UNK && lib[y] !== mark) { lib[y] = mark; g.libs.push(y) }
            }
        }
        groups.push(g)
    }
    return groups
}

// ── deduction rules: each pushes { c: cell, v: LAND|SEA, why, refs } into out ──
function ruleDone(c, out) {                 // a finished island is walled in by sea
    c.pieces.forEach(function (p) {
        if (p.num && p.cells.length === p.num) p.libs.forEach(function (u) { out.push({ c: u, v: SEA, why: "done", refs: p.cells }) })
    })
}
function ruleBetween(c, out) {              // a square that would join two numbers (or make an island too big) is sea
    for (var u = 0; u < c.n * c.n; u++) {
        if (c.v[u] !== UNK) continue
        var ids = [], nums = 0, size = 1, num = 0, refs = []
        c.nb[u].forEach(function (y) {
            if (c.v[y] !== LAND || ids.indexOf(c.id[y]) >= 0) return
            ids.push(c.id[y]); refs.push(y)
            var p = c.pieces[c.id[y]]
            size += p.cells.length
            if (p.num) { nums++; num = p.num }
        })
        if (ids.length > 1 && (nums > 1 || (num && size > num))) out.push({ c: u, v: SEA, why: "between", refs: refs })
    }
}
function rulePool(c, out) {                 // a 2 x 2 block can't be all sea
    var n = c.n, v = c.v
    for (var r = 0; r < n - 1; r++) for (var q = 0; q < n - 1; q++) {
        var a = r * n + q, sea = 0, unk = -1, u = 0, k, x
        for (k = 0; k < 4; k++) {
            x = k === 0 ? a : k === 1 ? a + 1 : k === 2 ? a + n : a + n + 1
            if (v[x] === SEA) sea++; else if (v[x] === UNK) { u++; unk = x }
        }
        if (sea === 4) { c.bad = true; return }
        if (sea === 3 && u === 1) out.push({ c: unk, v: LAND, why: "pool", refs: [a, a + 1, a + n, a + n + 1].filter(function (m) { return m !== unk }) })
    }
}
function ruleOnly(c, out) {                 // an island that is not finished and has one way to grow must go that way
    c.pieces.forEach(function (p) {
        if (p.num && p.cells.length === p.num) return
        if (p.libs.length === 0) c.bad = true
        else if (p.libs.length === 1) out.push({ c: p.libs[0], v: LAND, why: "only", refs: p.cells })
    })
}
// Squares no island can reach in its remaining size are sea; an island that can't grow enough, or a loose island
// square no number can reach, is a contradiction.
// With plain set, islands in the way don't count: only the distance does.
function farRule(c, out, plain) {
    var N = c.n * c.n, reach = new Uint8Array(N), dist = new Int16Array(N), seen = new Int32Array(N), i, pi, pieces = c.pieces
    for (pi = 0; pi < pieces.length; pi++) {
        var p = pieces[pi]
        if (!p.num) continue
        var queue = p.cells.slice(), k, j, grown = 0, joined = {}, stamp = pi + 1, room = p.num - p.cells.length
        for (k = 0; k < queue.length; k++) { dist[queue[k]] = 0; seen[queue[k]] = stamp; reach[queue[k]] = 1 }
        for (k = 0; k < queue.length; k++) {
            var x = queue[k]
            if (dist[x] >= room) continue
            var l = c.nb[x]
            for (j = 0; j < l.length; j++) {
                var y = l[j]
                if (seen[y] === stamp || c.v[y] === SEA) continue
                if (!plain) {
                    if (c.v[y] === LAND && c.id[y] !== pi && pieces[c.id[y]].num) continue
                    if (c.v[y] === UNK) {
                        var blocked = false, l2 = c.nb[y]
                        for (var m = 0; m < l2.length; m++) { var z = l2[m]; if (c.v[z] === LAND && c.id[z] !== pi && pieces[c.id[z]].num) { blocked = true; break } }
                        if (blocked) continue
                    }
                }
                seen[y] = stamp; dist[y] = dist[x] + 1; reach[y] = 1; queue.push(y)
                if (c.v[y] === UNK) grown++
                else if (c.id[y] !== pi && !joined[c.id[y]]) { joined[c.id[y]] = true; grown += pieces[c.id[y]].cells.length }   // a loose island piece it can join
            }
        }
        if (p.cells.length + grown < p.num) c.bad = true
    }
    for (i = 0; i < N; i++) {
        if (reach[i]) continue
        if (c.v[i] === LAND) { c.bad = true; return }
        if (c.v[i] === UNK) out.push({ c: i, v: SEA, why: "far", refs: [] })
    }
}
function ruleFar(c, out) { farRule(c, out, true) }
function ruleBlocked(c, out) { farRule(c, out, false) }
function ruleExit(c, out) {                 // the sea has to stay in one piece, so a group needs a way to grow
    var groups = seaGroups(c)
    if (!groups.length) return
    if (groups.length > 1 && c.seaCount === c.n * c.n - c.total) { c.bad = true; return }
    if (groups.length === 1 && c.seaCount === c.n * c.n - c.total) return
    groups.forEach(function (g) {
        if (g.libs.length === 0) c.bad = true
        else if (g.libs.length === 1) out.push({ c: g.libs[0], v: SEA, why: "exit", refs: g.cells })
    })
}
function ruleFull(c, out) {                 // all the sea is placed: the rest is island
    if (c.seaCount !== c.n * c.n - c.total) return
    for (var i = 0; i < c.n * c.n; i++) if (c.v[i] === UNK) out.push({ c: i, v: LAND, why: "full", refs: [] })
}
// A square that would cut the sea in two if it were island is sea (an articulation point of the squares that are not
// island, with sea on the far side of it).
function ruleWall(c, out) {
    var N = c.n * c.n, first = -1, i, t = 0, disc = [], low = [], seaIn = [], cut = []
    for (i = 0; i < N; i++) if (c.v[i] === SEA) { first = i; break }
    if (first < 0) return
    for (i = 0; i < N; i++) { disc.push(0); low.push(0); seaIn.push(0); cut.push(false) }
    function dfs(u) {
        disc[u] = low[u] = ++t
        seaIn[u] = c.v[u] === SEA ? 1 : 0
        var l = c.nb[u]
        for (var k = 0; k < l.length; k++) {
            var y = l[k]
            if (c.v[y] === LAND) continue
            if (!disc[y]) {
                dfs(y)
                seaIn[u] += seaIn[y]
                if (low[y] < low[u]) low[u] = low[y]
                if (u !== first && low[y] >= disc[u] && seaIn[y] > 0) cut[u] = true
            } else if (disc[y] < low[u]) low[u] = disc[y]
        }
    }
    dfs(first)
    if (seaIn[first] < c.seaCount) { c.bad = true; return }
    for (i = 0; i < N; i++) if (cut[i] && c.v[i] === UNK) out.push({ c: i, v: SEA, why: "wall", refs: [] })
}

var RULES1 = [ruleDone, ruleBetween, rulePool, ruleOnly, ruleFar, ruleExit]
var RULES2 = RULES1.concat([ruleBlocked, ruleFull, ruleWall])

// The deductions of the first rule that finds any: { bad: true } on a contradiction, else a list (maybe empty).
function step(n, clues, v, lvl) {
    var c = analyse(n, clues, v), rules = lvl > 1 ? RULES2 : RULES1
    for (var i = 0; i < rules.length && !c.bad; i++) {
        var out = []
        rules[i](c, out)
        if (c.bad) break
        if (out.length) return out
    }
    if (c.bad) return { bad: true }
    return lvl > 2 ? trials(n, clues, v, lvl) : []
}

// Tries a value on every unknown square: if the rules then break, the other value is right. Up to lvl 2.5 the simple
// rules do the following, from 3 on all of them.
function trials(n, clues, v, lvl) {
    var found = []
    for (var u = 0; u < n * n; u++) {
        if (v[u] !== UNK) continue
        for (var val = 0; val < 2; val++) {
            var w = v.slice()
            w[u] = val
            if (!propagate(n, clues, w, lvl > 2.5 ? 2 : 1)) { found.push({ c: u, v: 1 - val, why: "trial", refs: [] }); break }
        }
    }
    return found
}

// Applies deductions until none is left; false when the position is a contradiction. All the rules run on each look at
// the position (what one finds holds for the others too), which is quicker than one rule at a time.
function propagate(n, clues, v, lvl) {
    var rules = lvl > 1 ? RULES2 : RULES1
    for (;;) {
        var c = analyse(n, clues, v), out = [], i
        for (i = 0; i < rules.length && !c.bad; i++) rules[i](c, out)
        if (c.bad) return false
        if (!out.length && lvl > 2) out = trials(n, clues, v, lvl)
        if (!out.length) return true
        for (i = 0; i < out.length; i++) {
            if (v[out[i].c] === UNK) v[out[i].c] = out[i].v
            else if (v[out[i].c] !== out[i].v) return false
        }
    }
}

// true when v (no unknowns) is a correct sea: one number per island, right sizes, one sea, no pool
function valid(n, clues, v) {
    var c = analyse(n, clues, v), i
    if (c.bad) return false
    for (i = 0; i < n * n; i++) if (v[i] === UNK) return false
    if (c.pieces.some(function (p) { return p.nums !== 1 || p.cells.length !== p.num })) return false
    if (c.seaCount !== n * n - c.total) return false
    var g = seaGroups(c)
    if (g.length !== 1) return false
    for (i = 0; i < c.n * c.n; i++) {
        if (i % n < n - 1 && i < n * (n - 1) && v[i] + v[i + 1] + v[i + n] + v[i + n + 1] === 4) return false
    }
    return true
}

function zeros(n) { return range(n * n).map(function () { return 0 }) }

function startV(n, clues) {
    var v = []
    for (var i = 0; i < n * n; i++) v.push(clues[i] > 0 ? LAND : UNK)
    return v
}

// ── solving ──
// Counts solutions up to `limit` by propagation and, when guess is on, by trying both values of a square.
// lvl 1 uses the simple rules, 2 adds the blocked-reach, sea-count and sea-cut rules, 2.5 also tries a value on every
// unknown square and keeps the other one when the simple rules then break, 3 does that with all the rules. budget caps the guesses (aborted: true when it ran out).
// ms, when given, also stops the guessing after that many milliseconds (so a slice of the generator stays short).
// Without guessing, count is -1 when the rules alone can not finish.
function solve(n, clues, lvl, guess, limit, budget, ms) {
    var res = { count: 0, aborted: false, sol: null, sol2: null }, nodes = 0, stop = ms ? Date.now() + ms : 0
    function pick(v) {
        var c = analyse(n, clues, v), best = -1, bestLibs = 99, i
        c.pieces.forEach(function (p) {
            if (p.num && p.cells.length < p.num && p.libs.length < bestLibs) { bestLibs = p.libs.length; best = p.libs[0] }
        })
        if (best >= 0) return best
        for (i = 0; i < v.length; i++) if (v[i] === UNK) return i
        return -1
    }
    function go(v) {
        if (res.count >= limit || res.aborted) return
        if (!propagate(n, clues, v, lvl)) return
        var u = pick(v)
        if (u < 0) {
            if (valid(n, clues, v)) { res.count++; if (!res.sol) res.sol = v.slice(); else if (!res.sol2) res.sol2 = v.slice() }
            return
        }
        if (!guess) { res.count = -1; return }
        if (++nodes > budget || (stop && Date.now() > stop)) { res.aborted = true; return }
        var a = v.slice(), b = v.slice()
        a[u] = LAND; b[u] = SEA
        go(a); go(b)
    }
    go(startV(n, clues))
    return res
}

// The level a puzzle needs: "easy" (simple rules), "medium" (also the blocked-reach, sea-count and sea-cut rules, and
// trying a value that the simple rules show to be wrong), "hard" (needs more than that: trying a value and following it
// with the bigger rules, or guessing),
// or "" when it is not uniquely solvable (or too slow to tell).
function rate(n, clues) {
    var r = solve(n, clues, 1, false, 1, 0)
    if (r.count === 1) return "easy"
    r = solve(n, clues, 2.5, false, 1, 0)
    if (r.count === 1) return "medium"
    r = solve(n, clues, 3, true, 2, 120)
    return r.count === 1 && !r.aborted ? "hard" : ""
}

// The same for a puzzle already known to be unique: no need to try values to see that it is hard.
function rateUnique(n, clues) {
    if (solve(n, clues, 1, false, 1, 0).count === 1) return "easy"
    return solve(n, clues, 2.5, false, 1, 0).count === 1 ? "medium" : "hard"
}

// ── making puzzles ──
// A random layout: the sea grows from one square, never closing a 2 x 2 pool, until it is as big as it can get; then
// islands bigger than maxSize are broken up with more sea. The islands are the pieces of land left. Returns the
// solution (0 island, 1 sea), the island of every square and the island sizes, or null when it did not work out.
function layout(n, maxSize, rnd, k) {
    k = k || { merge: 0.5, grow: 0.5, ones: 0.9 }
    var nb = nbrs(n), N = n * n, sea = [], isl = [], sizes = [], i
    for (i = 0; i < N; i++) { sea.push(0); isl.push(-1) }
    // would shading x close a pool?
    function pools(x) {
        var r = Math.floor(x / n), c = x % n
        for (var dr = -1; dr <= 0; dr++) for (var dc = -1; dc <= 0; dc++) {
            var r0 = r + dr, c0 = c + dc
            if (r0 < 0 || c0 < 0 || r0 >= n - 1 || c0 >= n - 1) continue
            var a = r0 * n + c0
            if ((a === x || sea[a]) && (a + 1 === x || sea[a + 1]) && (a + n === x || sea[a + n]) && (a + n + 1 === x || sea[a + n + 1])) return true
        }
        return false
    }
    function grow(allowed) {                  // shades one more allowed square next to the sea; false when none fits
        var opts = []
        for (var x = 0; x < N; x++) {
            if (!sea[x] && allowed(x) && nb[x].some(function (y) { return sea[y] }) && !pools(x)) opts.push(x)
        }
        if (!opts.length) return false
        sea[opts[Math.floor(rnd() * opts.length)]] = 1
        return true
    }
    function pieces() {                       // the land pieces
        var out = [], k
        isl = isl.map(function () { return -1 })
        for (var x = 0; x < N; x++) {
            if (sea[x] || isl[x] >= 0) continue
            var cells = [x]
            isl[x] = out.length
            for (k = 0; k < cells.length; k++) nb[cells[k]].forEach(function (y) { if (!sea[y] && isl[y] < 0) { isl[y] = out.length; cells.push(y) } })
            out.push(cells)
        }
        return out
    }
    function seaJoined() {                    // is all the sea one piece?
        var start = sea.indexOf(1), seen = {}, queue = [start], k, total = sea.filter(function (x) { return x }).length
        seen[start] = true
        for (k = 0; k < queue.length; k++) nb[queue[k]].forEach(function (y) { if (sea[y] && !seen[y]) { seen[y] = true; queue.push(y) } })
        return queue.length === total
    }
    sea[Math.floor(rnd() * N)] = 1
    while (grow(function () { return true })) { /* until nothing fits */ }
    // Merge the small islands: a sea square between two or more islands joins them when the result is not too big and the
    // sea stays in one piece. Then grow the islands towards a wanted size (a mix of small and big, up to maxSize), taking
    // sea squares that touch no other island, while the land stays under about 45% of the board.
    var land = N - sea.filter(function (x) { return x }).length, cap = Math.round(N * (0.38 + rnd() * 0.08)), pass
    for (pass = 0; pass < 2; pass++) shuffle(range(N), rnd).forEach(function (x) {
        if (!sea[x] || land >= cap) return
        var ps = pieces(), total = 1, hit = []
        nb[x].forEach(function (y) { if (!sea[y] && hit.indexOf(isl[y]) < 0) { hit.push(isl[y]); total += ps[isl[y]].length } })
        if (hit.length < 2 || total > maxSize || rnd() > k.merge) return
        sea[x] = 0
        if (seaJoined()) land++; else sea[x] = 1
    })
    // Lone squares (islands of 1) are rare in real puzzles: join most of them to a neighbouring island, or give them a
    // sea square of their own, when the result is not too big and the sea stays in one piece.
    shuffle(pieces().filter(function (p) { return p.length === 1 }), rnd).forEach(function (p) {
        if (rnd() > k.ones) return
        var cell = p[0], ps = pieces(), opts = []
        nb[cell].forEach(function (y) {
            if (!sea[y]) return
            var hit = [], total = 2
            nb[y].forEach(function (z) {
                if (z !== cell && !sea[z] && hit.indexOf(isl[z]) < 0) { hit.push(isl[z]); total += ps[isl[z]].length }
            })
            if (hit.length < 2 && total <= maxSize) opts.push(y)
        })
        shuffle(opts, rnd)
        for (var q = 0; q < opts.length; q++) {
            sea[opts[q]] = 0
            if (seaJoined()) { land++; return }
            sea[opts[q]] = 1
        }
    })
    function wanted() {                       // 2..maxSize, favouring the middle sizes
        var r = rnd(), r2 = rnd()
        return Math.max(2, Math.min(maxSize, 2 + Math.floor((r + r2) / 2 * (maxSize - 1))))
    }
    shuffle(pieces(), rnd).forEach(function (cells) {
        if (rnd() > k.grow) return
        var target = wanted()
        while (cells.length < target && land < cap) {
            var inSet = {}
            cells.forEach(function (x) { inSet[x] = true })
            var opts = []
            cells.forEach(function (x) { nb[x].forEach(function (y) {
                if (sea[y] && opts.indexOf(y) < 0 && !nb[y].some(function (z) { return !sea[z] && !inSet[z] })) opts.push(y)
            }) })
            shuffle(opts, rnd)
            var done = false
            for (var q = 0; q < opts.length && !done; q++) {
                sea[opts[q]] = 0
                if (seaJoined()) { cells.push(opts[q]); land++; done = true } else sea[opts[q]] = 1
            }
            if (!done) break
        }
    })
    for (;;) {
        var big = pieces().filter(function (p) { return p.length > maxSize })
        if (!big.length) break
        var inBig = {}
        big.forEach(function (p) { p.forEach(function (x) { inBig[x] = true }) })
        if (!grow(function (x) { return inBig[x] })) return null
    }
    var all = pieces()
    if (all.length < 3) return null
    all.forEach(function (p) { sizes.push(p.length) })
    return { sol: sea, isl: isl, sizes: sizes }
}
function range(N) { var a = []; for (var i = 0; i < N; i++) a.push(i); return a }


// A puzzle with two solutions: the layout changes at a square where the other solution differs, so that one of them breaks.
// A sea square the other solution makes island joins the one island it touches (that number grows by one, up to maxSize)
// or, when it touches none, becomes an island of its own (a new "1"). An island square the other solution makes sea is
// dropped from its island (that number shrinks by one) when the island stays whole, no pool forms and the sea stays in
// one piece. false when no square qualifies.
function repair(n, lay, clues, other, maxSize, rnd) {
    var nb = nbrs(n), N = n * n, cands = [], x
    function joined(set, in2) {                // are the squares of `set` (those where in2 is true) one connected piece?
        var start = -1, total = 0, seen = {}, queue, k
        set.forEach(function (m, i) { if (in2(m)) { total++; if (start < 0) start = i } })
        if (start < 0) return true
        queue = [start]; seen[start] = true
        for (k = 0; k < queue.length; k++) nb[queue[k]].forEach(function (y) { if (in2(set[y]) && !seen[y]) { seen[y] = true; queue.push(y) } })
        return queue.length === total
    }
    function pool(w, x) {
        var r = Math.floor(x / n), c = x % n
        for (var dr = -1; dr <= 0; dr++) for (var dc = -1; dc <= 0; dc++) {
            var r0 = r + dr, c0 = c + dc
            if (r0 < 0 || c0 < 0 || r0 >= n - 1 || c0 >= n - 1) continue
            var a = r0 * n + c0
            if (w[a] === 1 && w[a + 1] === 1 && w[a + n] === 1 && w[a + n + 1] === 1) return true
        }
        return false
    }
    for (x = 0; x < N; x++) if (lay.sol[x] !== other[x]) cands.push(x)
    shuffle(cands, rnd)
    for (var q = 0; q < cands.length; q++) {
        x = cands[q]
        var w = lay.sol.slice(), ids = [], id = lay.isl[x], c
        if (lay.sol[x] === 1) {                // grow an island
            nb[x].forEach(function (y) { if (lay.sol[y] === 0 && ids.indexOf(lay.isl[y]) < 0) ids.push(lay.isl[y]) })
            if (ids.length > 1 || (ids.length === 1 && lay.sizes[ids[0]] >= maxSize)) continue
            w[x] = 0
            if (!joined(w, function (m) { return m === 1 })) continue
            lay.sol[x] = 0
            if (ids.length) {
                lay.isl[x] = ids[0]; lay.sizes[ids[0]]++
                for (c = 0; c < N; c++) if (clues[c] > 0 && lay.isl[c] === ids[0]) clues[c] = lay.sizes[ids[0]]
            } else { lay.isl[x] = lay.sizes.length; lay.sizes.push(1); clues[x] = 1 }
            return true
        }
        if (lay.sizes[id] < 2) continue        // shrink an island
        w[x] = 1
        if (pool(w, x) || !joined(w, function (m) { return m === 1 }) || !nb[x].some(function (y) { return w[y] === 1 })) continue
        var own = lay.isl.map(function (m, i) { return m === id && i !== x ? 0 : 1 })
        if (!joined(own, function (m) { return m === 0 })) continue
        lay.sol[x] = 1; lay.isl[x] = -1; lay.sizes[id]--
        var cells = []
        for (c = 0; c < N; c++) if (lay.isl[c] === id) { cells.push(c); clues[c] = 0 }
        clues[x] = 0
        clues[cells[Math.floor(rnd() * cells.length)]] = lay.sizes[id]
        return true
    }
    return false
}

// Is all the sea of the solution sol (1 sea, 0 island) one piece?
function seaOne(n, sol) {
    var nb = nbrs(n), start = sol.indexOf(1), seen = {}, queue = [start], k, total = 0
    sol.forEach(function (x) { if (x === 1) total++ })
    seen[start] = true
    for (k = 0; k < queue.length; k++) nb[queue[k]].forEach(function (y) { if (sol[y] === 1 && !seen[y]) { seen[y] = true; queue.push(y) } })
    return queue.length === total
}

// An island of 1 joined with the sea square y next to it (and the one island y touches, when the sizes allow it): the
// layout and numbers after that, or null when it does not work out (the sea would fall in two, or the island get too big).
function absorb(n, lay, clues, c, y, maxSize, rnd) {
    var nb = nbrs(n), others = [], N = n * n, i
    nb[y].forEach(function (z) { if (z !== c && lay.sol[z] === 0 && others.indexOf(lay.isl[z]) < 0) others.push(lay.isl[z]) })
    if (others.length > 1) return null
    var id = lay.isl[c], total = 2 + (others.length ? lay.sizes[others[0]] : 0)
    if (total > maxSize) return null
    var out = { sol: lay.sol.slice(), isl: lay.isl.slice(), sizes: lay.sizes.slice() }, nc = clues.slice(), cells = []
    out.sol[y] = 0
    if (!seaOne(n, out.sol)) return null
    out.isl[y] = id
    if (others.length) { for (i = 0; i < N; i++) if (out.isl[i] === others[0]) out.isl[i] = id; out.sizes[others[0]] = 0 }
    out.sizes[id] = total
    for (i = 0; i < N; i++) if (out.isl[i] === id) { cells.push(i); nc[i] = 0 }
    nc[cells[Math.floor(rnd() * cells.length)]] = total
    return { lay: out, clues: nc }
}

// One number per island, on a random square of it.
function numbers(n, lay, rnd) {
    var clues = [], cells = [], i
    for (i = 0; i < n * n; i++) clues.push(0)
    lay.isl.forEach(function (id, x) { if (id >= 0) (cells[id] = cells[id] || []).push(x) })
    cells.forEach(function (list, id) { clues[list[Math.floor(rnd() * list.length)]] = lay.sizes[id] })
    return clues
}

// Makes a puzzle in slices: step(ms) works for about ms and returns true when g.puzzle is ready.
// It keeps the first puzzle of the wanted level; after LEVELS[level].tries it settles for any puzzle it found.
function generator(n, level, rnd) {
    rnd = rnd || Math.random
    var lv = LEVELS[level] || LEVELS.medium, g = { n: n, puzzle: null }, lay = null, clues = null, placed = 0, tried = 0, fixes = 0, layouts = 0, last = null
    var f = Math.min(1, Math.pow(49 / (n * n), 1.7))      // big boards get fewer merged islands: those are slow to make unique
    var knobs = { merge: lv.merge * f, grow: lv.grow * f, ones: lv.ones }
    var oth, queue = null, pending = null, passes = 0, stage = "layout", fallback = null, fallDist = 9
    var rank = { easy: 0, medium: 1, hard: 2 }
    g.step = function (ms) {
        var end = Date.now() + ms
        do {
            if (stage === "layout") {
                layouts++
                if (layouts > 3000 && last) { g.puzzle = last; return true }      // hard stop: the last layout, whatever it rates
                if (layouts === 1000 && !fallback) rnd = Math.random          // a random source that never gives a layout: use a real one
                if (layouts === 40) knobs = { merge: 0, grow: 0, ones: 1 }          // not getting anywhere: plain small islands are easy to make unique
                lay = layout(n, lv.maxSize, rnd, knobs); placed = 0
                if (lay) stage = "place"
            } else if (stage === "place") {
                clues = numbers(n, lay, rnd)
                last = { n: n, clues: clues, sol: lay.sol }
                placed++; fixes = 0
                stage = "count"
            } else if (stage === "count" && level === "easy") {
                // Easy puzzles are solved by the simple rules alone: no need to count solutions. Where the rules get
                // stuck, change the layout there (the squares left unknown are where the numbers don't say enough).
                var v = startV(n, clues), nx = placed >= 6 ? "layout" : "place"
                var left = []
                if (!propagate(n, clues, v, 1)) stage = nx
                else {
                    v.forEach(function (x, i) { if (x === UNK) left.push(i) })
                    if (!left.length) { stage = "ones"; queue = null; pending = null; passes = 0 }
                    else {
                        var oth2 = lay.sol.slice()
                        left.forEach(function (i) { oth2[i] = 1 - oth2[i] })
                        if (fixes++ < lv.repairs && repair(n, lay, clues, oth2, lv.maxSize, rnd)) stage = "count"
                        else stage = nx
                    }
                }
            } else if (stage === "count") {      // how many solutions? two: add an island of its own where they differ
                var two = solve(n, clues, 2, true, 2, lv.budget, 35), next = placed >= 6 ? "layout" : "place"
                if (two.aborted || two.count < 1) stage = next
                else if (two.count === 1) { stage = "ones"; queue = null; pending = null; passes = 0 }
                else if (fixes++ < lv.repairs && (oth = two.sol.join("") === lay.sol.join("") ? two.sol2 : two.sol) && repair(n, lay, clues, oth, lv.maxSize, rnd)) stage = "count"
                else stage = next
            } else if (stage === "ones") {
                // Real puzzles have few islands of 1: join some to a neighbouring square while the puzzle stays unique
                // (one try per slice).
                if (!pending) {
                    var cnt = 0, one = 0
                    clues.forEach(function (x) { if (x) { cnt++; if (x === 1) one++ } })
                    if (queue && !queue.length && passes < 1) { passes++; queue = null }
                    if (!queue) queue = shuffle(range(n * n).filter(function (x) { return clues[x] === 1 }), rnd)
                    var c1 = -1
                    while (queue.length && c1 < 0) { c1 = queue.pop(); if (clues[c1] !== 1) c1 = -1 }
                    if (c1 < 0 || one <= Math.floor(cnt * 0.16)) stage = "rate"
                    else pending = { c: c1, opts: shuffle(nbrs(n)[c1].filter(function (y) { return lay.sol[y] === 1 }), rnd) }
                } else if (!pending.opts.length) pending = null
                else {
                    var ab = absorb(n, lay, clues, pending.c, pending.opts.pop(), lv.maxSize, rnd)
                    var uq = !ab ? null : level === "easy" ? solve(n, ab.clues, 1, false, 1, 0) : solve(n, ab.clues, 2, true, 2, lv.budget, 35)
                    if (uq && uq.count === 1 && !uq.aborted) { lay = ab.lay; clues = ab.clues; pending = null }
                }
            } else {
                var got = rateUnique(n, clues)
                tried++
                if (got) {
                    var cn = 0, on = 0
                    clues.forEach(function (x) { if (x) { cn++; if (x === 1) on++ } })
                    // the wanted level first, then not too many islands of 1
                    var d = Math.abs(rank[got] - rank[level]) * 2 + (on > Math.max(1, Math.floor(cn * 0.25)) ? 1 : 0)
                    var found = { n: n, clues: clues.slice(), sol: lay.sol.slice() }
                    if (d === 0) { g.puzzle = found; return true }
                    if (!fallback || d < fallDist) { fallDist = d; fallback = found }
                }
                if (tried >= lv.tries * (n < 7 ? 10 : 1) && fallback) { g.puzzle = fallback; return true }
                if (layouts > 400 && fallback) { g.puzzle = fallback; return true }
                stage = placed >= 6 ? "layout" : "place"
            }
        } while (Date.now() <= end)
        return false
    }
    return g
}

function generate(n, level, rnd) {
    var g = generator(n, level, rnd)
    while (!g.step(1000)) { /* keep going */ }
    return g.puzzle
}

// ── playing ──
function encode(st) { return st.join("") }
function decode(s) { return s.split("").map(Number) }

// The solver position of the player's marks: sea marks are sea, dots and numbers island, the rest unknown.
function marksToV(n, clues, st) {
    return st.map(function (m, i) { return clues[i] > 0 || m === 2 ? LAND : m === 1 ? SEA : UNK })
}

// true when the sea marks alone make a correct puzzle (everything not shaded counts as island)
function isSolved(n, clues, st) {
    return valid(n, clues, st.map(function (m) { return m === 1 ? SEA : LAND }))
}

// The squares inside 2 x 2 blocks of sea marks.
function pools(n, st) {
    var out = {}
    for (var i = 0; i < n * (n - 1); i++) {
        if (i % n < n - 1 && st[i] === 1 && st[i + 1] === 1 && st[i + n] === 1 && st[i + n + 1] === 1) {
            out[i] = out[i + 1] = out[i + n] = out[i + n + 1] = true
        }
    }
    return Object.keys(out).map(Number)
}

// For each numbered square: how many island squares (numbers and dots) are joined to it.
function islandSizes(n, clues, st) {
    var nb = nbrs(n), out = [], seen = {}, i
    for (i = 0; i < n * n; i++) out.push(0)
    for (i = 0; i < n * n; i++) {
        if (clues[i] <= 0 || seen[i]) continue
        var cells = [i], k
        seen[i] = true
        for (k = 0; k < cells.length; k++) nb[cells[k]].forEach(function (y) {
            if (!seen[y] && (clues[y] > 0 || st[y] === 2)) { seen[y] = true; cells.push(y) }
        })
        cells.forEach(function (x) { if (clues[x] > 0) out[x] = cells.length })
    }
    return out
}

// Fills in what the automatic options allow, without touching a marked square or one in `keep`:
// dots: squares that must be island (the only way an island can grow, a pool to avoid, the sea all placed);
// walls: the squares around a finished island are sea.
function autoMark(n, clues, st, dots, walls, keep) {
    var out = st.slice(), changed = true, rules = []
    if (walls) rules.push(ruleDone)
    if (dots) rules.push(ruleOnly, rulePool, ruleFull)
    if (!rules.length) return out
    while (changed) {
        changed = false
        var c = analyse(n, clues, marksToV(n, clues, out))
        if (c.bad) break
        rules.forEach(function (rule) {
            var list = []
            rule(c, list)
            if (c.bad) return
            list.forEach(function (d) {
                if (out[d.c] === 0 && !clues[d.c] && !(keep && keep[d.c])) { out[d.c] = d.v === SEA ? 1 : 2; changed = true }
            })
        })
        if (c.bad) break
    }
    return out
}

// The squares as the board shows them: the player's marks pm plus what the automatic options add, worked out from the player's
// marks alone, so a square that was only on its way through a tap cycle leaves nothing behind. A 3 shows as empty.
function display(n, clues, pm, dots, walls) {
    return autoMark(n, clues, pm, dots, walls, null).map(function (m) { return m === 3 ? 0 : m })
}

// A hint for the player's marks st:
//   { kind: "wrong", cell }  a mark that disagrees with the solution
//   { kind: "deduce", cell, val (0 island, 1 sea), why, refs }  the next step the numbers force
//   { kind: "reveal", cell, val }  nothing simple is left: the solution's value for one square
//   { kind: "done" }  every square is marked
function hint(n, clues, sol, st) {
    var i
    for (i = 0; i < n * n; i++) {
        if (!clues[i] && ((st[i] === 1 && sol[i] === LAND) || (st[i] === 2 && sol[i] === SEA))) return { kind: "wrong", cell: i }
    }
    var s = step(n, clues, marksToV(n, clues, st), 3)
    if (!s.bad && s.length) return { kind: "deduce", cell: s[0].c, val: s[0].v, why: s[0].why, refs: s[0].refs }
    for (i = 0; i < n * n; i++) if (!clues[i] && st[i] === 0) return { kind: "reveal", cell: i, val: sol[i] }
    return { kind: "done" }
}

// true when o is a saved game in progress that makes sense
function validGame(o, sizes) {
    if (sizes.indexOf(o.n) < 0 || !LEVELS[o.diff]) return false
    var N = o.n * o.n, i
    if (!Array.isArray(o.clues) || o.clues.length !== N || !Array.isArray(o.sol) || o.sol.length !== N) return false
    for (i = 0; i < N; i++) {
        if (!(o.clues[i] >= 0 && o.clues[i] <= N && Math.floor(o.clues[i]) === o.clues[i])) return false
        if (o.sol[i] !== 0 && o.sol[i] !== 1) return false
    }
    if (typeof o.st !== "string" || !/^[0123]*$/.test(o.st) || o.st.length !== N) return false
    if (!Array.isArray(o.hist) || o.hist.some(function (h) { return typeof h !== "string" || !/^[0123]*$/.test(h) || h.length !== N })) return false
    for (i = 0; i < N; i++) if (o.clues[i] > 0 && o.st[i] !== "0") return false
    return valid(o.n, o.clues, o.sol)
}

if (typeof module !== "undefined") module.exports = { repair: repair, LEVELS: LEVELS, nbrs: nbrs, step: step, propagate: propagate, valid: valid, solve: solve, rate: rate, layout: layout,
    numbers: numbers, generator: generator, generate: generate, encode: encode, decode: decode, marksToV: marksToV, isSolved: isSolved, pools: pools,
    islandSizes: islandSizes, autoMark: autoMark, display: display, hint: hint, validGame: validGame, startV: startV, zeros: zeros }
