.pragma library
// Klaverjas (Rotterdam / Amsterdam): the rules, roem, scoring and the computer players. Pure logic, no Qt.
// Cards are {r, s}: r = 1 (ace), 7..13 (7, 8, 9, 10, J, Q, K); s = 0..3 (♠ ♥ ♦ ♣).
// Seats 0..3 go round the table; seats 0 and 2 are one team ("wij"), 1 and 3 the other ("zij").
var R32 = [1, 7, 8, 9, 10, 11, 12, 13]
var POWER_PLAIN = { 1: 7, 10: 6, 13: 5, 12: 4, 11: 3, 9: 2, 8: 1, 7: 0 }     // A 10 K Q J 9 8 7
var POWER_TRUMP = { 11: 7, 9: 6, 1: 5, 10: 4, 13: 3, 12: 2, 8: 1, 7: 0 }     // J 9 A 10 K Q 8 7
var PTS_PLAIN = { 1: 11, 10: 10, 13: 4, 12: 3, 11: 2, 9: 0, 8: 0, 7: 0 }
var PTS_TRUMP = { 11: 20, 9: 14, 1: 11, 10: 10, 13: 4, 12: 3, 8: 0, 7: 0 }
var SEQ = { 1: 7, 13: 6, 12: 5, 11: 4, 10: 3, 9: 2, 8: 1, 7: 0 }             // order for roem sequences: A K Q J 10 9 8 7
var LAST_TRICK = 10
var ALL_POINTS = 162                                                          // 152 in the cards + 10 for the last trick
var PIT_BONUS = 100

function id(c) { return c.s * 16 + c.r }
function same(a, b) { return a.r === b.r && a.s === b.s }
function has(hand, c) { for (var i = 0; i < hand.length; i++) if (same(hand[i], c)) return true; return false }
function points(c, trump) { return (c.s === trump ? PTS_TRUMP : PTS_PLAIN)[c.r] }
function power(c, trump) { return (c.s === trump ? POWER_TRUMP : POWER_PLAIN)[c.r] }

function shuffle(a, rng) {
    var f = rng || Math.random
    for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(f() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t }
    return a
}
function deck(rng) {
    var d = []
    for (var s = 0; s < 4; s++) for (var k = 0; k < 8; k++) d.push({ r: R32[k], s: s })
    return shuffle(d, rng)
}
// Deals 8 cards each. The turned card is the dealer's last card (it stays in the dealer's hand).
function deal(dealer, rng) {
    var d = deck(rng), hands = []
    for (var p = 0; p < 4; p++) hands.push(d.slice(p * 8, p * 8 + 8))
    return { hands: hands, turned: hands[dealer][7] }
}

// The seat that wins a trick ([{p, c}], the first card is the lead): the highest trump, else the highest card of the led suit.
function trickWinner(trick, trump) {
    var best = trick[0]
    for (var i = 1; i < trick.length; i++) {
        var x = trick[i]
        if (x.c.s === best.c.s ? power(x.c, trump) > power(best.c, trump) : x.c.s === trump) best = x
    }
    return best.p
}
function cardOf(trick, seat) { for (var i = 0; i < trick.length; i++) if (trick[i].p === seat) return trick[i].c; return null }

// The cards a player may play. Follow suit; trump led: go higher if you can; can't follow: trump (and overtrump) if you can,
// else anything. Rotterdam always makes you trump and overtrump; Amsterdam not when your partner is winning the trick (only when you can't follow suit: if trump is led you must still go higher).
// You never have to undertrump: when you can't overtrump you play another suit if you have one.
function legalPlays(hand, trick, trump, variant) {
    if (!trick.length) return hand.slice()
    var led = trick[0].c.s, cur = (trick[0].p + trick.length) % 4
    var win = trickWinner(trick, trump), partnerWins = win === (cur + 2) % 4
    var top = cardOf(trick, win)
    var free = variant === "amsterdam" && partnerWins
    var suited = hand.filter(function(c) { return c.s === led })
    function higher(list) { return list.filter(function(c) { return power(c, trump) > power(top, trump) }) }
    if (led === trump) {
        if (!suited.length) return hand.slice()
        var up = higher(suited)
        return up.length ? up : suited
    }
    if (suited.length) return suited
    var trumps = hand.filter(function(c) { return c.s === trump })
    if (free) {
        // partner is winning: any card, but never a trump lower than the partner's trump unless nothing else is left
        if (top.s !== trump) return hand.slice()
        var ok = hand.filter(function(c) { return c.s !== trump || power(c, trump) > power(top, trump) })
        return ok.length ? ok : hand.slice()
    }
    if (!trumps.length) return hand.slice()
    if (top.s !== trump) return trumps
    var over = higher(trumps)
    if (over.length) return over
    var rest = hand.filter(function(c) { return c.s !== trump })
    return rest.length ? rest : trumps
}

