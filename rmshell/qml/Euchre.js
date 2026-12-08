.pragma library
// Euchre: pure logic (24-card deck from nine to ace, bowers, bidding, trick play, scoring, computer players).
// Cards are {r: 9..13 and 1 (ace), s: 0..3 (♠ ♥ ♦ ♣)}. Seats: 0 you, 1 left, 2 partner (across), 3 right.
// Teams: seats 0 and 2 against seats 1 and 3. Play goes clockwise, 0 -> 1 -> 2 -> 3.
var OPPOSITE = [3, 2, 1, 0]                     // same colour pairs: ♠ with ♣, ♥ with ♦
function deck() {
    var d = [], s, r
    for (s = 0; s < 4; s++) { for (r = 9; r <= 13; r++) d.push({ r: r, s: s }); d.push({ r: 1, s: s }) }
    for (var i = d.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = d[i]; d[i] = d[j]; d[j] = t }
    return d
}
function team(p) { return p % 2 }
function value(c) { return c.r === 1 ? 14 : c.r }   // ace high
// Suit a card counts as. The left bower (jack of the other suit of the same colour) counts as trump.
function effSuit(c, trump) { return c.r === 11 && c.s === OPPOSITE[trump] ? trump : c.s }
// Strength of a card in a trick: right bower 100, left bower 99, other trump 50 + rank, led suit 0..14, else 0.
function strength(c, trump, led) {
    if (c.r === 11 && c.s === trump) return 100
    if (c.r === 11 && c.s === OPPOSITE[trump]) return 99
    var es = effSuit(c, trump)
    if (es === trump) return 50 + value(c)
    if (es === led) return value(c)
    return 0
}
// trick = [{p, c}] in play order
function trickWinner(trick, trump) {
    var led = effSuit(trick[0].c, trump), best = trick[0], bs = strength(best.c, trump, led)
    for (var i = 1; i < trick.length; i++) {
        var s = strength(trick[i].c, trump, led)
        if (s > bs) { bs = s; best = trick[i] }
    }
    return best
}
// Cards you may play. Must follow the led suit (left bower counts as trump) if you can.
function legalPlays(hand, trick, trump) {
    if (!trick.length) return hand.slice()
    var led = effSuit(trick[0].c, trump)
    var follow = hand.filter(function(c) { return effSuit(c, trump) === led })
    return follow.length ? follow : hand.slice()
}
// Sum of the trump strength in a hand if `suit` were trump (bowers 3, trump ace 2, other trump 1).
function bidStrength(hand, suit) {
    var total = 0
    hand.forEach(function(c) {
        if (c.r === 11 && c.s === suit) total += 3
        else if (c.r === 11 && c.s === OPPOSITE[suit]) total += 3
        else if (effSuit(c, suit) === suit) total += c.r === 1 ? 2 : 1
    })
    return total
}
// First round: order the turned-up card up (the dealer then picks it up)?
function botOrderUp(hand, upCard, isDealer) {
    return bidStrength(hand, upCard.s) >= (isDealer ? 3 : 4)
}
// Second round: name a suit other than the turned-down suit, or null to pass.
// forced = the dealer in the second round must name a suit (stick the dealer).
function botCallSuit(hand, turnedSuit, forced) {
    var best = null, bestScore = -1
    for (var s = 0; s < 4; s++) {
        if (s === turnedSuit) continue
        var sc = bidStrength(hand, s)
        if (sc > bestScore) { bestScore = sc; best = s }
    }
    if (forced) return best
    return bestScore >= 4 ? best : null
}
// Going alone when the hand is very strong (both bowers and an ace, or better).
function botGoAlone(hand, trump) {
    return bidStrength(hand, trump) >= 7
}
// Card to discard after picking up the turned card: the weakest, off-suit card if there is one.
function botDiscard(hand, trump) {
    var pool = hand.filter(function(c) { return effSuit(c, trump) !== trump })
    if (!pool.length) pool = hand
    return pool.slice().sort(function(a, b) { return strength(a, trump, -1) - strength(b, trump, -1) || value(a) - value(b) })[0]
}
// Computer card choice. ctx: { makers: bool (this seat's team called trump), partnerWinning: bool }
function botPlay(hand, trick, trump, ctx) {
    var legal = legalPlays(hand, trick, trump)
    var lowest = function(list) { return list.slice().sort(function(a, b) { return strength(a, trump, -1) - strength(b, trump, -1) || value(a) - value(b) })[0] }
    var highest = function(list) { return list.slice().sort(function(a, b) { return strength(b, trump, -1) - strength(a, trump, -1) || value(b) - value(a) })[0] }
    if (!trick.length) {
        if (ctx.makers) {
            var trumps = hand.filter(function(c) { return effSuit(c, trump) === trump || (c.r === 11 && c.s === OPPOSITE[trump]) })
            if (trumps.length) return highest(trumps)
        }
        var aces = hand.filter(function(c) { return c.r === 1 && effSuit(c, trump) !== trump })
        if (aces.length) return aces[0]
        return lowest(legal)
    }
    var led = effSuit(trick[0].c, trump)
    var win = trickWinner(trick, trump)
    var ws = strength(win.c, trump, led)
    if (ctx.partnerWinning) return lowest(legal)
    var winners = legal.filter(function(c) { return strength(c, trump, led) > ws })
    if (winners.length) return lowest(winners)
    return lowest(legal)
}
// Score a finished hand. makers = team that called trump (0 or 1), alone = the maker went alone,
// tricks = [team0 tricks, team1 tricks]. Returns { team, pts, euchre }.
function scoreRound(makers, alone, tricks) {
    var mt = tricks[makers]
    if (mt >= 3) {
        var pts = mt === 5 ? (alone ? 4 : 2) : 1
        return { team: makers, pts: pts, euchre: false }
    }
    return { team: 1 - makers, pts: 2, euchre: true }
}
// Game over at 10 points. Returns the winning team or -1.
function winner(scores) {
    if (scores[0] >= 10) return 0
    if (scores[1] >= 10) return 1
    return -1
}

if (typeof module !== "undefined") module.exports = { deck: deck, team: team, value: value, effSuit: effSuit, strength: strength, trickWinner: trickWinner, legalPlays: legalPlays, bidStrength: bidStrength, botOrderUp: botOrderUp, botCallSuit: botCallSuit, botGoAlone: botGoAlone, botDiscard: botDiscard, botPlay: botPlay, scoreRound: scoreRound, winner: winner }
