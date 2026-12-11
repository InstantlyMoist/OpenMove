.pragma library
// Video Poker hint: which cards to hold in Jacks or Better (the paytable in VideoPoker.qml).
// Every hold of 2+ cards that can compete is scored by exhaustive enumeration of every possible draw from the 47
// unseen cards (exact). A 1-card hold needs 178,000 draws, so it is scored exactly only when it can compete;
// discarding everything (1.5 million draws) uses a table of exact averages computed offline by
// tests/gen-videopoker-table.js, which also supplies the prune thresholds for holds that clearly cannot win.
// Hands are scored through a lookup of 5-card rank patterns (built on first use) so a draw costs one table read.
// Ranks are 0..12 = 2..A inside this file; a card from the game is {r: 1..13 (A = 1), s: 0..3}.
// Payouts are coins per coin bet. 1000 is the royal flush marker (250 per coin, or 800 at the 5-coin bet).

var SUIT = ["♠", "♥", "♦", "♣"]
var CNT = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
function rk(c) { return c.r === 1 ? 12 : c.r - 2 }
function rlab(x) { return ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"][x] }
function nm(c) { return rlab(rk(c)) + SUIT[c.s] }
function plural(x) { return ["twos", "threes", "fours", "fives", "sixes", "sevens", "eights", "nines", "tens", "jacks", "queens", "kings", "aces"][x] }

// payout of five cards: ranks r[0..4], suits s[0..4]
function pay(r, s) {
    var flush = s[0] === s[1] && s[0] === s[2] && s[0] === s[3] && s[0] === s[4]
    var mask = 0, i, x, c, c2 = 0, c3 = 0, c4 = 0, hi = false
    for (i = 0; i < 5; i++) { x = r[i]; CNT[x]++; mask |= 1 << x }
    for (i = 0; i < 5; i++) {
        x = r[i]; c = CNT[x]
        if (c > 0) {
            if (c === 2) { c2++; if (x >= 9) hi = true } else if (c === 3) c3++; else if (c === 4) c4++
            CNT[x] = 0
        }
    }
    if (c4) return 25
    if (c3) return c2 ? 9 : 3
    if (c2 === 2) return 2
    if (c2 === 1) return hi ? 1 : 0
    var low = mask & -mask
    var straight = mask / low === 31 || mask === 4111
    if (straight && flush) return mask === 31 << 8 ? 1000 : 50
    if (flush) return 6
    return straight ? 4 : 0
}

// summed payout over every draw of 5-k cards from the pool (pr ranks, ps suits); the held cards sit in r[0..k-1], s[0..k-1]
function sumDraws(r, s, k, pr, ps, royal) {
    var n = pr.length, t = 0, v, i, j, l, d = 5 - k
    if (d === 0) { v = pay(r, s); return v === 1000 ? royal : v }
    for (i = 0; i < n; i++) {
        r[k] = pr[i]; s[k] = ps[i]
        if (d === 1) { v = pay(r, s); t += v === 1000 ? royal : v; continue }
        for (j = i + 1; j < n; j++) {
            r[k + 1] = pr[j]; s[k + 1] = ps[j]
            if (d === 2) { v = pay(r, s); t += v === 1000 ? royal : v; continue }
            for (l = j + 1; l < n; l++) { r[k + 2] = pr[l]; s[k + 2] = ps[l]; v = pay(r, s); t += v === 1000 ? royal : v }
        }
    }
    return t
}
function choose(n, k) { var x = 1; for (var i = 1; i <= k; i++) x = x * (n - k + i) / i; return x }

// class key of a hold of at most two cards: "" | "K" | "KK" | "KQs" | "KQo" (higher rank first)
function classKey(h) {
    if (h.length === 0) return ""
    var a = rk(h[0]); if (h.length === 1) return rlab(a)
    var b = rk(h[1]), hiR = Math.max(a, b), loR = Math.min(a, b)
    return rlab(hiR) + rlab(loR) + (a === b ? "" : h[0].s === h[1].s ? "s" : "o")
}

// payout of a hand given as rank counts (cnt[0..12], total 5 cards), ignoring flushes: 40 marks a ten-to-ace straight
function payCounts(cnt) {
    var n = 0, mask = 0, c2 = 0, c3 = 0, c4 = 0, hi = false
    for (var x = 0; x < 13; x++) {
        var c = cnt[x]
        if (c) {
            n++; mask |= 1 << x
            if (c === 2) { c2++; if (x >= 9) hi = true } else if (c === 3) c3++; else if (c === 4) c4++
        }
    }
    if (c4) return 25
    if (c3) return c2 ? 9 : 3
    if (c2 === 2) return 2
    if (c2 === 1) return hi ? 1 : 0
    if (mask === 31 << 8) return 40
    var low = mask & -mask
    return mask / low === 31 || mask === 4111 ? 4 : 0
}
var BIN = [[1, 0, 0, 0, 0, 0], [1, 1, 0, 0, 0, 0], [1, 2, 1, 0, 0, 0], [1, 3, 3, 1, 0, 0], [1, 4, 6, 4, 1, 0], [1, 5, 10, 10, 5, 1]]

// exact EV (coins per coin bet) of holding the cards where mask[i] is true (1 to 5 cards), drawing from the 47 unseen cards.
// Instead of 178,000 individual draws, it counts draws by rank pattern (a few hundred) with the number of ways each
// pattern can be drawn, then corrects for the draws that make a flush.
function exactEV(hand, mask, royal) {
    var i, x, u, held = [], cnt = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], n = [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4]
    var su = -1, suited = true, bySuit = [[], [], [], []]
    for (i = 0; i < 5; i++) {
        n[rk(hand[i])]--                                  // every dealt card is out of the deck
        if (mask[i]) { held.push(hand[i]); cnt[rk(hand[i])]++; if (su < 0) su = hand[i].s; else if (hand[i].s !== su) suited = false }
    }
    var k = held.length, d = 5 - k
    if (k === 5) { var pv = payCounts(cnt); if (pv === 40 || pv === 4) { if (suited) return pv === 40 ? royal : 50 } return pv === 40 ? 4 : suited ? 6 : pv === 0 ? 0 : pv }
    var total = 0
    function code(v) { return v === 40 ? 4 : v }
    function rec(x, left, ways) {
        if (left === 0) { total += ways * code(payCounts(cnt)); return }
        if (x === 13) return
        rec(x + 1, left, ways)
        var most = Math.min(left, n[x])
        for (var c = 1; c <= most; c++) {
            cnt[x] += c
            rec(x + 1, left - c, ways * BIN[n[x]][c])
            cnt[x] -= c
        }
    }
    rec(0, d, 1)
    if (suited && k >= 1) {                               // draws that complete a flush replace their plain payout
        var pool = []
        for (x = 0; x < 13; x++) {
            var inHand = false
            for (i = 0; i < 5; i++) if (hand[i].s === su && rk(hand[i]) === x) inHand = true
            if (!inHand) pool.push(x)                     // ranks of the held suit still in the deck
        }
        var pick = []
        var flushFix = function(from, left) {
            if (left === 0) {
                var v = payCounts(cnt)
                total += (v === 40 ? royal : v === 4 ? 50 : v === 0 ? 6 : v) - code(v)
                return
            }
            for (var q = from; q < pool.length; q++) { cnt[pool[q]]++; flushFix(q + 1, left - 1); cnt[pool[q]]-- }
        }
        flushFix(0, d)
    }
    return total / choose(47, d)
}

