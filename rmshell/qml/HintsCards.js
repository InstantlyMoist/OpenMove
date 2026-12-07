.pragma library
// Hint logic for the card games: Hearts, Crazy Eights, Gin Rummy, Blackjack, Hold'em. Pure: no Qt, no root.
// Cards are {r: 1..13 (A = 1), s: 0..3 (♠ ♥ ♦ ♣)}. Every hint is {..., reason: "plain English sentence"}.
// Gin Rummy and Hold'em need the game's own helper libraries, which the caller passes in (GR = GinRummy.js, C = Cards.js).

var SUIT = ["♠", "♥", "♦", "♣"]
function rn(r) { return ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][r] }
function nm(c) { return rn(c.r) + SUIT[c.s] }
function suitName(s) { return ["spades", "hearts", "diamonds", "clubs"][s] }
function without(a, c) { return a.filter(function(x) { return x !== c }) }
function same(a, b) { return a.r === b.r && a.s === b.s }

// ---------------------------------------------------------------- Hearts
function hv(c) { return c.r === 1 ? 14 : c.r }
function hpts(c) { return c.s === 1 ? 1 : (c.s === 0 && c.r === 12 ? 13 : 0) }

// 13 cards in hand: which 3 to pass. Returns {cards: [3 card objects], reason}
function heartsPass(hand, dirName) {
    var sp = hand.filter(function(c) { return c.s === 0 })
    var lowSp = sp.filter(function(c) { return c.r !== 1 && c.r < 12 }).length
    var cnt = [0, 0, 0, 0]; hand.forEach(function(c) { cnt[c.s]++ })
    function score(c) {
        if (c.s === 0 && c.r === 12) return sp.length >= 6 ? 20 : 100
        if (c.s === 0 && (c.r === 1 || c.r === 13)) return lowSp >= 3 ? 12 : 70
        if (c.s === 1) return hv(c) >= 11 ? 40 + hv(c) : 8 + hv(c)
        return hv(c) + (cnt[c.s] <= 2 ? 24 : 0)
    }
    var order = hand.slice().sort(function(a, b) { return score(b) - score(a) || hv(b) - hv(a) })
    var give = order.slice(0, 3)
    var why = []
    if (give.some(function(c) { return c.s === 0 && c.r === 12 })) why.push("the Q♠ costs 13 points")
    if (give.some(function(c) { return c.s === 0 && (c.r === 1 || c.r === 13) })) why.push("you would have to play them when the Q♠ is led")
    if (give.some(function(c) { return c.s === 1 })) why.push("high hearts win tricks that are full of points")
    if (give.some(function(c) { return c.s > 1 })) why.push("high cards in short suits are easy to get stuck with")
    return { cards: give, reason: "Pass " + give.map(nm).join(", ") + (dirName ? " " + dirName : "") + ": " + why.join("; ") + "." }
}

