.pragma library
// Cribbage: pure logic (deck, hand and crib counting, pegging, computer player).
// Cards are {r: 1..13 (A..K), s: 0..3 (♠ ♥ ♦ ♣)}. Ace is 1 point in play, jacks/queens/kings count 10.
var RANK_NAMES = ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
function deck() {
    var d = []
    for (var s = 0; s < 4; s++) for (var r = 1; r <= 13; r++) d.push({ r: r, s: s })
    for (var i = d.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = d[i]; d[i] = d[j]; d[j] = t }
    return d
}
function value(c) { return c.r >= 10 ? 10 : c.r }
function name(c) { return RANK_NAMES[c.r] }
function same(a, b) { return a.r === b.r && a.s === b.s }
function without(list, cards) { return list.filter(function(c) { return !cards.some(function(x) { return same(x, c) }) }) }

// Full count of a hand. hand = 4 cards, cut = starter card, isCrib = true for the crib.
// Returns { total, parts: [{ label, pts }] } so the screen can show the breakdown.
// t: "Fifteen %1"
// t: "Pair of %1s"
// t: "Pair royal (three %1s)"
// t: "Double pair royal (four %1s)"
// t: "Run of %1"
// t: "Run of %1 (x%2)"
// t: "Flush (crib)"
// t: "Flush (five cards)"
// t: "Flush (four cards)"
// t: "His nobs"
function scoreHand(hand, cut, isCrib) {
    var all = hand.concat([cut]), parts = [], i, k, m
    // fifteens: every combination of 2 or more cards that adds to 15
    for (m = 1; m < (1 << all.length); m++) {
        var pick = [], sum = 0
        for (i = 0; i < all.length; i++) if (m & (1 << i)) { pick.push(all[i]); sum += value(all[i]) }
        if (pick.length >= 2 && sum === 15) parts.push({ label: "Fifteen " + pick.map(name).join(" + "), pts: 2 })
    }
    // pairs, pair royals and double pair royals
    var counts = {}
    all.forEach(function(c) { counts[c.r] = (counts[c.r] || 0) + 1 })
    Object.keys(counts).forEach(function(key) {
        var n = counts[key]
        if (n >= 2) parts.push({ label: n === 2 ? "Pair of " + RANK_NAMES[key] + "s" : n === 3 ? "Pair royal (three " + RANK_NAMES[key] + "s)" : "Double pair royal (four " + RANK_NAMES[key] + "s)", pts: n * (n - 1) })
    })
    // runs: each maximal run of consecutive ranks (length 3 or more) scores its length, times the number of ways it can be made
    var ranks = []
    for (k = 1; k <= 13; k++) ranks[k] = counts[k] || 0
    for (k = 1; k <= 13; k++) {
        if (!ranks[k]) continue
        var end = k
        while (end + 1 <= 13 && ranks[end + 1]) end++
        var len = end - k + 1
        if (len >= 3) {
            var ways = 1
            for (var q = k; q <= end; q++) ways *= ranks[q]
            parts.push({ label: "Run of " + len + (ways > 1 ? " (x" + ways + ")" : ""), pts: len * ways })
        }
        k = end
    }
    // flush: four cards of one suit in the hand (5 with the starter); the crib needs all five
    var s0 = hand[0].s, flushHand = hand.every(function(c) { return c.s === s0 })
    if (isCrib) {
        if (flushHand && cut.s === s0) parts.push({ label: "Flush (crib)", pts: 5 })
    } else if (flushHand) {
        if (cut.s === s0) parts.push({ label: "Flush (five cards)", pts: 5 })
        else parts.push({ label: "Flush (four cards)", pts: 4 })
    }
    // his nobs: the jack in the hand that matches the starter's suit
    if (hand.some(function(c) { return c.r === 11 && c.s === cut.s })) parts.push({ label: "His nobs", pts: 1 })
    var total = parts.reduce(function(a, p) { return a + p.pts }, 0)
    return { total: total, parts: parts }
}
// His heels: a jack as the starter scores 2 for the dealer
function heels(cut) { return cut.r === 11 ? 2 : 0 }

