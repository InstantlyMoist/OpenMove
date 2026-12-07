.pragma library
// Pyramid rules: 28 cards in 7 rows. A card is free when both cards covering it are gone. Kings (13) go alone, other
// cards go in pairs adding to 13 (A=1 ... Q=12). Pairs are free pyramid cards, or one free pyramid card and the waste
// top. The stock deals one card at a time to the waste; when it is empty the waste is turned over again, twice at most.
var MAX_PASSES = 2
function rowOf(i) { var r = 0, n = 0; while (n + r + 1 <= i) { n += r + 1; r++ } return r }
function free(pyr, i) {
    if (!pyr[i]) return false
    var r = rowOf(i)
    if (r === 6) return true
    var a = i + r + 1
    return !pyr[a] && !pyr[a + 1]
}
function remaining(pyr) { var n = 0; for (var i = 0; i < pyr.length; i++) if (pyr[i]) n++; return n }
// can card c (from the stock/waste) be removed alongside the pyramid right now?
function cardPlays(pyr, c) {
    if (c.r === 13) return true
    for (var i = 0; i < pyr.length; i++) if (free(pyr, i) && pyr[i].r + c.r === 13) return true
    return false
}
function pyramidMove(pyr) {
    var f = []
    for (var i = 0; i < pyr.length; i++) if (free(pyr, i)) { if (pyr[i].r === 13) return true; f.push(i) }
    for (var a = 0; a < f.length; a++) for (var b = a + 1; b < f.length; b++) if (pyr[f[a]].r + pyr[f[b]].r === 13) return true
    return false
}
// "play" | "won" | "stuck". Nothing but a removal changes the pyramid, so the game is stuck exactly when no removal
// is possible now or with any card the stock/waste can still bring to the waste top.
function status(pyr, stock, waste, passes) {
    if (remaining(pyr) === 0) return "won"
    if (pyramidMove(pyr)) return "play"
    var cand = stock.slice()
    if (waste.length) {
        if (passes < MAX_PASSES) cand = cand.concat(waste)   // a redeal brings every waste card round again
        else cand.push(waste[waste.length - 1])
    }
    for (var k = 0; k < cand.length; k++) if (cardPlays(pyr, cand[k])) return "play"
    return "stuck"
}
if (typeof module !== "undefined") module.exports = { rowOf: rowOf, free: free, remaining: remaining, cardPlays: cardPlays, status: status, MAX_PASSES: MAX_PASSES }
