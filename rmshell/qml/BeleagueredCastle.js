.pragma library
// Beleaguered Castle and Streets and Alleys rules (both live here; kind "castle" or "streets" only changes the deal).
// A game is {tab: 8 columns, found: how many cards each suit foundation holds}. Cards are numbers 0..51 (suit * 13 + rank - 1),
// all face up; a column lists its cards from the bottom to the top card. Only the top card of a column moves, one at a
// time: onto a column whose top card is exactly one rank higher (any suit), into an empty column, or to the foundation
// of its suit when it is the next rank up from the Ace.
// Castle: the four Aces start on the foundations and the other 48 cards make 8 columns of 6.
// Streets and Alleys: nothing is on the foundations at the start; 52 cards make 4 columns of 7 and 4 of 6.
// (rank and suit helpers: a rules module can't import Stuck.js and still load in the tests, so these two stay here)
function rk(v) { return v % 13 + 1 }
function su(v) { return Math.floor(v / 13) }
function top(col) { return col[col.length - 1] }

// deck: the 52 cards in order
function deal(deck, kind) {
    var found = [0, 0, 0, 0], cards = deck.slice(), tab = [], p = 0
    if (kind === "castle") {
        cards = deck.filter(function (v) { return rk(v) !== 1 })
        found = [1, 1, 1, 1]
    }
    for (var c = 0; c < 8; c++) {
        var n = kind === "castle" ? 6 : (c < 4 ? 7 : 6)
        tab.push(cards.slice(p, p + n)); p += n
    }
    return { tab: tab, found: found }
}
function canCol(card, col) { return !col.length || rk(top(col)) === rk(card) + 1 }
function canFound(card, found) { return rk(card) === found[su(card)] + 1 }
function foundTotal(found) { return found[0] + found[1] + found[2] + found[3] }
function won(g) { return foundTotal(g.found) === 52 }
// dst: {k: "col", c} or {k: "found"}; returns the new game or null
function move(g, a, dst) {
    var col = g.tab[a]
    if (!col.length) return null
    var card = top(col), tab = g.tab.slice(), found = g.found
    if (dst.k === "found") {
        if (!canFound(card, found)) return null
        found = found.slice(); found[su(card)]++
    } else {
        if (dst.c === a || !canCol(card, g.tab[dst.c])) return null
        tab[dst.c] = g.tab[dst.c].concat([card])
    }
    tab[a] = col.slice(0, -1)
    return { tab: tab, found: found }
}
// The next move of the automatic play, or null: {a} sends the top card of column a to its foundation.
// "all": any card that can go; "safe": only when no card still in the columns could want it as a support, which is
// when every card one rank lower is on the foundations already.
function autoMove(g, mode) {
    if (mode !== "safe" && mode !== "all") return null
    var low = Math.min(g.found[0], g.found[1], g.found[2], g.found[3])
    for (var a = 0; a < g.tab.length; a++) {
        if (!g.tab[a].length) continue
        var c = top(g.tab[a])
        if (canFound(c, g.found) && (mode === "all" || rk(c) <= low + 1)) return { a: a }
    }
    return null
}
// true when g can really occur in the game of this kind: every card once, the foundations hold the lowest cards of their suit
function valid(g) {
    if (!g || !Array.isArray(g.tab) || g.tab.length !== 8 || !Array.isArray(g.found) || g.found.length !== 4) return false
    var seen = {}, n = 0
    for (var s = 0; s < 4; s++) if (!Number.isInteger(g.found[s]) || g.found[s] < 0 || g.found[s] > 13) return false
    for (var c = 0; c < 8; c++) {
        if (!Array.isArray(g.tab[c])) return false
        for (var i = 0; i < g.tab[c].length; i++) {
            var v = g.tab[c][i]
            if (!Number.isInteger(v) || v < 0 || v > 51 || seen[v] || rk(v) <= g.found[su(v)]) return false
            seen[v] = true; n++
        }
    }
    return n === 52 - foundTotal(g.found)
}

if (typeof module !== "undefined") module.exports = { deal: deal, canCol: canCol, canFound: canFound, foundTotal: foundTotal, won: won,
    move: move, autoMove: autoMove, valid: valid }
