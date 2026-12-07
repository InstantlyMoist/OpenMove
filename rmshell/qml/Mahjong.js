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
if (typeof module !== "undefined") module.exports = { layout: layout, free: free, remaining: remaining, findPair: findPair, status: status }
