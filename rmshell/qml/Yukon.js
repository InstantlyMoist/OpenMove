.pragma library
// Yukon solitaire rules. A card is {r: 1..13, s: 0..3, up: bool}. Suits: 0 spades, 1 hearts, 2 diamonds, 3 clubs.
function red(c) { return c.s === 1 || c.s === 2 }
function copy(x) { return JSON.parse(JSON.stringify(x)) }
// 52 cards in 7 columns: column 1 has one face-up card; columns 2-7 have k-1 face-down cards and 5 face-up.
function deal(d) {
    var tab = [], p = 0
    for (var k = 0; k < 7; k++) {
        var n = k === 0 ? 1 : k + 5, faceUp = k === 0 ? 1 : 5, col = []
        for (var m = 0; m < n; m++) { var c = d[p]; p++; col.push({ r: c.r, s: c.s, up: m >= n - faceUp }) }
        tab.push(col)
    }
    return tab
}
function flip(col) { if (col.length && !col[col.length - 1].up) col[col.length - 1].up = true }
// col[i..] is a legal run: all face up, each card one rank lower and of the other colour than the one above it
function runFrom(col, i) {
    if (!col || i < 0 || i >= col.length || !col[i].up) return false
    for (var k = i; k < col.length - 1; k++)
        if (col[k + 1].r !== col[k].r - 1 || red(col[k + 1]) === red(col[k])) return false
    return true
}
// a run may start on a card one rank higher of the other colour; an empty column takes only a King
function canPlaceOnCol(card, col) {
    if (!col.length) return card.r === 13
    var t = col[col.length - 1]
    return t.r === card.r + 1 && red(t) !== red(card)
}
// foundation f holds suit f, built up from Ace
function canFound(card, pile) {
    if (!pile.length) return card.r === 1
    var t = pile[pile.length - 1]
    return t.s === card.s && t.r === card.r - 1
}
// Move col[i..] from column src to column dst. In Yukon any face-up card moves with everything on top of it,
// in order or not; only the bottom card must fit. Returns new tab or null.
function moveToCol(tab, src, i, dst) {
    if (src === dst || !tab[src] || i < 0 || i >= tab[src].length || !tab[src][i].up) return null
    var cards = copy(tab[src].slice(i))
    if (!canPlaceOnCol(cards[0], tab[dst])) return null
    var t = copy(tab)
    t[src] = t[src].slice(0, i)
    flip(t[src])
    t[dst] = t[dst].concat(cards)
    return t
}
// Move the top card of column src to its suit foundation. Returns {tab, found} or null.
function moveToFound(tab, found, src) {
    var col = tab[src]
    if (!col.length || !col[col.length - 1].up) return null
    var c = col[col.length - 1]
    if (!canFound(c, found[c.s])) return null
    var t = copy(tab), f = copy(found)
    t[src].pop()
    flip(t[src])
    f[c.s].push({ r: c.r, s: c.s, up: true })
    return { tab: t, found: f }
}