// words for the hold
function describe(hand, mask) {
    var h = hand.filter(function(_, i) { return mask[i] }), k = h.length
    // hint sentences, shown via root.t in VideoPoker.qml (the reason gets " Expected return … per coin bet." added below):
    // t: "Draw five new cards: nothing here is worth keeping. Expected return %1 per coin bet."
    // t: "Hold all five: it is already %1. Expected return %2 per coin bet."
    // t: "Hold %1: %2. Expected return %3 per coin bet."
    if (!k) return "Draw five new cards: nothing here is worth keeping."
    var cnt = {}
    h.forEach(function(c) { cnt[rk(c)] = (cnt[rk(c)] || 0) + 1 })
    var ranks = Object.keys(cnt).map(Number), mx = Math.max.apply(null, ranks.map(function(x) { return cnt[x] }))
    var same = h.every(function(c) { return c.s === h[0].s })
    var rr = h.map(rk).sort(function(a, b) { return a - b })
    var wheel = k >= 3 && rr.every(function(x) { return x <= 3 || x === 12 })
    var inWin = ranks.length === k && (rr[k - 1] - rr[0] <= 4 || wheel)
    var royalish = same && rr.every(function(x) { return x >= 8 })
    var word = ["", "one", "two", "three", "four", "five"][k]
    var what
    if (k === 5) {
        var v = pay(h.map(rk), h.map(function(c) { return c.s }))
        what = v === 1000 ? "a royal flush" : v === 50 ? "a straight flush" : v === 25 ? "four of a kind" : v === 9 ? "a full house" : v === 6 ? "a flush" : v === 4 ? "a straight" : v === 3 ? "three of a kind" : v === 2 ? "two pair" : "a pair"
        return "Hold all five: it is already " + what + "."
    }
    var names = h.map(nm).join(" ")
    if (mx === 4) what = "four of a kind"
    else if (mx === 3) what = "three of a kind"
    else if (mx === 2 && ranks.length === 2) what = "two pair"
    else if (mx === 2) { var pr = ranks.filter(function(x) { return cnt[x] === 2 })[0]; what = "a " + (pr >= 9 ? "high" : "low") + " pair of " + plural(pr) }
    else if (royalish && k >= 3) what = word + " to a royal flush"
    else if (same && inWin && k >= 3) what = word + " to a straight flush"
    else if (same && k === 4) what = "four to a flush"
    else if (same && k >= 2 && k <= 3) what = word + " suited cards"
    else if (k === 4 && inWin) what = "four to a straight"
    else what = k === 1 ? "a single high card" : word + " high cards"
    return "Hold " + names + ": " + what + "."
}

