.pragma library
// Accordion rules. The 52 cards are dealt one at a time into a row of piles. A pile may move onto the pile
// immediately to its left, or the pile three places to its left, when the two top cards match by rank or by suit.
// The whole pile moves and the piles to its right close up. A game is won when every card is in one pile.
function canMove(piles, i, j) {
    if (i < 0 || i >= piles.length || j < 0 || j >= piles.length) return false
    if (j !== i - 1 && j !== i - 3) return false
    var a = piles[i][piles[i].length - 1], b = piles[j][piles[j].length - 1]
    return a.r === b.r || a.s === b.s
}
// move pile i onto pile j. Returns new piles or null.
function move(piles, i, j) {
    if (!canMove(piles, i, j)) return null
    var n = piles.map(function(p) { return p.slice() })
    n[j] = n[j].concat(n[i])
    n.splice(i, 1)
    return n
}
function anyMove(piles) {
    for (var i = 0; i < piles.length; i++)
        if (canMove(piles, i, i - 1) || canMove(piles, i, i - 3)) return true
    return false
}
// "won" (one pile) | "stuck" (all 52 dealt, no pile can move) | "play" (a deal or a move is still possible)
function status(piles, dealt) {
    if (dealt >= 52 && piles.length === 1) return "won"
    if (dealt < 52) return "play"
    return anyMove(piles) ? "play" : "stuck"
}
if (typeof module !== "undefined") module.exports = { canMove: canMove, move: move, anyMove: anyMove, status: status }
