.pragma library
// Hints for the small puzzle games that have no library of their own: Tower of Hanoi, Slide Puzzle, Code Breaker, Memory.

// ── Tower of Hanoi ──
// pegs: three arrays of disk numbers (bottom first, 1 = smallest). Optimal next move towards putting every disk on `target`:
// { from, to, disk } or null when everything is already there. The largest disk not yet on the target has to cross over;
// that needs the smaller disks parked on the third peg, so we recurse on them until the move that is possible right now.
function hanoiMove(pegs, target) {
    var where = {}, n = 0
    for (var p = 0; p < 3; p++) for (var k = 0; k < pegs[p].length; k++) { where[pegs[p][k]] = p; n = Math.max(n, pegs[p][k]) }
    function next(m, to) {
        var d = m
        while (d >= 1 && where[d] === to) d--
        if (d < 1) return null
        var from = where[d], aux = 3 - from - to
        for (var s = 1; s < d; s++) if (where[s] !== aux) return next(d - 1, aux)
        return { from: from, to: to, disk: d }
    }
    return next(n, target)
}
// Moves still needed for the optimal plan from this position (counts by following hanoiMove).
function hanoiLeft(pegs, target) {
    var cur = [pegs[0].slice(), pegs[1].slice(), pegs[2].slice()], cnt = 0, m
    while ((m = hanoiMove(cur, target)) && cnt < 100000) { cur[m.to].push(cur[m.from].pop()); cnt++ }
    return cnt
}

// ── Slide Puzzle ──
// t: tiles row-major, 0 = the gap, goal is 1..n*n-1 then the gap. Next move on a path to the solution found by
// weighted A* on the Manhattan distance (weight 1 = optimal for 3x3; heavier for bigger boards to stay quick), capped.
// Returns { pos, blank, tile, left }: tap the tile at `pos` to slide it into the gap at `blank`; left is the length of
// the plan found (-1 when the cap ran out and the move is just the best-looking one). Plans found are remembered, so
// following the hints never wanders.
var slidePlans = {}
function slideKey(t) { return t.join(",") }
function manhattan(t, n) {
    var h = 0
    for (var i = 0; i < t.length; i++) {
        var v = t[i]
        if (!v) continue
        h += Math.abs(Math.floor(i / n) - Math.floor((v - 1) / n)) + Math.abs(i % n - (v - 1) % n)
    }
    return h
}
function slideNeighbours(blank, n) {
    var r = Math.floor(blank / n), c = blank % n, out = []
    if (r > 0) out.push(blank - n)
    if (r < n - 1) out.push(blank + n)
    if (c > 0) out.push(blank - 1)
    if (c < n - 1) out.push(blank + 1)
    return out
}
function slideHint(t, n, limit) {
    limit = limit || (n <= 3 ? 20000 : 6000)
    var key0 = slideKey(t), blank0 = t.indexOf(0)
    var cached = slidePlans[key0]
    if (cached !== undefined && t[cached.pos] === cached.tile) return { pos: cached.pos, blank: blank0, tile: cached.tile, left: cached.left }
    var goalH = manhattan(t, n)
    if (goalH === 0) return null
    var w = n <= 3 ? 1 : n === 4 ? 2 : 10
    var heap = [], nodes = [], seen = {}
    function push(item) {
        heap.push(item)
        var i = heap.length - 1
        while (i > 0) {
            var p = (i - 1) >> 1
            if (heap[p].f <= heap[i].f) break
            var tmp = heap[p]; heap[p] = heap[i]; heap[i] = tmp; i = p
        }
    }
    function pop() {
        var top = heap[0], last = heap.pop()
        if (heap.length) {
            heap[0] = last
            var i = 0
            for (;;) {
                var l = 2 * i + 1, r = l + 1, m = i
                if (l < heap.length && heap[l].f < heap[m].f) m = l
                if (r < heap.length && heap[r].f < heap[m].f) m = r
                if (m === i) break
                var tmp = heap[m]; heap[m] = heap[i]; heap[i] = tmp; i = m
            }
        }
        return top
    }
    nodes.push({ t: t, g: 0, h: goalH, blank: blank0, par: -1, tile: -1, pos: -1 })
    seen[key0] = 0
    push({ f: w * goalH, id: 0 })
    var expanded = 0, bestId = 0
    while (heap.length && expanded < limit) {
        var cur = pop(), nd = nodes[cur.id]
        if (nd.h === 0) { bestId = cur.id; break }
        expanded++
        var nb = slideNeighbours(nd.blank, n)
        for (var i = 0; i < nb.length; i++) {
            var a = nd.t.slice(), v = a[nb[i]]
            a[nd.blank] = v; a[nb[i]] = 0
            var k = slideKey(a), g = nd.g + 1
            if (seen[k] !== undefined && seen[k] <= g) continue
            seen[k] = g
            nodes.push({ t: a, g: g, h: manhattan(a, n), blank: nb[i], par: cur.id, tile: v, pos: nb[i] })
            push({ f: g + w * nodes[nodes.length - 1].h, id: nodes.length - 1 })
        }
    }
    if (nodes[bestId].h !== 0 && heap.length) bestId = heap[0].id      // cap hit: follow the most promising branch
    var solvedPath = nodes[bestId].h === 0
    // walk back from the end of the best branch to the first step
    var chain = [], id = bestId
    while (nodes[id].par >= 0) { chain.push(id); id = nodes[id].par }
    if (!chain.length) return null
    chain.reverse()
    slidePlans = {}
    var prev = t
    for (var s2 = 0; s2 < chain.length; s2++) {
        slidePlans[slideKey(prev)] = { pos: nodes[chain[s2]].pos, tile: nodes[chain[s2]].tile, left: solvedPath ? chain.length - s2 : -1 }
        prev = nodes[chain[s2]].t
    }
    var first = nodes[chain[0]]
    return { pos: first.pos, blank: blank0, tile: first.tile, left: solvedPath ? chain.length : -1 }
}