// hand: 5 cards, bet: 1..5. Returns {hold: [5 bools], ev, reason}. `table` only for tests.
function hint(hand, bet, table) {
    var royal = bet === 5 ? 800 : 250
    var tab = (table || TABLE)[royal === 800 ? "r800" : "r250"]
    var holds = [], m, i, mask, k
    for (m = 0; m < 32; m++) {
        mask = []; k = 0
        for (i = 0; i < 5; i++) { mask.push(!!(m & (1 << i))); if (m & (1 << i)) k++ }
        var key = k <= 2 ? classKey(hand.filter(function(_, q) { return mask[q] })) : ""
        holds.push({ mask: mask, k: k, ev: k <= 2 ? (tab[key] === undefined ? 0 : tab[key]) : -1, exact: false })
    }
    var best = null
    function consider(h) {
        // equal EV: prefer keeping more cards
        if (!best || h.ev > best.ev + 1e-9 || (Math.abs(h.ev - best.ev) <= 1e-9 && h.k > best.k)) best = h
    }
    holds.forEach(function(h) { if (h.k >= 3) { h.ev = exactEV(hand, h.mask, royal); h.exact = true; consider(h) } })
    // 2- and 1-card holds: exact, but only the ones whose table value is close enough to the best so far to win
    for (var kk = 2; kk >= 1; kk--) {
        var margin = kk === 2 ? 0.08 : 0.06, cands = holds.filter(function(h) { return h.k === kk && h.ev >= best.ev - margin })
        cands.sort(function(a, b) { return b.ev - a.ev })
        cands.slice(0, kk === 2 ? 4 : 1).forEach(function(h) { h.ev = exactEV(hand, h.mask, royal); h.exact = true; consider(h) })
    }
    // discard all five: table value; with no high card in hand the discards are all junk, which leaves a richer deck
    if (!hand.some(function(c) { return rk(c) >= 9 })) holds[0].ev += 0.024
    consider(holds[0])
    return { hold: best.mask, ev: best.ev, reason: describe(hand, best.mask) + " Expected return " + best.ev.toFixed(2) + " per coin bet." }
}