// hand: your cards, legal: the legal subset, trick: [{p, c}] played so far, o: {tricksPlayed}
// Returns {card, reason}
function heartsPlay(hand, legal, trick, o) {
    var first = o && o.tricksPlayed === 0
    if (legal.length === 1) {
        var only = legal[0]
        return { card: only, reason: first && !trick.length ? "The " + nm(only) + " leads the first trick." : "The " + nm(only) + " is your only legal card." }
    }
    function lowest(a) { return a.slice().sort(function(x, y) { return hv(x) - hv(y) })[0] }
    function highest(a) { return a.slice().sort(function(x, y) { return hv(y) - hv(x) })[0] }
    var hasQ = hand.some(function(c) { return c.s === 0 && c.r === 12 })
    var pick
    if (!trick.length) {
        function lead(c) { return hv(c) + (c.s === 1 ? 15 : 0) + (c.s === 0 && hv(c) >= 12 ? 30 : 0) }
        pick = legal.slice().sort(function(a, b) { return lead(a) - lead(b) })[0]
        return { card: pick, reason: "Lead the " + nm(pick) + ": a low card from a safe suit is unlikely to win a trick full of points." }
    }
    var suit = trick[0].c.s
    var follow = legal.filter(function(c) { return c.s === suit })
    if (follow.length) {
        var win = Math.max.apply(null, trick.filter(function(t) { return t.c.s === suit }).map(function(t) { return hv(t.c) }))
        var winC = trick.filter(function(t) { return t.c.s === suit && hv(t.c) === win })[0].c
        var inTrick = trick.reduce(function(a, t) { return a + hpts(t.c) }, 0)
        var last = trick.length === 3
        if (last && inTrick === 0) {
            var safe = follow.filter(function(c) { return !(c.s === 0 && c.r === 12) })
            pick = highest(safe.length ? safe : follow)
            return { card: pick, reason: "You play last and the trick has no points, so winning is safe: spend your highest card, the " + nm(pick) + "." }
        }
        var under = follow.filter(function(c) { return hv(c) < win })
        if (under.length) {
            pick = highest(under)
            return { card: pick, reason: "The " + nm(pick) + " stays under the " + nm(winC) + ", so someone else takes the trick" + (inTrick ? " and its " + inTrick + (inTrick === 1 ? " point" : " points") : "") + "." }
        }
        pick = lowest(follow)
        return { card: pick, reason: "Every card you can follow with beats the " + nm(winC) + ", so play the lowest, the " + nm(pick) + (inTrick ? ". You must take the " + inTrick + (inTrick === 1 ? " point" : " points") + " in this trick." : ".") }
    }
    // cannot follow suit: get rid of the most dangerous card
    var q = legal.filter(function(c) { return c.s === 0 && c.r === 12 })
    if (q.length) return { card: q[0], reason: "You can't follow suit: dump the Q♠ on someone else, it costs 13 points." }
    var hearts = legal.filter(function(c) { return c.s === 1 })
    if (hearts.length) { pick = highest(hearts); return { card: pick, reason: "You can't follow suit: dump your highest heart, the " + nm(pick) + ", each heart is a point for whoever wins this trick." } }
    var danger = legal.filter(function(c) { return c.s === 0 && (c.r === 1 || c.r === 13) && !hasQ })
    pick = danger.length ? danger[0] : highest(legal)
    return { card: pick, reason: "You can't follow suit: dump your highest card, the " + nm(pick) + ", while it is safe to." }
}

// ---------------------------------------------------------------- Crazy Eights
// hand, top card, suit in force. Returns {card, suit, reason} or {draw: true, reason}
function eightsPlay(hand, top, suit) {
    function ok(c) { return c.r === 8 || c.s === suit || c.r === top.r }
    var playable = hand.filter(ok)
    if (!playable.length) return { draw: true, reason: "Nothing matches the " + nm(top) + " or " + suitName(suit) + ": draw from the deck." }
    var non8 = playable.filter(function(c) { return c.r !== 8 })
    var pick, best = -1
    if (non8.length) {
        non8.forEach(function(c) {
            var rest = without(hand, c)
            var sc = rest.filter(function(x) { return x.s === c.s && x.r !== 8 }).length * 2 + rest.filter(function(x) { return x.r === c.r }).length
            if (sc > best) { best = sc; pick = c }
        })
        var left = without(hand, pick).filter(function(x) { return x.s === pick.s && x.r !== 8 }).length
        var how = pick.s === suit ? "follows the suit" : "matches the rank"
        return { card: pick, suit: pick.s, reason: "Play the " + nm(pick) + ": it " + how + (left ? " and keeps " + left + " more " + suitName(pick.s) + " playable" : "") + ". Save your 8s for when you are stuck." }
    }
    pick = playable[0]
    var cnt = [0, 0, 0, 0]; without(hand, pick).forEach(function(x) { if (x.r !== 8) cnt[x.s]++ })
    var bs = cnt.indexOf(Math.max.apply(null, cnt))
    if (Math.max.apply(null, cnt) === 0) bs = suit
    return { card: pick, suit: bs, reason: "Play the " + nm(pick) + " and call " + suitName(bs) + (cnt[bs] ? ": you hold " + cnt[bs] + " of them" : "") + ". It is your only playable card." }
}