// Roem in one trick (all four cards, whoever played them): sequence of three 20, of four 50, king+queen of trump (stuk) 20
// (on top of a sequence), four of a kind 100, four jacks 200 (only 10, J, Q, K, A count).
function roemOf(cards, trump) {
    var out = { total: 0, seq: 0, stuk: false, four: 0 }
    for (var s = 0; s < 4; s++) {
        var idx = cards.filter(function(c) { return c.s === s }).map(function(c) { return SEQ[c.r] }).sort(function(a, b) { return a - b })
        var run = 1, longest = idx.length ? 1 : 0
        for (var i = 1; i < idx.length; i++) { run = idx[i] === idx[i - 1] + 1 ? run + 1 : 1; if (run > longest) longest = run }
        if (longest >= 3) { out.seq = longest >= 4 ? 4 : 3; out.total += longest >= 4 ? 50 : 20 }
    }
    if (has(cards, { r: 13, s: trump }) && has(cards, { r: 12, s: trump })) { out.stuk = true; out.total += 20 }
    var cnt = {}
    cards.forEach(function(c) { cnt[c.r] = (cnt[c.r] || 0) + 1 })
    ;[1, 10, 11, 12, 13].forEach(function(r) { if (cnt[r] === 4) { out.four = r === 11 ? 200 : 100; out.total += out.four } })
    return out
}

// A deal's score. pts and roem are [wij, zij] (pts include the last trick), nTricks the tricks each team took.
// The team that takes all 8 tricks gets 100 more (pit). The playing team needs more than the other team, else it is nat:
// it scores nothing and the other team gets everything.
function scoreDeal(playTeam, pts, roem, nTricks) {
    var r = [roem[0], roem[1]], pit = nTricks[0] === 8 ? 0 : nTricks[1] === 8 ? 1 : -1
    if (pit >= 0) r[pit] += PIT_BONUS
    var tot = [pts[0] + r[0], pts[1] + r[1]]
    var nat = tot[playTeam] <= tot[1 - playTeam]
    var score = nat ? (playTeam === 0 ? [0, tot[0] + tot[1]] : [tot[0] + tot[1], 0]) : tot
    return { score: score, nat: nat, pit: pit, totals: tot, pts: [pts[0], pts[1]], roem: r }
}

// ---- a deal in progress -------------------------------------------------------------------------------------------
function newState(hands, dealer, variant) {
    return { trump: -1, variant: variant, playTeam: -1, hands: hands.map(function(h) { return h.slice() }), trick: [], turn: (dealer + 1) % 4,
             pts: [0, 0], roem: [0, 0], nTricks: [0, 0], count: 0, gone: new Array(64).fill(0), hist: [] }
}
function legal(st) { return legalPlays(st.hands[st.turn], st.trick, st.trump, st.variant) }
// Puts a card on the table for the player to move; true when that completes the trick (then call resolveTrick).
function playCard(st, c) {
    var h = st.hands[st.turn]
    for (var i = 0; i < h.length; i++) if (same(h[i], c)) { h.splice(i, 1); break }
    st.trick.push({ p: st.turn, c: c })
    st.gone[id(c)] = 1
    if (st.trick.length < 4) { st.turn = (st.turn + 1) % 4; return false }
    return true
}
// Gives the full trick to its winner. award false = the winner forgot to claim the roem. Returns the trick record.
function resolveTrick(st, award) {
    var w = trickWinner(st.trick, st.trump), t = w % 2
    var cards = st.trick.map(function(x) { return x.c })
    var p = 0
    cards.forEach(function(c) { p += points(c, st.trump) })
    if (st.count === 7) p += LAST_TRICK
    var avail = roemOf(cards, st.trump).total, rm = award === false ? 0 : avail
    st.pts[t] += p; st.roem[t] += rm; st.nTricks[t]++; st.count++
    var rec = { cards: st.trick, winner: w, pts: p, roem: rm, avail: avail }
    if (st.hist) st.hist.push(rec)
    st.trick = []; st.turn = w
    return rec
}
function result(st) { return scoreDeal(st.playTeam, st.pts, st.roem, st.nTricks) }
// The saved form has no `gone` table; this puts it back.
function restore(o) {
    var st = { trump: o.trump, variant: o.variant, playTeam: o.playTeam, hands: o.hands, trick: o.trick, turn: o.turn, pts: o.pts, roem: o.roem,
               nTricks: o.nTricks, count: o.count, gone: new Array(64).fill(0), hist: o.hist }
    st.hist.forEach(function(h) { h.cards.forEach(function(x) { st.gone[id(x.c)] = 1 }) })
    st.trick.forEach(function(x) { st.gone[id(x.c)] = 1 })
    return st
}
function dump(st) {
    return { trump: st.trump, variant: st.variant, playTeam: st.playTeam, hands: st.hands, trick: st.trick, turn: st.turn, pts: st.pts, roem: st.roem,
             nTricks: st.nTricks, count: st.count, hist: st.hist }
}

