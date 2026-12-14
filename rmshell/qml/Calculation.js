.pragma library
// Calculation rules. A game is {stock, hand, found, piles}. Cards are numbers 0..51 (suit * 13 + rank - 1).
// Four foundations start with an Ace, a 2, a 3 and a 4 and are built up by 1s, 2s, 3s and 4s, in any suit, up to a King
// (foundation f, counting from 0, goes through f+1, 2(f+1), 3(f+1) ... with the ranks wrapping round after the King).
// The stock is turned one card at a time into the hand; the hand card goes onto a foundation or any of the four waste
// piles. Only the top card of a waste pile can be played, and only onto a foundation.
// (rank and suit helpers: a rules module can't import Stuck.js and still load in the tests, so these two stay here)
function rk(v) { return v % 13 + 1 }
function su(v) { return Math.floor(v / 13) }
// the rank that foundation f wants as its i-th card (i = 0 is its starting card)
function want(f, i) { return ((f + 1) * (i + 1) - 1) % 13 + 1 }
// POS[f][r]: where rank r stands in foundation f's sequence
var POS = (function () {
    var p = []
    for (var f = 0; f < 4; f++) { p.push([0]); for (var i = 0; i < 13; i++) p[f][want(f, i)] = i }
    return p
})()
function top(a) { return a.length ? a[a.length - 1] : -1 }

// deck: the 52 cards in order. The first Ace, 2, 3 and 4 found start the foundations; the rest is the stock.
function deal(deck) {
    var found = [], stock = []
    for (var f = 0; f < 4; f++) found.push([])
    for (var i = 0; i < 52; i++) {
        var r = rk(deck[i])
        if (r <= 4 && !found[r - 1].length) found[r - 1].push(deck[i]); else stock.push(deck[i])
    }
    return { stock: stock, hand: -1, found: found, piles: [[], [], [], []] }
}
// the rank foundation f wants next, 0 when it is complete
function need(g, f) { return g.found[f].length >= 13 ? 0 : want(f, g.found[f].length) }
// the foundations a card could go onto now
function fits(g, card) {
    var out = []
    for (var f = 0; f < 4; f++) if (need(g, f) === rk(card)) out.push(f)
    return out
}
function copy(g) { return { stock: g.stock, hand: g.hand, found: g.found, piles: g.piles } }
function cardAt(g, from) { return from === "hand" ? g.hand : top(g.piles[from]) }       // from: "hand" or a pile number
// turn the next stock card into the hand (only when the hand is empty)
function draw(g) {
    if (g.hand >= 0 || !g.stock.length) return null
    var n = copy(g)
    n.hand = g.stock[g.stock.length - 1]; n.stock = g.stock.slice(0, -1)
    return n
}
function toFound(g, from, f) {
    var c = cardAt(g, from)
    if (c < 0 || need(g, f) !== rk(c)) return null
    var n = copy(g)
    n.found = g.found.slice(); n.found[f] = g.found[f].concat([c])
    if (from === "hand") n.hand = -1; else { n.piles = g.piles.slice(); n.piles[from] = g.piles[from].slice(0, -1) }
    return n
}
function toPile(g, p) {
    if (g.hand < 0) return null
    var n = copy(g)
    n.piles = g.piles.slice(); n.piles[p] = g.piles[p].concat([g.hand]); n.hand = -1
    return n
}
function won(g) { return g.found.every(function (f) { return f.length === 13 }) }
// nothing left to do: no card to turn, none in hand, no pile top that fits a foundation
function isStuck(g) {
    if (won(g) || g.hand >= 0 || g.stock.length) return false
    return !g.piles.some(function (p) { return p.length && fits(g, top(p)).length })
}
// The next move of the automatic play, or null. "safe": a card that fits one foundation only; "all": any card that fits.
// Returns {from, f}.
function autoMove(g, mode) {
    if (mode !== "safe" && mode !== "all") return null
    var froms = ["hand", 0, 1, 2, 3]
    for (var k = 0; k < froms.length; k++) {
        var c = cardAt(g, froms[k])
        if (c < 0) continue
        var fs = fits(g, c)
        if (fs.length === 1 || (fs.length && mode === "all")) return { from: froms[k], f: fs[0] }
    }
    return null
}
// how many cards of foundation building until this card is needed (the soonest of the foundations that still want it)
function wait(g, card) {
    var best = 99
    for (var f = 0; f < 4; f++) {
        var d = POS[f][rk(card)] - g.found[f].length
        if (d >= 0 && d < best) best = d
    }
    return best
}
// How bad it is to put the hand card on pile p: it should lie on cards that are needed later than it.
function pileCost(g, c, p) {
    var t = top(g.piles[p])
    if (t < 0) return 5                                     // an empty pile is worth keeping
    var dt = wait(g, t), dc = wait(g, c)
    return dt >= dc ? (dt - dc) / 100 : 100 + dc - dt
}
// One good move: {from, to: {k: "found", f} | {k: "pile", p} | {k: "draw"}, card, onto} or null when there is none.
function hint(g) {
    if (won(g)) return null
    var auto = autoMove(g, "all")
    if (auto) return { from: auto.from, to: { k: "found", f: auto.f }, card: cardAt(g, auto.from), onto: -1 }
    if (g.hand >= 0) {
        var bp = 0
        for (var p = 1; p < 4; p++) if (pileCost(g, g.hand, p) < pileCost(g, g.hand, bp)) bp = p
        return { from: "hand", to: { k: "pile", p: bp }, card: g.hand, onto: top(g.piles[bp]) }
    }
    if (g.stock.length) return { from: "stock", to: { k: "draw" }, card: -1, onto: -1 }
    return null
}
// true when g is a game that can really occur: every card once, the foundations in order, the hand and stock sizes fit
function valid(g) {
    if (!g || !Array.isArray(g.stock) || !Array.isArray(g.found) || g.found.length !== 4 || !Array.isArray(g.piles) || g.piles.length !== 4) return false
    if (!Number.isInteger(g.hand) || g.hand < -1 || g.hand > 51) return false
    var seen = {}, n = 0
    function card(v) { if (!Number.isInteger(v) || v < 0 || v > 51 || seen[v]) return false; seen[v] = true; n++; return true }
    if (g.hand >= 0 && !card(g.hand)) return false
    for (var i = 0; i < g.stock.length; i++) if (!card(g.stock[i])) return false
    for (var p = 0; p < 4; p++) {
        if (!Array.isArray(g.piles[p])) return false
        for (i = 0; i < g.piles[p].length; i++) if (!card(g.piles[p][i])) return false
    }
    for (var f = 0; f < 4; f++) {
        if (!Array.isArray(g.found[f]) || !g.found[f].length || g.found[f].length > 13) return false
        for (i = 0; i < g.found[f].length; i++) if (!card(g.found[f][i]) || rk(g.found[f][i]) !== want(f, i)) return false
    }
    return n === 52
}

if (typeof module !== "undefined") module.exports = { want: want, deal: deal, need: need, fits: fits, cardAt: cardAt, draw: draw, toFound: toFound,
    toPile: toPile, won: won, isStuck: isStuck, autoMove: autoMove, wait: wait, hint: hint, valid: valid }
