.pragma library
// Mahjong solitaire rules. A tile is {l, r, c, f, gone}: layer, row, column, face. A tile is free when nothing lies
// on top of it and its left or right neighbour (same layer and row) is gone. Two free tiles with the same face match.
function layout() {
    var p = [], r, c
    for (r = 0; r < 8; r++) for (c = 0; c < 6; c++) p.push({ l: 0, r: r, c: c })
    for (r = 1; r < 7; r++) for (c = 1; c < 5; c++) p.push({ l: 1, r: r, c: c })
    for (r = 2; r < 6; r++) for (c = 2; c < 4; c++) p.push({ l: 2, r: r, c: c })
    return p                                  // 48 + 24 + 8 = 80
}
function covered(t, list) { return list.some(function(o) { return !o.gone && o.l === t.l + 1 && o.r === t.r && o.c === t.c }) }
function sideFree(t, list) {
    var left = list.some(function(o) { return !o.gone && o.l === t.l && o.r === t.r && o.c === t.c - 1 }),
        right = list.some(function(o) { return !o.gone && o.l === t.l && o.r === t.r && o.c === t.c + 1 })
    return !left || !right
}
function free(t, list) { return !t.gone && !covered(t, list) && sideFree(t, list) }
function remaining(list) { return list.filter(function(t) { return !t.gone }).length }
// a matching pair of free tiles as [indexA, indexB], or null
function findPair(list) {
    var seen = {}
    for (var i = 0; i < list.length; i++) {
        if (!free(list[i], list)) continue
        var f = list[i].f
        if (seen[f] !== undefined) return [seen[f], i]
        seen[f] = i
    }
    return null
}
// "play" | "won" | "stuck" (tiles left but no free matching pair: shuffle or start again)
function status(list) {
    if (remaining(list) === 0) return "won"
    return findPair(list) ? "play" : "stuck"
}
// A pair to take next: { a, b, win, freed } (tile indices; freed = tiles it frees up) or null when no free matching pair exists.
// Capped depth-first search that tries, at every step, the pairs that free the most tiles first. win is true when a line
// clearing the whole board was found through the pair; false when the search cap ran out (the pair that frees the most
// tiles is then suggested without claiming a win).
function hint(list, limit) {
    limit = limit || 2000
    var n = list.length, key = {}, i
    for (i = 0; i < n; i++) key[list[i].l + "," + list[i].r + "," + list[i].c] = i
    var cover = [], left = [], right = [], alive = []
    function at(l, r, c) { var v = key[l + "," + r + "," + c]; return v === undefined ? -1 : v }
    for (i = 0; i < n; i++) {
        var t = list[i]
        cover.push(at(t.l + 1, t.r, t.c)); left.push(at(t.l, t.r, t.c - 1)); right.push(at(t.l, t.r, t.c + 1)); alive.push(!t.gone)
    }
    function isFree(k) {
        return alive[k] && (cover[k] < 0 || !alive[cover[k]]) && (left[k] < 0 || !alive[left[k]] || right[k] < 0 || !alive[right[k]])
    }
    function freeList() { var out = []; for (var k = 0; k < n; k++) if (isFree(k)) out.push(k); return out }
    function pairsOf(fl) {
        var out = [], byFace = {}
        fl.forEach(function(k) { (byFace[list[k].f] = byFace[list[k].f] || []).push(k) })
        for (var f in byFace) {
            var g = byFace[f]
            for (var x = 0; x < g.length; x++) for (var y = x + 1; y < g.length; y++) out.push([g[x], g[y]])
        }
        // a pair that frees the most tiles first, higher layers first among equals
        out.forEach(function(p) {
            var before = fl.length
            alive[p[0]] = false; alive[p[1]] = false
            p.freed = freeList().length + 2 - before
            alive[p[0]] = true; alive[p[1]] = true
            p.layer = list[p[0]].l + list[p[1]].l
        })
        out.sort(function(u, v) { return v.freed - u.freed || v.layer - u.layer })
        return out
    }
    var seen = {}, nodes = 0, over = false, left0 = alive.filter(function(x) { return x }).length
    function dfs(remaining) {
        if (remaining === 0) return true
        var k = alive.map(function(x) { return x ? "1" : "0" }).join("")
        if (seen[k]) return false
        seen[k] = true
        if (++nodes > limit) { over = true; return false }
        var ps = pairsOf(freeList())
        for (var q = 0; q < ps.length; q++) {
            alive[ps[q][0]] = false; alive[ps[q][1]] = false
            var ok = dfs(remaining - 2)
            alive[ps[q][0]] = true; alive[ps[q][1]] = true
            if (ok) return true
            if (over) return false
        }
        return false
    }
    var first = pairsOf(freeList())
    if (!first.length) return null
    for (i = 0; i < first.length; i++) {
        alive[first[i][0]] = false; alive[first[i][1]] = false
        var won = dfs(left0 - 2)
        alive[first[i][0]] = true; alive[first[i][1]] = true
        if (won) return { a: first[i][0], b: first[i][1], win: true, freed: first[i].freed }
        if (over) break
    }
    return { a: first[0][0], b: first[0][1], win: false, freed: first[0].freed }
}
if (typeof module !== "undefined") module.exports = { layout: layout, free: free, remaining: remaining, findPair: findPair, status: status, hint: hint }