// ---- checking saved data ------------------------------------------------------------------------------------------
function isInt(v, lo, hi) { return typeof v === "number" && Math.floor(v) === v && v >= lo && v <= hi }
function okCard(c) { return !!c && isInt(c.s, 0, 3) && R32.indexOf(c.r) >= 0 }
function okPair(a, lo, hi) { return Array.isArray(a) && a.length === 2 && isInt(a[0], lo, hi) && isInt(a[1], lo, hi) }
function okState(st, phase) {
    if (!st || !Array.isArray(st.hands) || st.hands.length !== 4 || !Array.isArray(st.trick) || !Array.isArray(st.hist)) return false
    if (!isInt(st.count, 0, 8) || !isInt(st.turn, 0, 3) || !isInt(st.trump, -1, 3) || !isInt(st.playTeam, -1, 1)) return false
    if (["rotterdam", "amsterdam"].indexOf(st.variant) < 0 || !okPair(st.pts, 0, 400) || !okPair(st.roem, 0, 2000) || !okPair(st.nTricks, 0, 8)) return false
    if (st.nTricks[0] + st.nTricks[1] !== st.count || st.hist.length !== st.count || st.trick.length > 4) return false
    var seen = {}, n = 0
    function take(c) { if (!okCard(c) || seen[id(c)]) return false; seen[id(c)] = 1; n++; return true }
    for (var p = 0; p < 4; p++) {
        if (!Array.isArray(st.hands[p])) return false
        for (var i = 0; i < st.hands[p].length; i++) if (!take(st.hands[p][i])) return false
    }
    for (var k = 0; k < st.trick.length; k++) if (!isInt(st.trick[k].p, 0, 3) || !take(st.trick[k].c)) return false
    for (var h = 0; h < st.hist.length; h++) {
        var t = st.hist[h]
        if (!t || !Array.isArray(t.cards) || t.cards.length !== 4 || !isInt(t.winner, 0, 3) || !isInt(t.pts, 0, 300) || !isInt(t.roem, 0, 400) || !isInt(t.avail, 0, 400)) return false
        for (var q = 0; q < 4; q++) if (!isInt(t.cards[q].p, 0, 3) || !take(t.cards[q].c)) return false
    }
    if (n !== 32) return false
    if (phase === "bid") return st.trump === -1 && st.playTeam === -1 && st.count === 0 && !st.trick.length
    if (st.trump < 0 || st.playTeam < 0) return false
    if (phase === "claim" || phase === "collect") return st.trick.length === 4
    if (phase === "dealover") return st.count === 8 && !st.trick.length
    return st.trick.length < 4 && st.count < 8
}
// A saved game in progress ("klaverjas_game"); false for anything that doesn't fit.
function validGame(g) {
    if (!g || typeof g !== "object") return false
    if (["bid", "play", "collect", "claim", "dealover"].indexOf(g.phase) < 0 || ["propose", "choose"].indexOf(g.stage) < 0) return false
    if ([8, 16].indexOf(g.gameLen) < 0 || ["verplicht", "vrij"].indexOf(g.trumpMode) < 0) return false
    if (!isInt(g.dealer, 0, 3) || !isInt(g.bidSeat, 0, 3) || !isInt(g.passes, 0, 4) || !okCard(g.turned)) return false
    if (!Array.isArray(g.sheet) || g.sheet.length > g.gameLen || (g.phase === "dealover" ? g.sheet.length < 1 : g.sheet.length >= g.gameLen)) return false
    for (var i = 0; i < g.sheet.length; i++) {
        var e = g.sheet[i]
        if (!e || !isInt(e.team, 0, 1) || !isInt(e.trump, 0, 3) || !okPair(e.score, 0, 5000) || !okPair(e.pts, 0, 400) || !okPair(e.roem, 0, 2000)
            || typeof e.nat !== "boolean" || !isInt(e.pit, -1, 1)) return false
    }
    return okState(g.st, g.phase)
}