// ---------------------------------------------------------------- Gin Rummy
// o: {phase: "offer"|"draw"|"discard", hand, up (top of the discard pile or null), takenId, stockLeft, stockOnly}
// Returns {target: "up"|"stock"|"pass"|"discard", cardId?, knock?, gin?, reason}
function ginHint(GR, o) {
    var h = o.hand, cur = GR.deadwood(h)
    if (o.phase === "offer" || o.phase === "draw") {
        if (o.phase === "draw" && (o.stockOnly || !o.up)) return { target: "stock", reason: "The discard pile is not available: draw from the stock." }
        var up = o.up
        if (GR.wantsUpcard(h, up)) {
            var h2 = h.concat([up]), pd = GR.pickDiscard(h2, up.id), b = GR.best(h2), inMeld = false
            b.melds.forEach(function(m) { m.forEach(function(i) { if (h2[i].id === up.id) inMeld = true }) })
            return { target: "up", reason: "Take the " + nm(up) + ": " + (inMeld ? "it fits a meld and lets you discard the " : "it is low enough to swap for the ") + nm(h2[pd.i]) + ", so your deadwood drops from " + cur + " to " + pd.dw + "." }
        }
        return o.phase === "offer"
            ? { target: "pass", reason: "Pass: the " + nm(up) + " doesn't fit a meld, so taking it would not lower your deadwood (" + cur + ")." }
            : { target: "stock", reason: "Draw from the stock: the " + nm(up) + " doesn't fit a meld, so it would not lower your deadwood (" + cur + ")." }
    }
    var pk = GR.pickDiscard(h, o.takenId), c = h[pk.i]
    var dead = GR.best(h).dead.some(function(i) { return h[i] === c })
    var why = dead ? "it is not in a meld and is worth " + GR.val(c) : "it keeps your melds and your deadwood lowest"
    if (pk.dw === 0) return { target: "discard", cardId: c.id, knock: true, gin: true, reason: "Discard the " + nm(c) + " and go GIN: " + why + ", leaving 0 deadwood. Tap it, then press GIN." }
    var knock = pk.dw <= 5 || (pk.dw <= 10 && o.stockLeft <= 12)
    if (knock) return { target: "discard", cardId: c.id, knock: true, reason: "Discard the " + nm(c) + " and knock with " + pk.dw + ": " + why + ". " + (pk.dw <= 5 ? "That is low enough that the bot will rarely undercut you." : "The stock is nearly out, so end the hand now.") + " Tap the card, then press Knock." }
    return { target: "discard", cardId: c.id, knock: false, reason: "Discard the " + nm(c) + ": " + why + ", leaving " + pk.dw + " deadwood." + (pk.dw <= 10 ? " You could knock, but waiting should lower it." : "") }
}

// ---------------------------------------------------------------- Blackjack
// Basic strategy for the table in Blackjack.qml: 6 decks, dealer stands on soft 17, double on any first two cards,
// no splitting, no surrender, no double after hitting. A pair is played as its total.
function bjTotal(h) {
    var t = 0, aces = 0
    for (var i = 0; i < h.length; i++) { t += Math.min(10, h[i].r); if (h[i].r === 1) aces++ }
    var soft = false
    if (aces && t + 10 <= 21) { t += 10; soft = true }
    return { total: t, soft: soft }
}
function bjAction(total, soft, up) {           // up: 2..11 (ace = 11); returns "hit" | "stand" | "double"
    if (soft) {
        if (total >= 19) return "stand"
        if (total === 18) return up >= 3 && up <= 6 ? "double" : up <= 8 ? "stand" : "hit"
        if (total === 17) return up >= 3 && up <= 6 ? "double" : "hit"
        if (total >= 15) return up >= 4 && up <= 6 ? "double" : "hit"
        return up === 5 || up === 6 ? "double" : "hit"
    }
    if (total >= 17) return "stand"
    if (total >= 13) return up <= 6 ? "stand" : "hit"
    if (total === 12) return up >= 4 && up <= 6 ? "stand" : "hit"
    if (total === 11) return up <= 10 ? "double" : "hit"
    if (total === 10) return up <= 9 ? "double" : "hit"
    if (total === 9) return up >= 3 && up <= 6 ? "double" : "hit"
    return "hit"
}
// player: cards, upCard: dealer's face-up card, canDouble: two cards and enough chips. Returns {act, reason}
function blackjack(player, upCard, canDouble) {
    var t = bjTotal(player), up = upCard.r === 1 ? 11 : Math.min(10, upCard.r)
    var act = bjAction(t.total, t.soft, up)
    if (act === "double" && !canDouble) act = (t.soft && t.total === 18) || t.total >= 17 ? "stand" : "hit"
    var dealer = "Dealer shows " + (up === 11 ? "an ace" : up) + ": "
    var hand = (t.soft ? "soft " : "") + t.total
    var weak = up >= 2 && up <= 6
    var reason
    if (act === "stand") reason = dealer + "stand on " + hand + (weak && !t.soft ? ". The dealer is likely to bust." : t.total >= 17 ? ". It is already a strong hand." : ".")
    else if (act === "double") reason = dealer + "double on " + hand + ". It is your best chance to win, so put more on it and take one card."
    else if (t.soft || t.total <= 11) reason = dealer + "hit " + hand + ". One more card can't bust you and " + t.total + " is too low to stand on."
    else if (up >= 7) reason = dealer + "hit " + hand + ". The dealer probably ends on 17 or better, so " + t.total + " is not enough."
    else reason = dealer + "hit " + hand + ". The dealer is not likely enough to bust on a " + up + " for a " + t.total + " to stand."
    return { act: act, reason: reason }
}

