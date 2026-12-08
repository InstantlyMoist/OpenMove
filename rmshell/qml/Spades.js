.pragma library
// Spades: pure logic (deck, bidding, following suit, trick winner, scoring, computer players).
// Cards are {r: 1..13 (A..K), s: 0..3 (♠ ♥ ♦ ♣)}. Seats: 0 you, 1 left, 2 partner (across), 3 right.
// Teams: seats 0 and 2 against seats 1 and 3. Play goes 0 -> 1 -> 2 -> 3.
function deck() {
    var d = []
    for (var s = 0; s < 4; s++) for (var r = 1; r <= 13; r++) d.push({ r: r, s: s })
    for (var i = d.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = d[i]; d[i] = d[j]; d[j] = t }
    return d
}
function rankOf(c) { return c.r === 1 ? 14 : c.r }            // ace high
function team(p) { return p % 2 }                              // 0 = you and north, 1 = the two computers
function partnerOf(p) { return (p + 2) % 4 }
// Sort: spades first, then hearts, diamonds, clubs; high to low inside each suit
function sortHand(h) {
    return h.slice().sort(function(a, b) { return a.s - b.s || rankOf(b) - rankOf(a) })
}
// Cards that may be played now. Spades cannot lead until they are broken, unless the hand has nothing else.
function legalPlays(hand, trick, spadesBroken) {
    if (!trick.length) {
        if (spadesBroken) return hand.slice()
        var off = hand.filter(function(c) { return c.s !== 0 })
        return off.length ? off : hand.slice()
    }
    var led = trick[0].c.s
    var follow = hand.filter(function(c) { return c.s === led })
    return follow.length ? follow : hand.slice()
}
// does card a beat card b, given the suit that was led
function beats(a, b, led) {
    if (a.s === 0 && b.s !== 0) return true
    if (a.s !== 0 && b.s === 0) return false
    if (a.s === b.s && (a.s === led || a.s === 0)) return rankOf(a) > rankOf(b)
    return false
}
// trick = [{p, c}] in play order
function trickWinner(trick) {
    var led = trick[0].c.s, best = trick[0]
    for (var i = 1; i < trick.length; i++) if (beats(trick[i].c, best.c, led)) best = trick[i]
    return best
}
// Points for one hand. bids[p] (0 for nil), nils[p] bool, tricks[p] = tricks won by seat p,
// bags = [team0, team1] bags before this hand. Returns {pts: [t0, t1], bags: [t0, t1]} (points for this hand).
function scoreHand(bids, nils, tricks, bags) {
    var pts = [0, 0], newBags = [bags[0], bags[1]]
    for (var t = 0; t < 2; t++) {
        var a = t, b = t + 2
        var contract = (nils[a] ? 0 : bids[a]) + (nils[b] ? 0 : bids[b])
        var got = tricks[a] + tricks[b]
        if (contract === 0) newBags[t] += got
        else if (got >= contract) { pts[t] += contract * 10 + (got - contract); newBags[t] += got - contract }
        else pts[t] -= contract * 10
        if (nils[a]) pts[t] += tricks[a] === 0 ? 100 : -100
        if (nils[b]) pts[t] += tricks[b] === 0 ? 100 : -100
    }
    for (t = 0; t < 2; t++) {
        if (newBags[t] >= 10) {
            var penalty = Math.floor(newBags[t] / 10)
            pts[t] -= 100 * penalty
            newBags[t] -= 10 * penalty
        }
    }
    return { pts: pts, bags: newBags }
}
// Game over when a team reaches 500; if both do, the higher score wins. Returns the winning team or -1.
function winner(scores) {
    var w = -1
    for (var t = 0; t < 2; t++) if (scores[t] >= 500 && (w < 0 || scores[t] > scores[w])) w = t
    return w
}
// Rough count of tricks a hand should take (used by the computer to bid).
function estimate(hand) {
    var n = [0, 0, 0, 0], est = 0, c
    for (var i = 0; i < hand.length; i++) n[hand[i].s]++
    for (i = 0; i < hand.length; i++) {
        c = hand[i]
        if (c.r === 1) est += 1
        else if (c.r === 13) est += n[c.s] >= 2 ? 0.5 : 0.2
        else if (c.r === 12 && n[c.s] >= 3) est += 0.2
    }
    est += Math.max(0, n[0] - 4) * 0.8
    for (var s = 1; s < 4; s++) if (n[s] <= 1 && n[0] >= 3) est += 0.5       // a short side suit can be ruffed
    return est
}
// Computer bid: 0 means nil. Nil only with few spades and little strength.
function botBid(hand) {
    var spades = hand.filter(function(c) { return c.s === 0 }).length
    var est = estimate(hand)
    if (spades <= 2 && est < 1.5 && !hand.some(function(c) { return c.r === 1 || c.r === 13 })) return { bid: 0, nil: true }
    return { bid: Math.min(13, Math.max(1, Math.round(est))), nil: false }
}
// Computer card choice. ctx: { nil: bool (this seat bid nil), needTricks: bool (team still short of its bid),
// partnerWinning: bool, partnerNil: bool }
function botPlay(hand, trick, spadesBroken, ctx) {
    var legal = legalPlays(hand, trick, spadesBroken)
    var lowest = function(list) { return list.slice().sort(function(a, b) { return rankOf(a) - rankOf(b) || a.s - b.s })[0] }
    var highest = function(list) { return list.slice().sort(function(a, b) { return rankOf(b) - rankOf(a) || a.s - b.s })[0] }
    if (!trick.length) {
        if (ctx.nil) return lowest(legal)
        var aces = legal.filter(function(c) { return c.s !== 0 && (c.r === 1 || (c.r === 13 && ctx.needTricks)) })
        if (aces.length) return highest(aces)
        var spades = legal.filter(function(c) { return c.s === 0 })
        if (ctx.needTricks && spades.length && spades.length === legal.length) return highest(spades)
        // otherwise lead the lowest card of the suit we hold the fewest of, so we can ruff later
        var count = [0, 0, 0, 0]
        hand.forEach(function(c) { count[c.s]++ })
        var pool = legal.filter(function(c) { return c.s !== 0 })
        if (!pool.length) pool = legal
        var fewest = pool[0].s
        pool.forEach(function(c) { if (count[c.s] < count[fewest]) fewest = c.s })
        return lowest(pool.filter(function(c) { return c.s === fewest }))
    }
    var led = trick[0].c.s
    var win = trickWinner(trick).c
    var winners = legal.filter(function(c) { return beats(c, win, led) })
    if (ctx.nil) {
        var safe = legal.filter(function(c) { return !beats(c, win, led) })
        return safe.length ? highest(safe) : lowest(legal)
    }
    if (ctx.partnerWinning && !ctx.partnerNil) return lowest(legal)
    if (winners.length) return lowest(winners)
    return lowest(legal)
}
if (typeof module !== "undefined") module.exports = { deck: deck, rankOf: rankOf, team: team, partnerOf: partnerOf, sortHand: sortHand, legalPlays: legalPlays, beats: beats, trickWinner: trickWinner, scoreHand: scoreHand, winner: winner, estimate: estimate, botBid: botBid, botPlay: botPlay }
