.pragma library
// TriPeaks geometry: 28 cards, rows of 3, 6, 9, 10. x in card-width units (0..9).
function layout() {
    var cards = [], p, c
    for (p = 0; p < 3; p++) cards.push({ row: 0, x: 3 * p + 1.5 })
    for (p = 0; p < 3; p++) { cards.push({ row: 1, x: 3 * p + 1 }); cards.push({ row: 1, x: 3 * p + 2 }) }
    for (p = 0; p < 3; p++) for (c = 0; c < 3; c++) cards.push({ row: 2, x: 3 * p + 0.5 + c })
    for (c = 0; c < 10; c++) cards.push({ row: 3, x: c })
    cards.forEach(function(a, i) {
        a.covers = []
        cards.forEach(function(b, j) { if (b.row === a.row + 1 && Math.abs(b.x - a.x) === 0.5) a.covers.push(j) })
    })
    return cards
}
function adjacent(a, b) { var d = Math.abs(a - b); return d === 1 || d === 12 }
function isFree(tab, geo, i) {
    if (!tab[i]) return false
    var cv = geo[i].covers
    for (var k = 0; k < cv.length; k++) if (tab[cv[k]]) return false
    return true
}
// Is a board card playable on the waste top card? (tab entries are {r,s} or null)
function anyMove(tab, geo, wtop) {
    if (!wtop) return false
    for (var i = 0; i < tab.length; i++) if (isFree(tab, geo, i) && adjacent(tab[i].r, wtop.r)) return true
    return false
}
// "play" | "won" | "stuck". Stuck needs an empty stock (a draw is always a legal move) and no card to play.
function status(tab, geo, stock, waste) {
    var left = 0
    for (var i = 0; i < tab.length; i++) if (tab[i]) left++
    if (left === 0) return "won"
    if (stock.length > 0) return "play"
    return anyMove(tab, geo, waste.length ? waste[waste.length - 1] : null) ? "play" : "stuck"
}
if (typeof module !== "undefined") module.exports = { layout: layout, adjacent: adjacent, isFree: isFree, anyMove: anyMove, status: status }