// ---------------------------------------------------------------- Texas Hold'em
// Fast 5-7 card hand score (same ordering and values as Cards.js best(), which is too slow on the tablet for a
// few hundred samples): category * 15^5 + tiebreak ranks in base 15. r: ranks 2..14 (ace 14), s: suits, n: card count.
var RC = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], SC = [0, 0, 0, 0], SM = [0, 0, 0, 0]
var P5 = 759375
function straightHigh(mask) {
    var m = mask | ((mask >> 14) & 1) << 1             // ace also counts as 1
    for (var hi = 14; hi >= 5; hi--) if (((m >> (hi - 4)) & 31) === 31) return hi
    return 0
}
function pack(a) { var v = 0; for (var i = 0; i < 5; i++) v = v * 15 + (a[i] || 0); return v }
function kick(a, b, cnt) {                              // the cnt highest ranks present that are not a or b
    var out = []
    for (var y = 14; y >= 2 && out.length < cnt; y--) if (RC[y] > 0 && y !== a && y !== b) out.push(y)
    return out
}
function score7(r, s, n) {
    var i, x, fs = -1
    for (i = 0; i < 4; i++) { SC[i] = 0; SM[i] = 0 }
    for (x = 2; x <= 14; x++) RC[x] = 0
    var mask = 0
    for (i = 0; i < n; i++) { RC[r[i]]++; SC[s[i]]++; SM[s[i]] |= 1 << r[i]; mask |= 1 << r[i] }
    for (i = 0; i < 4; i++) if (SC[i] >= 5) fs = i
    if (fs >= 0) { var sf = straightHigh(SM[fs]); if (sf) return (sf === 14 ? 9 : 8) * P5 + sf * 50625 }
    var q = 0, t1 = 0, t2 = 0, p1 = 0, p2 = 0
    for (x = 14; x >= 2; x--) {
        var c = RC[x]
        if (c === 4) q = x
        else if (c === 3) { if (!t1) t1 = x; else if (!t2) t2 = x }
        else if (c === 2) { if (!p1) p1 = x; else if (!p2) p2 = x }
    }
    if (q) return 7 * P5 + pack([q].concat(kick(q, 0, 1)))
    if (t1 && (t2 || p1)) return 6 * P5 + pack([t1, t2 > p1 ? t2 : p1])
    if (fs >= 0) {
        var top = []
        for (x = 14; x >= 2 && top.length < 5; x--) if (SM[fs] & (1 << x)) top.push(x)
        return 5 * P5 + pack(top)
    }
    var st = straightHigh(mask)
    if (st) return 4 * P5 + st * 50625
    if (t1) return 3 * P5 + pack([t1].concat(kick(t1, 0, 2)))
    if (p2) return 2 * P5 + pack([p1, p2].concat(kick(p1, p2, 1)))
    if (p1) return P5 + pack([p1].concat(kick(p1, 0, 3)))
    return pack(kick(0, 0, 5))
}
// Monte Carlo win share of hole against `opp` random hands with the given board (a tie splits the pot). 
function equity(hole, board, opp, sims) {
    var known = {}, pr = [], ps = [], i, c
    function rk(c) { return c.r === 1 ? 14 : c.r }
    hole.concat(board).forEach(function(c) { known[rk(c) * 4 + c.s] = true })
    for (var x = 2; x <= 14; x++) for (var u = 0; u < 4; u++) if (!known[x * 4 + u]) { pr.push(x); ps.push(u) }
    var need = 5 - board.length + 2 * opp, n = pr.length, total = 0
    var mr = [0, 0, 0, 0, 0, 0, 0], ms = [0, 0, 0, 0, 0, 0, 0], or = [0, 0, 0, 0, 0, 0, 0], os = [0, 0, 0, 0, 0, 0, 0]
    for (i = 0; i < hole.length; i++) { mr[i] = rk(hole[i]); ms[i] = hole[i].s }
    for (i = 0; i < board.length; i++) { mr[2 + i] = or[2 + i] = rk(board[i]); ms[2 + i] = os[2 + i] = board[i].s }
    for (var t = 0; t < sims; t++) {
        for (i = 0; i < need; i++) {                     // partial shuffle: the first `need` slots become the random draw
            var j = i + Math.floor(Math.random() * (n - i))
            var a = pr[i]; pr[i] = pr[j]; pr[j] = a
            a = ps[i]; ps[i] = ps[j]; ps[j] = a
        }
        var p = 0
        for (i = board.length; i < 5; i++) { mr[2 + i] = or[2 + i] = pr[p]; ms[2 + i] = os[2 + i] = ps[p]; p++ }
        var me = score7(mr, ms, 7), share = 1
        for (var o = 0; o < opp && share > 0; o++) {
            or[0] = pr[p]; os[0] = ps[p]; p++; or[1] = pr[p]; os[1] = ps[p]; p++
            var sc = score7(or, os, 7)
            if (sc > me) share = 0
            else if (sc === me) share = share === 1 ? 0.5 : share * 2 / 3   // approximate: split with each tied hand
        }
        total += share
    }
    return total / sims
}

