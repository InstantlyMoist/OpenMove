.pragma library
// Baker's Dozen rules. A card is {r, s}. 52 cards in 13 piles of 4, all face up.
// Only the top card of a pile can move: onto a pile whose top card is one rank higher (any suit), or to the
// foundation of its suit. Foundations build up from Ace to King. An emptied pile stays empty.
function copy(x) { return JSON.parse(JSON.stringify(x)) }
function deal(d) {                           // d: 52 shuffled {r, s}
    var tab = [], p = 0
    for (var k = 0; k < 13; k++) {
        tab.push([])
        for (var m = 0; m < 4; m++) { tab[k].push({ r: d[p].r, s: d[p].s }); p++ }
    }
    return { tab: tab, found: [[], [], [], []] }
}
function canTab(card, col) {
    return col.length > 0 && card.r === col[col.length - 1].r - 1
}
function canFound(card, pile) {
    if (!pile.length) return card.r === 1
    return pile[pile.length - 1].r === card.r - 1
}
// src: column index; dst: {kind: "tab", c} or {kind: "found", f} where f is the suit index
function move(g, src, dst) {
    var col = g.tab[src]
    if (!col.length) return null
    var card = col[col.length - 1]
    if (dst.kind === "tab") {
        if (dst.c === src || !canTab(card, g.tab[dst.c])) return null
    } else {
        if (dst.f !== card.s || !canFound(card, g.found[dst.f])) return null
    }
    var n = copy(g)
    n.tab[src].pop()
    if (dst.kind === "tab") n.tab[dst.c].push(card); else n.found[dst.f].push(card)
    return n
}
function won(g) {
    var total = 0
    for (var f = 0; f < 4; f++) total += g.found[f].length
    return total === 52
}
