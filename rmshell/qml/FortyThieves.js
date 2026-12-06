.pragma library
// Forty Thieves rules. A card is {r, s}. Two decks (104 cards): 10 tableau piles of 4 face up, 64 in the stock,
// 8 foundations. Tableau builds down by suit, one card at a time, and any card may fill an empty pile.
// Stock is turned one card at a time to the waste (no redeal); only the top waste card can be played.
// Foundations build up by suit from Ace; any empty foundation takes an Ace.
function copy(x) { return JSON.parse(JSON.stringify(x)) }
function deal(d) {                          // d: 104 shuffled {r, s}
    var tab = [], p = 0
    for (var k = 0; k < 10; k++) {
        tab.push([])
        for (var m = 0; m < 4; m++) { tab[k].push({ r: d[p].r, s: d[p].s }); p++ }
    }
    var stock = []
    for (var q = 40; q < 104; q++) stock.push({ r: d[q].r, s: d[q].s })
    return { tab: tab, stock: stock, waste: [], found: [[], [], [], [], [], [], [], []] }
}
function canTab(card, col) {
    if (!col.length) return true
    var t = col[col.length - 1]
    return t.s === card.s && card.r === t.r - 1
}
function canFound(card, pile) {
    if (!pile.length) return card.r === 1
    var t = pile[pile.length - 1]
    return t.s === card.s && t.r === card.r - 1
}
// src: {kind: "waste"} or {kind: "tab", c}; dst: {kind: "tab", c} or {kind: "found", f}
function topOf(g, src) {
    if (src.kind === "waste") return g.waste.length ? g.waste[g.waste.length - 1] : null
    var col = g.tab[src.c]
    return col.length ? col[col.length - 1] : null
}
function move(g, src, dst) {
    var card = topOf(g, src)
    if (!card) return null
    if (dst.kind === "tab") {
        if (src.kind === "tab" && src.c === dst.c) return null
        if (!canTab(card, g.tab[dst.c])) return null
    } else if (!canFound(card, g.found[dst.f])) return null
    var n = copy(g)
    if (src.kind === "waste") n.waste.pop(); else n.tab[src.c].pop()
    if (dst.kind === "tab") n.tab[dst.c].push(card); else n.found[dst.f].push(card)
    return n
}
function drawStock(g) {
    if (!g.stock.length) return null
    var n = copy(g)
    n.waste.push(n.stock.pop())
    return n
}
function won(g) { return g.found.every(function(f) { return f.length === 13 }) }
