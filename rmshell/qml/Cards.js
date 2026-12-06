.pragma library
// Shared card helpers: decks, poker hand evaluation, chip bank.
function deck(n) {                       // n standard decks, shuffled; card = {r: 1..13, s: 0..3}
    var d = []
    for (var k = 0; k < (n || 1); k++) for (var s = 0; s < 4; s++) for (var r = 1; r <= 13; r++) d.push({ r: r, s: s })
    for (var i = d.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = d[i]; d[i] = d[j]; d[j] = t }
    return d
}
var NAMES = ["High card", "Pair", "Two pair", "Three of a kind", "Straight", "Flush", "Full house", "Four of a kind", "Straight flush", "Royal flush"]
// score of exactly 5 cards: category * 15^5 + tiebreak ranks (ace high = 14)
function eval5(cards) {
    for (var q = 0; q < 5; q++) if (!cards[q] || !(cards[q].r >= 1)) { console.log("[cards] bad hand " + JSON.stringify(cards)); return -1 }
    var v = cards.map(function(c) { return c.r === 1 ? 14 : c.r }).sort(function(a, b) { return b - a })
    var flush = cards.every(function(c) { return c.s === cards[0].s })
    var uniq = v.filter(function(x, i) { return v.indexOf(x) === i })
    var straightHigh = 0
    if (uniq.length === 5) {
        if (v[0] - v[4] === 4) straightHigh = v[0]
        else if (v[0] === 14 && v[1] === 5) straightHigh = 5           // wheel A-2-3-4-5
    }
    var cnt = {}; v.forEach(function(x) { cnt[x] = (cnt[x] || 0) + 1 })
    var groups = Object.keys(cnt).map(function(k) { return [cnt[k], parseInt(k)] }).sort(function(a, b) { return b[0] - a[0] || b[1] - a[1] })
    var cat
    if (straightHigh && flush) cat = straightHigh === 14 ? 9 : 8
    else if (groups[0][0] === 4) cat = 7
    else if (groups[0][0] === 3 && groups[1][0] === 2) cat = 6
    else if (flush) cat = 5
    else if (straightHigh) cat = 4
    else if (groups[0][0] === 3) cat = 3
    else if (groups[0][0] === 2 && groups[1][0] === 2) cat = 2
    else if (groups[0][0] === 2) cat = 1
    else cat = 0
    var tb = straightHigh ? [straightHigh] : groups.map(function(g) { return g[1] })
    var score = cat
    for (var i = 0; i < 5; i++) score = score * 15 + (tb[i] || 0)
    return score
}
function category(score) { return Math.floor(score / Math.pow(15, 5)) }
function best(cards) {                   // best 5-card score from 5–7 cards
    var n = cards.length
    if (n <= 5) return eval5(cards)
    var b = -1, five = [], i, s
    if (n === 6) {
        for (var d = 0; d < 6; d++) { five.length = 0; for (i = 0; i < 6; i++) if (i !== d) five.push(cards[i]); s = eval5(five); if (s > b) b = s }
        return b
    }
    for (var a = 0; a < n; a++) for (var c = a + 1; c < n; c++) {
        five.length = 0
        for (i = 0; i < n; i++) if (i !== a && i !== c) five.push(cards[i])
        s = eval5(five); if (s > b) b = s
    }
    return b
}
// Monte-Carlo win chance for hole cards vs `opp` random hands, given board
function equity(hole, board, opp, sims) {
    var known = hole.concat(board), wins = 0
    var full = deck(1).filter(function(c) { return !known.some(function(k) { return k.r === c.r && k.s === c.s }) })
    for (var t = 0; t < sims; t++) {
        var d = full.slice()
        for (var i = d.length - 1; i > d.length - 1 - (5 - board.length + 2 * opp) && i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var x = d[i]; d[i] = d[j]; d[j] = x }
        var p = d.length - 1, b = board.slice()
        while (b.length < 5) b.push(d[p--])
        var me = best(hole.concat(b)), win = 1
        for (var o = 0; o < opp; o++) { var h = [d[p--], d[p--]]; var s = best(h.concat(b)); if (s > me) { win = 0; break } if (s === me) win = Math.min(win, 0.5) }
        wins += win
    }
    return wins / sims
}