// exact averages for holds of 0-2 cards (generated, do not edit): royal flush at 250 and at 800 per coin
var TABLE = {"r250":{"2":0.2823,"3":0.2866,"4":0.2909,"5":0.2951,"6":0.2951,"7":0.2951,"8":0.2951,"9":0.2951,"10":0.2959,"22":0.7959,"33":0.7959,"44":0.7959,"55":0.7959,"66":0.7959,"77":0.7959,"88":0.7959,"99":0.7959,"1010":0.7959,"":0.336,"32s":0.2685,"32o":0.2139,"42s":0.2685,"42o":0.2139,"43s":0.2836,"43o":0.2269,"52s":0.2685,"52o":0.2139,"53s":0.2836,"53o":0.2269,"54s":0.2987,"54o":0.24,"62s":0.2534,"62o":0.2008,"63s":0.2685,"63o":0.2139,"64s":0.2836,"64o":0.2269,"65s":0.2987,"65o":0.24,"72s":0.2383,"72o":0.1878,"73s":0.2534,"73o":0.2008,"74s":0.2685,"74o":0.2139,"75s":0.2836,"75o":0.2269,"76s":0.2987,"76o":0.24,"82s":0.2383,"82o":0.1878,"83s":0.2383,"83o":0.1878,"84s":0.2534,"84o":0.2008,"85s":0.2685,"85o":0.2139,"86s":0.2836,"86o":0.2269,"87s":0.2987,"87o":0.24,"92s":0.2383,"92o":0.1878,"93s":0.2383,"93o":0.1878,"94s":0.2383,"94o":0.1878,"95s":0.2534,"95o":0.2008,"96s":0.2685,"96o":0.2139,"97s":0.2836,"97o":0.2269,"98s":0.2987,"98o":0.24,"102s":0.2383,"102o":0.1878,"103s":0.2383,"103o":0.1878,"104s":0.2383,"104o":0.1878,"105s":0.2383,"105o":0.1878,"106s":0.2534,"106o":0.2008,"107s":0.2685,"107o":0.2139,"108s":0.2836,"108o":0.2269,"109s":0.2987,"109o":0.24,"J":0.4396,"J2s":0.3607,"J2o":0.3102,"J3s":0.3607,"J3o":0.3102,"J4s":0.3607,"J4o":0.3102,"J5s":0.3607,"J5o":0.3102,"J6s":0.3607,"J6o":0.3102,"J7s":0.3758,"J7o":0.3233,"J8s":0.3909,"J8o":0.3363,"J9s":0.406,"J9o":0.3494,"J10s":0.4313,"J10o":0.3624,"JJ":1.5143,"Q":0.4353,"Q2s":0.3607,"Q2o":0.3102,"Q3s":0.3607,"Q3o":0.3102,"Q4s":0.3607,"Q4o":0.3102,"Q5s":0.3607,"Q5o":0.3102,"Q6s":0.3607,"Q6o":0.3102,"Q7s":0.3607,"Q7o":0.3102,"Q8s":0.3758,"Q8o":0.3233,"Q9s":0.3909,"Q9o":0.3363,"Q10s":0.4162,"Q10o":0.3494,"QJs":0.5387,"QJo":0.4718,"QQ":1.5143,"K":0.431,"K2s":0.3607,"K2o":0.3102,"K3s":0.3607,"K3o":0.3102,"K4s":0.3607,"K4o":0.3102,"K5s":0.3607,"K5o":0.3102,"K6s":0.3607,"K6o":0.3102,"K7s":0.3607,"K7o":0.3102,"K8s":0.3607,"K8o":0.3102,"K9s":0.3758,"K9o":0.3233,"K10s":0.4011,"K10o":0.3363,"KJs":0.5236,"KJo":0.4588,"KQs":0.5236,"KQo":0.4588,"KK":1.5143,"A":0.431,"A2s":0.3758,"A2o":0.3233,"A3s":0.3758,"A3o":0.3233,"A4s":0.3758,"A4o":0.3233,"A5s":0.3758,"A5o":0.3233,"A6s":0.3607,"A6o":0.3102,"A7s":0.3607,"A7o":0.3102,"A8s":0.3607,"A8o":0.3102,"A9s":0.3607,"A9o":0.3102,"A10s":0.386,"A10o":0.3233,"AJs":0.5085,"AJo":0.4457,"AQs":0.5085,"AQo":0.4457,"AKs":0.5085,"AKo":0.4457,"AA":1.5143},"r800":{"2":0.2823,"3":0.2866,"4":0.2909,"5":0.2951,"6":0.2951,"7":0.2951,"8":0.2951,"9":0.2951,"10":0.2981,"22":0.7959,"33":0.7959,"44":0.7959,"55":0.7959,"66":0.7959,"77":0.7959,"88":0.7959,"99":0.7959,"1010":0.7959,"":0.3369,"32s":0.2685,"32o":0.2139,"42s":0.2685,"42o":0.2139,"43s":0.2836,"43o":0.2269,"52s":0.2685,"52o":0.2139,"53s":0.2836,"53o":0.2269,"54s":0.2987,"54o":0.24,"62s":0.2534,"62o":0.2008,"63s":0.2685,"63o":0.2139,"64s":0.2836,"64o":0.2269,"65s":0.2987,"65o":0.24,"72s":0.2383,"72o":0.1878,"73s":0.2534,"73o":0.2008,"74s":0.2685,"74o":0.2139,"75s":0.2836,"75o":0.2269,"76s":0.2987,"76o":0.24,"82s":0.2383,"82o":0.1878,"83s":0.2383,"83o":0.1878,"84s":0.2534,"84o":0.2008,"85s":0.2685,"85o":0.2139,"86s":0.2836,"86o":0.2269,"87s":0.2987,"87o":0.24,"92s":0.2383,"92o":0.1878,"93s":0.2383,"93o":0.1878,"94s":0.2383,"94o":0.1878,"95s":0.2534,"95o":0.2008,"96s":0.2685,"96o":0.2139,"97s":0.2836,"97o":0.2269,"98s":0.2987,"98o":0.24,"102s":0.2383,"102o":0.1878,"103s":0.2383,"103o":0.1878,"104s":0.2383,"104o":0.1878,"105s":0.2383,"105o":0.1878,"106s":0.2534,"106o":0.2008,"107s":0.2685,"107o":0.2139,"108s":0.2836,"108o":0.2269,"109s":0.2987,"109o":0.24,"J":0.4418,"J2s":0.3607,"J2o":0.3102,"J3s":0.3607,"J3o":0.3102,"J4s":0.3607,"J4o":0.3102,"J5s":0.3607,"J5o":0.3102,"J6s":0.3607,"J6o":0.3102,"J7s":0.3758,"J7o":0.3233,"J8s":0.3909,"J8o":0.3363,"J9s":0.406,"J9o":0.3494,"J10s":0.4594,"J10o":0.3624,"JJ":1.5143,"Q":0.4375,"Q2s":0.3607,"Q2o":0.3102,"Q3s":0.3607,"Q3o":0.3102,"Q4s":0.3607,"Q4o":0.3102,"Q5s":0.3607,"Q5o":0.3102,"Q6s":0.3607,"Q6o":0.3102,"Q7s":0.3607,"Q7o":0.3102,"Q8s":0.3758,"Q8o":0.3233,"Q9s":0.3909,"Q9o":0.3363,"Q10s":0.4443,"Q10o":0.3494,"QJs":0.5667,"QJo":0.4718,"QQ":1.5143,"K":0.4332,"K2s":0.3607,"K2o":0.3102,"K3s":0.3607,"K3o":0.3102,"K4s":0.3607,"K4o":0.3102,"K5s":0.3607,"K5o":0.3102,"K6s":0.3607,"K6o":0.3102,"K7s":0.3607,"K7o":0.3102,"K8s":0.3607,"K8o":0.3102,"K9s":0.3758,"K9o":0.3233,"K10s":0.4292,"K10o":0.3363,"KJs":0.5516,"KJo":0.4588,"KQs":0.5516,"KQo":0.4588,"KK":1.5143,"A":0.4332,"A2s":0.3758,"A2o":0.3233,"A3s":0.3758,"A3o":0.3233,"A4s":0.3758,"A4o":0.3233,"A5s":0.3758,"A5o":0.3233,"A6s":0.3607,"A6o":0.3102,"A7s":0.3607,"A7o":0.3102,"A8s":0.3607,"A8o":0.3102,"A9s":0.3607,"A9o":0.3102,"A10s":0.4141,"A10o":0.3233,"AJs":0.5365,"AJo":0.4457,"AQs":0.5365,"AQo":0.4457,"AKs":0.5365,"AKo":0.4457,"AA":1.5143}}
if (typeof module !== "undefined") module.exports = { pay: pay, hint: hint, exactEV: exactEV, sumDraws: sumDraws, classKey: classKey, describe: describe, choose: choose, rk: rk, TABLE: TABLE }