// ---- the computer players -------------------------------------------------------------------------------------------
// How much a hand is worth with `suit` as trump: trump points, a bonus per trump beyond two, side aces, stuk.
function suitValue(hand, suit) {
    var v = 0, n = 0
    hand.forEach(function(c) {
        if (c.s === suit) { v += PTS_TRUMP[c.r]; n++ }
        else if (c.r === 1) v += 8
    })
    if (has(hand, { r: 13, s: suit }) && has(hand, { r: 12, s: suit })) v += 8
    return v + 6 * Math.max(0, n - 2)
}
function wantsToPlay(hand, suit, level, rng) {
    var need = level === "hard" ? 44 : level === "easy" ? 40 + 12 * ((rng || Math.random)() - 0.5) : 46
    return suitValue(hand, suit) >= need
}
function chooseSuit(hand, level, rng) {
    if (level === "easy" && (rng || Math.random)() < 0.25) return Math.floor((rng || Math.random)() * 4)
    var best = 0
    for (var s = 1; s < 4; s++) if (suitValue(hand, s) > suitValue(hand, best)) best = s
    return best
}

// true when no card of c's suit that is still out (not played, not in `hand`) beats it
function isMaster(c, st, hand) {
    var p = power(c, st.trump)
    for (var k = 0; k < 8; k++) {
        var o = { r: R32[k], s: c.s }
        if (o.r !== c.r && power(o, st.trump) > p && !st.gone[id(o)] && !has(hand, o)) return false
    }
    return true
}
function lowest(list, trump) {
    var b = list[0]
    for (var i = 1; i < list.length; i++) {
        var a = list[i]
        if (points(a, trump) < points(b, trump) || (points(a, trump) === points(b, trump) && power(a, trump) < power(b, trump))) b = a
    }
    return b
}
// The standard play for the player to move, with a reason code: only, lead_trump, lead_master, lead_low, win, smear, dump.
function heuristic(st) {
    var seat = st.turn, hand = st.hands[seat], T = st.trump, trick = st.trick
    var lg = legalPlays(hand, trick, T, st.variant)
    if (lg.length === 1) return { c: lg[0], why: "only" }
    var plain = lg.filter(function(c) { return c.s !== T }), trumps = lg.filter(function(c) { return c.s === T })
    if (!trick.length) {
        if (seat % 2 === st.playTeam && trumps.length) {
            var top = trumps[0]
            trumps.forEach(function(c) { if (power(c, T) > power(top, T)) top = c })
            if (power(top, T) >= 6 && isMaster(top, st, hand)) return { c: top, why: "lead_trump" }
        }
        var masters = plain.filter(function(c) { return isMaster(c, st, hand) })
        if (masters.length) {
            var m = masters[0]
            masters.forEach(function(c) { if (points(c, T) > points(m, T)) m = c })
            return { c: m, why: "lead_master" }
        }
        return { c: lowest(plain.length ? plain : trumps, T), why: "lead_low" }
    }
    var last = trick.length === 3, base = 0
    trick.forEach(function(x) { base += points(x.c, T) })
    if (st.count === 7) base += LAST_TRICK
    var bestC = null, bestV = -1e9, bestWhy = "dump"
    lg.forEach(function(c) {
        var t2 = trick.concat([{ p: seat, c: c }]), w = trickWinner(t2, T), mine = w % 2 === seat % 2
        var wc = cardOf(t2, w)
        var tot = base + points(c, T) + roemOf(t2.map(function(x) { return x.c }), T).total
        var conf = last || isMaster(wc, st, hand) ? 1 : 0.6
        var v = mine ? (tot - (w === seat ? points(c, T) : 0)) * conf : -tot * conf
        v -= 0.05 * power(c, T) + (c.s === T ? 0.3 : 0)
        if (v > bestV) { bestV = v; bestC = c; bestWhy = w === seat ? "win" : mine && points(c, T) > 0 ? "smear" : "dump" }
    })
    return { c: bestC, why: bestWhy }
}