// ── Code Breaker ──
function codeScore(secret, g) {
    var bl = 0, wh = 0, sc = [0, 0, 0, 0, 0, 0], gc = [0, 0, 0, 0, 0, 0], i
    for (i = 0; i < 4; i++) { if (g[i] === secret[i]) bl++; else { sc[secret[i]]++; gc[g[i]]++ } }
    for (var k = 0; k < 6; k++) wh += Math.min(sc[k], gc[k])
    return [bl, wh]
}
// A code that is consistent with every answer so far: had it been the secret, each earlier guess would have scored the
// same black and white pegs. guesses: [{ g, black, white }]. With dupes off only codes of four different colours qualify.
// Opens with a split like RRBB (or RBGY without repeats). Returns an array of four colour numbers, or null if none fits.
function codeHint(guesses, dupes) {
    if (!guesses.length) return dupes ? [0, 0, 1, 1] : [0, 1, 2, 3]
    for (var a = 0; a < 6; a++) for (var b = 0; b < 6; b++) for (var c = 0; c < 6; c++) for (var d = 0; d < 6; d++) {
        var code = [a, b, c, d]
        if (!dupes && (a === b || a === c || a === d || b === c || b === d || c === d)) continue
        var ok = true
        for (var i = 0; i < guesses.length && ok; i++) {
            var s = codeScore(code, guesses[i].g)
            if (s[0] !== guesses[i].black || s[1] !== guesses[i].white) ok = false
        }
        if (ok) return code
    }
    return null
}

// ── Memory ──
// cards: face of every card, seen[i]: card i has been turned up at least once, found[i]: already matched,
// pick: cards turned up right now (0 or 1 of them). Returns { a, b, kind } where kind is "pair" (a and b are a known
// match), "mate" (a is the known partner of the card turned up) or "unseen" (a is a card never seen, the best one to
// turn next); b is -1 unless kind is "pair". null when nothing can be suggested.
function memoryHint(cards, seen, found, pick) {
    var i, j
    if (pick.length === 1) {
        var p = pick[0]
        for (j = 0; j < cards.length; j++) if (j !== p && !found[j] && seen[j] && cards[j] === cards[p]) return { a: j, b: -1, kind: "mate" }
        for (j = 0; j < cards.length; j++) if (j !== p && !found[j] && !seen[j]) return { a: j, b: -1, kind: "unseen" }
        return null
    }
    if (pick.length > 1) return null
    for (i = 0; i < cards.length; i++) {
        if (found[i] || !seen[i]) continue
        for (j = i + 1; j < cards.length; j++) if (!found[j] && seen[j] && cards[j] === cards[i]) return { a: i, b: j, kind: "pair" }
    }
    for (i = 0; i < cards.length; i++) if (!found[i] && !seen[i]) return { a: i, b: -1, kind: "unseen" }
    return null
}
if (typeof module !== "undefined") module.exports = { hanoiMove: hanoiMove, hanoiLeft: hanoiLeft, slideHint: slideHint, manhattan: manhattan, codeScore: codeScore, codeHint: codeHint, memoryHint: memoryHint }
