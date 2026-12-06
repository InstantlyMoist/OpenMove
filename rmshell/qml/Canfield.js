.pragma library
// Canfield rules. A card is {r, s}. 13-card reserve (only its top card is playable), 4 tableau piles of one card
// to start (build down, alternating colour; any card may fill an empty pile), a stock drawn one card at a time to
// the waste with unlimited redeals, and 4 foundations. The first card off the stock is the base card: it starts
// foundation 0, and its rank starts every foundation. Foundations build up by suit, King wraps to Ace, 13 cards each.
function copy(x) { return JSON.parse(JSON.stringify(x)) }
function red(c) { return c.s === 1 || c.s === 2 }
function nextRank(r) { return r === 13 ? 1 : r + 1 }
function deal(d) {                         // d: 52 shuffled {r, s}
    var res = [], tab = [], p = 0, i
    for (i = 0; i < 13; i++) { res.push({ r: d[p].r, s: d[p].s }); p++ }
    for (i = 0; i < 4; i++) { tab.push([{ r: d[p].r, s: d[p].s }]); p++ }
    var base = { r: d[p].r, s: d[p].s }; p++
    var stock = []
    for (; p < 52; p++) stock.push({ r: d[p].r, s: d[p].s })
    return { res: res, tab: tab, stock: stock, waste: [], found: [[base], [], [], []], base: base.r }
}
// the run col[i..] is all face up, counting down and alternating colour
function validRun(col, i) {
    if (!col || i < 0 || i >= col.length) return false
    for (var k = i; k < col.length - 1; k++)
        if (col[k + 1].r !== col[k].r - 1 || red(col[k + 1]) === red(col[k])) return false
    return true
}
function canTab(card, col) {
    if (!col.length) return true
    var t = col[col.length - 1]
    return red(t) !== red(card) && t.r === card.r + 1
}
function canFound(card, pile, baseRank) {
    if (!pile.length) return card.r === baseRank
    var t = pile[pile.length - 1]
    return t.s === card.s && card.r === nextRank(t.r) && pile.length < 13
}
// src: {kind: "waste"} | {kind: "res"} | {kind: "tab", c, i}
// dst: {kind: "tab", c} | {kind: "found", f}
function cardsOf(g, src) {
    if (src.kind === "waste") return g.waste.length ? [g.waste[g.waste.length - 1]] : []
    if (src.kind === "res") return g.res.length ? [g.res[g.res.length - 1]] : []
    if (src.kind === "tab" && validRun(g.tab[src.c], src.i)) return g.tab[src.c].slice(src.i)
    return []
}
function move(g, src, dst) {
    var cards = cardsOf(g, src)
    if (!cards.length) return null
    if (dst.kind === "found") {
        if (cards.length !== 1 || !canFound(cards[0], g.found[dst.f], g.base)) return null
    } else {
        if (src.kind === "tab" && src.c === dst.c) return null
        if (!canTab(cards[0], g.tab[dst.c])) return null
    }
    var n = copy(g)
    if (src.kind === "waste") n.waste.pop()
    else if (src.kind === "res") n.res.pop()
    else n.tab[src.c] = n.tab[src.c].slice(0, src.i)
    var moved = copy(cards)
    if (dst.kind === "found") n.found[dst.f] = n.found[dst.f].concat(moved)
    else n.tab[dst.c] = n.tab[dst.c].concat(moved)
    return n
}
function drawStock(g) {
    var n = copy(g)
    if (n.stock.length) { n.waste.push(n.stock.pop()); return n }
    if (!n.waste.length) return null
    n.stock = n.waste.slice().reverse()     // redeal the waste, keeping its order
    n.waste = []
    return n
}
function won(g) {
    var total = 0
    for (var f = 0; f < 4; f++) total += g.found[f].length
    return total === 52
}