function voidsOf(st) {
    var v = [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]]
    function scan(cards) { for (var i = 1; i < cards.length; i++) if (cards[i].c.s !== cards[0].c.s) v[cards[i].p][cards[0].c.s] = 1 }
    ;(st.hist || []).forEach(function(h) { scan(h.cards) })
    if (st.trick.length) scan(st.trick)
    return v
}
// A random deal of the cards `seat` can't see, to the other players' hand sizes, avoiding suits they showed they lack.
function sample(st, seat, voids, rng) {
    var unseen = []
    for (var s = 0; s < 4; s++) for (var k = 0; k < 8; k++) {
        var c = { r: R32[k], s: s }
        if (!st.gone[id(c)] && !has(st.hands[seat], c)) unseen.push(c)
    }
    for (var attempt = 0; attempt < 31; attempt++) {
        shuffle(unseen, rng)
        var used = [], hands = [], ok = true
        for (var p = 0; p < 4 && ok; p++) {
            if (p === seat) { hands.push(st.hands[p].slice()); continue }
            var h = []
            for (var i = 0; i < unseen.length && h.length < st.hands[p].length; i++)
                if (!used[i] && (attempt === 30 || !voids[p][unseen[i].s])) { h.push(unseen[i]); used[i] = true }
            if (h.length < st.hands[p].length) ok = false
            hands.push(h)
        }
        if (ok) return hands
    }
    return null
}
function simFrom(st, hands) {
    return { trump: st.trump, variant: st.variant, playTeam: st.playTeam, hands: hands.map(function(h) { return h.slice() }), trick: st.trick.slice(), turn: st.turn,
             pts: st.pts.slice(), roem: st.roem.slice(), nTricks: st.nTricks.slice(), count: st.count, gone: st.gone.slice(), hist: null }
}
function playOut(sim) {
    while (sim.count < 8) {
        if (playCard(sim, heuristic(sim).c)) resolveTrick(sim)
    }
}
// The card the player to move plays. easy: often random; normal: the standard play; hard: tries every legal card on random
// deals of the hidden cards (stops after opts.ms milliseconds or opts.samples deals) and keeps the best average result.
function choosePlay(st, level, opts) {
    var o = opts || {}, rng = o.rng || Math.random
    var lg = legal(st)
    if (lg.length === 1) return lg[0]
    if (level === "easy" && rng() < 0.35) return lg[Math.floor(rng() * lg.length)]
    if (level !== "hard") return heuristic(st).c
    var seat = st.turn, team = seat % 2, voids = voidsOf(st), sums = lg.map(function() { return 0 })
    var t0 = Date.now(), n = 0, maxN = o.samples || 40, ms = o.ms || 700
    while (n < maxN && (n < 2 || Date.now() - t0 < ms)) {
        var hands = sample(st, seat, voids, rng)
        if (!hands) break
        for (var i = 0; i < lg.length; i++) {
            var sim = simFrom(st, hands)
            if (playCard(sim, lg[i])) resolveTrick(sim)
            playOut(sim)
            var r = result(sim)
            sums[i] += r.score[team] - r.score[1 - team]
        }
        n++
    }
    if (!n) return heuristic(st).c
    var b = 0
    for (var j = 1; j < lg.length; j++)
        if (sums[j] > sums[b] || (sums[j] === sums[b] && power(lg[j], st.trump) < power(lg[b], st.trump))) b = j
    return lg[b]
}

if (typeof module !== "undefined") module.exports = { R32: R32, id: id, same: same, points: points, power: power, deck: deck, deal: deal, trickWinner: trickWinner,
    legalPlays: legalPlays, roemOf: roemOf, scoreDeal: scoreDeal, newState: newState, legal: legal, playCard: playCard, resolveTrick: resolveTrick,
    result: result, restore: restore, dump: dump, validGame: validGame, suitValue: suitValue, wantsToPlay: wantsToPlay, chooseSuit: chooseSuit,
    heuristic: heuristic, choosePlay: choosePlay, LAST_TRICK: LAST_TRICK, ALL_POINTS: ALL_POINTS }