// o: {hole, board, opp (players still in against you), toCall, pot, canRaise, sims}. C = Cards.js (hand names only).
// Returns {act: "fold"|"check"|"call"|"raise", eq, reason}. Win chance is a quick Monte Carlo against random hands.
function holdem(C, o) {
    var opp = Math.max(1, o.opp), sims = Math.min(o.sims || 300, 300)
    var eq = equity(o.hole, o.board, opp, sims)
    var pct = Math.round(eq * 100), need = o.toCall
    var odds = need > 0 ? need / (o.pot + need) : 0
    var made = o.board.length >= 3 ? C.NAMES[C.category(C.best(o.hole.concat(o.board)))] : ""
    var lead = made ? made + ". " : ""
    var strong = eq > 1 / (opp + 1) + 0.2
    var act, reason
    if (strong && o.canRaise) { act = "raise"; reason = lead + "About " + pct + "% to win: raise." }
    else if (need === 0) { act = "check"; reason = lead + "About " + pct + "% to win: check, it costs nothing to see more." }
    else if (eq >= odds + 0.04 || (strong && !o.canRaise)) {
        act = "call"
        reason = lead + "About " + pct + "% to win and the call needs " + Math.round(odds * 100) + "% (" + need + " to win " + (o.pot + need) + "): call."
    } else {
        act = "fold"
        reason = lead + "About " + pct + "% to win, but the call needs " + Math.round(odds * 100) + "% (" + need + " to win " + (o.pot + need) + "): fold."
    }
    return { act: act, eq: eq, reason: reason }
}

if (typeof module !== "undefined") module.exports = { heartsPass: heartsPass, heartsPlay: heartsPlay, eightsPlay: eightsPlay, ginHint: ginHint, blackjack: blackjack, bjAction: bjAction, bjTotal: bjTotal, holdem: holdem, equity: equity, score7: score7, nm: nm }