// Points for the card just added to the count. series = cards played in this count (last one is new), total = count.
function pegPoints(series, total) {
    var pts = 0, last = series[series.length - 1]
    if (total === 15) pts += 2
    if (total === 31) pts += 2
    var n = 1
    for (var i = series.length - 2; i >= 0 && series[i].r === last.r; i--) n++
    if (n >= 2) pts += n * (n - 1)                       // pair 2, three 6, four 12
    for (var k = Math.min(series.length, 7); k >= 3; k--) {
        var tail = series.slice(series.length - k).map(function(c) { return c.r }).sort(function(a, b) { return a - b })
        var ok = true
        for (var j = 1; j < tail.length; j++) if (tail[j] !== tail[j - 1] + 1) { ok = false; break }
        if (ok) { pts += k; break }
    }
    return pts
}
function legal(hand, total) { return hand.filter(function(c) { return total + value(c) <= 31 }) }

// Pegging state. hands = [yourHand, computerHand] (after the discards); dealer = 0 or 1.
// The non-dealer plays first. turn = -1 when the round is over.
function newPegging(hands, dealer) {
    return { hands: [hands[0].slice(), hands[1].slice()], series: [], total: 0, scores: [0, 0], turn: 1 - dealer, event: null }
}
// Play card c for player p. Returns a new state. event describes what happened:
// { p, card, total, pts, go: bool (the other player could not play), last: bool (last card of the round) }
function pegPlay(st, p, c) {
    var hands = [st.hands[0].slice(), st.hands[1].slice()]
    hands[p] = hands[p].filter(function(x) { return !same(x, c) })
    var series = st.series.concat([c]), total = st.total + value(c)
    var scores = st.scores.slice(), turn, o = 1 - p
    var pts = pegPoints(series, total)
    scores[p] += pts
    var event = { p: p, card: c, total: total, pts: pts, go: false, last: false }
    if (total === 31) {
        series = []; total = 0
        turn = hands[o].length ? o : (hands[p].length ? p : -1)
    } else if (!hands[0].length && !hands[1].length) {
        scores[p] += 1; event.last = true
        series = []; total = 0; turn = -1
    } else if (legal(hands[o], total).length) {
        turn = o
    } else if (legal(hands[p], total).length) {
        turn = p                                          // the other player can't play, so this player carries on
    } else {
        scores[p] += 1; event.go = true                   // the other player says go: last card scores 1
        series = []; total = 0
        turn = hands[o].length ? o : p
    }
    return { hands: hands, series: series, total: total, scores: scores, turn: turn, event: event }
}
// Computer pegging choice from its hand given the current count.
function botPegCard(hand, series, total) {
    var options = legal(hand, total)
    if (!options.length) return null
    var best = options[0], bestScore = -1e9
    options.forEach(function(c) {
        var t = total + value(c)
        var s = pegPoints(series.concat([c]), t) * 10 - value(c) * 0.1
        if (t === 5 || t === 21) s -= 1.5                // don't set up a 15 or 31 for the other player
        if (s > bestScore) { bestScore = s; best = c }
    })
    return best
}
// Keep the best 4 of 6 cards (the rest go to the crib). Uses the average count over the possible starter cards.
function chooseDiscards(hand6, isDealer) {
    var all = []
    for (var s0 = 0; s0 < 4; s0++) for (var r0 = 1; r0 <= 13; r0++) all.push({ r: r0, s: s0 })
    var pool = without(all, hand6)
    var best = null, bestScore = -1e9, i, j
    for (i = 0; i < 6; i++) for (j = i + 1; j < 6; j++) {
        var keep = hand6.filter(function(c, k) { return k !== i && k !== j })
        var sum = 0
        pool.forEach(function(cut) { sum += scoreHand(keep, cut, false).total })
        var avg = sum / pool.length
        var a = hand6[i], b = hand6[j]
        var crib = ((value(a) + value(b)) === 15 ? 2 : 0) + (a.r === b.r ? 2 : 0)     // rough worth of the two crib cards
        var score = avg + (isDealer ? 1 : -1) * crib * 0.7
        if (score > bestScore) { bestScore = score; best = [a, b] }
    }
    return best
}

if (typeof module !== "undefined") module.exports = { deck: deck, value: value, name: name, scoreHand: scoreHand, heels: heels, pegPoints: pegPoints, legal: legal, newPegging: newPegging, pegPlay: pegPlay, botPegCard: botPegCard, chooseDiscards: chooseDiscards }
