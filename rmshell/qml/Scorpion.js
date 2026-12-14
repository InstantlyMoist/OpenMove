.pragma library
// Scorpion rules. A game is {tab: 7 columns, res: the reserve (3 cards, or none once dealt), done: suits built and put aside}.
// Cards are numbers (suit * 13 + rank - 1, +64 while face down); a column lists its cards from the bottom to the top.
// Any face-up card, with every card on top of it, moves onto the next higher card of its suit; only a King goes into an
// empty column. The reserve is dealt once, one card on each of the first three columns. The goal: four suits built
// King down to Ace in the columns.
// (rank and suit helpers: a rules module can't import Stuck.js and still load in the tests, so these two stay here)
function rk(v) { return (v & 63) % 13 + 1 }
function su(v) { return Math.floor((v & 63) / 13) }
function isUp(v) { return (v & 64) === 0 }
function top(col) { return col[col.length - 1] }

// deck: the 52 cards in order. The first four columns get three face-down cards under four face-up ones, the other
// three are face up; the last three cards are the reserve.
function deal(deck) {
    var tab = [], p = 0
    for (var c = 0; c < 7; c++) {
        var col = []
        for (var k = 0; k < 7; k++) col.push(c < 4 && k < 3 ? deck[p++] | 64 : deck[p++])
        tab.push(col)
    }
    return { tab: tab, res: deck.slice(49), done: [] }
}
function firstUp(col) { var i = 0; while (i < col.length && !isUp(col[i])) i++; return i }
// can col[i..] of column a go onto column b?
function canMove(tab, a, i, b) {
    var ca = tab[a], cb = tab[b]
    if (a === b || i < 0 || i >= ca.length || !isUp(ca[i])) return false
    if (!cb.length) return rk(ca[i]) === 13 && i > 0                   // a King already at the bottom of its column gains nothing
    return su(top(cb)) === su(ca[i]) && rk(top(cb)) === rk(ca[i]) + 1
}
// the game after moving col[i..] of column a onto column b (a card turned up under it); null when not allowed
function move(g, a, i, b) {
    if (!canMove(g.tab, a, i, b)) return null
    var tab = g.tab.slice(), left = tab[a].slice(0, i)
    if (left.length && !isUp(top(left))) left[left.length - 1] &= 63
    tab[b] = tab[b].concat(tab[a].slice(i)); tab[a] = left
    return { tab: tab, res: g.res, done: g.done }
}
function dealReserve(g) {
    if (!g.res.length) return null
    var tab = g.tab.slice()
    for (var k = 0; k < g.res.length; k++) tab[k] = tab[k].concat([g.res[k]])
    return { tab: tab, res: [], done: g.done }
}
// the suit of the finished run (King to Ace, one suit) on top of a column, or -1
function runTop(col) {
    var n = col.length
    if (n < 13) return -1
    var s = su(col[n - 1])
    for (var k = 0; k < 13; k++) {
        var v = col[n - 1 - k]
        if (!isUp(v) || su(v) !== s || rk(v) !== k + 1) return -1
    }
    return s
}
// the game with every finished run put aside, or null when there is none
function clearDone(g) {
    var tab = g.tab.slice(), done = g.done.slice(), any = false
    for (var c = 0; c < 7; c++) {
        var s
        while ((s = runTop(tab[c])) >= 0) {
            var left = tab[c].slice(0, -13)
            if (left.length && !isUp(top(left))) left[left.length - 1] &= 63
            tab[c] = left; done.push(s); any = true
        }
    }
    return any ? { tab: tab, res: g.res, done: done } : null
}
function runsBuilt(g) {
    var n = g.done.length
    for (var c = 0; c < 7; c++) {
        var col = g.tab[c]
        while (runTop(col) >= 0) { n++; col = col.slice(0, -13) }
    }
    return n
}
function won(g) { return runsBuilt(g) === 4 }

// true when g is a game that can really occur: right shape, no card twice, nothing of a finished suit left in play
function valid(g) {
    if (!g || !Array.isArray(g.tab) || g.tab.length !== 7 || !Array.isArray(g.res) || !Array.isArray(g.done)) return false
    if ((g.res.length !== 0 && g.res.length !== 3) || g.done.length > 4) return false
    var gone = {}, seen = {}, n = 0, i, v
    for (i = 0; i < g.done.length; i++) {
        if (!Number.isInteger(g.done[i]) || g.done[i] < 0 || g.done[i] > 3 || gone[g.done[i]]) return false
        gone[g.done[i]] = true
    }
    function card(v, downOk) {
        if (!Number.isInteger(v) || v < 0 || (v >= 52 && !(downOk && v >= 64 && v < 116))) return false
        if (gone[su(v)] || seen[v & 63]) return false
        seen[v & 63] = true; n++
        return true
    }
    for (i = 0; i < g.res.length; i++) if (!card(g.res[i], false)) return false
    for (var c = 0; c < 7; c++) {
        if (!Array.isArray(g.tab[c])) return false
        for (i = 0; i < g.tab[c].length; i++) if (!card(g.tab[c][i], true)) return false
        if (g.tab[c].length && !isUp(top(g.tab[c]))) return false
    }
    return n === 52 - 13 * g.done.length
}

if (typeof module !== "undefined") module.exports = { isUp: isUp, deal: deal, canMove: canMove, move: move, dealReserve: dealReserve,
    valid: valid, runTop: runTop, clearDone: clearDone, runsBuilt: runsBuilt, won: won }
