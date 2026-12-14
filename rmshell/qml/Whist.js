.pragma library
// Whist and Oh Hell (nomination whist): pure logic (deal, following suit, trick winner, scoring, computer players).
// Cards are {r: 1..13 (A..K, ace high), s: 0..3 (♠ ♥ ♦ ♣)}. Seats go round the table 0 (you), 1 (left), 2, ...; play goes 0 -> 1 -> 2.
// Whist: 4 seats, 13 cards each, seats 0 and 2 against 1 and 3. Oh Hell: 3 to 5 seats, each for itself, a hand size that changes per round.
var BOOK = 6                    // whist: the first six tricks of a side score nothing
var GAME = { SHORT: 5, LONG: 10 }

function id(c) { return c.s * 16 + c.r }
function same(a, b) { return a.r === b.r && a.s === b.s }
function rankOf(c) { return c.r === 1 ? 14 : c.r }
function has(hand, c) { for (var i = 0; i < hand.length; i++) if (same(hand[i], c)) return true; return false }
function shuffle(a, rng) {
    rng = rng || Math.random
    for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(rng() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t }
    return a
}
function deck(rng) {
    var d = []
    for (var s = 0; s < 4; s++) for (var r = 1; r <= 13; r++) d.push({ r: r, s: s })
    return shuffle(d, rng)
}
// Deals `size` cards to each of n seats, one at a time from the player left of the dealer. Whist deals the whole deck and the turned
// card is the dealer's last one; with fewer cards dealt the turned card is the top of the stock.
function deal(n, size, dealer, rng) {
    var d = deck(rng), hands = []
    for (var p = 0; p < n; p++) hands.push([])
    for (var k = 0; k < n * size; k++) hands[(dealer + 1 + k) % n].push(d[k])
    return { hands: hands, turned: n * size < 52 ? d[n * size] : hands[dealer][size - 1] }
}
// Hand sizes of the rounds of an Oh Hell game: start down to 1, then (unless downOnly) back up to start.
function roundSizes(start, downOnly) {
    var a = []
    for (var s = start; s >= 1; s--) a.push(s)
    if (!downOnly) for (s = 2; s <= start; s++) a.push(s)
    return a
}

// ---- tricks ----------------------------------------------------------------------------------------------------------------
// Cards that may be played: follow the suit led when you can, otherwise anything.
function legalPlays(hand, trick) {
    if (!trick.length) return hand.slice()
    var follow = hand.filter(function(c) { return c.s === trick[0].c.s })
    return follow.length ? follow : hand.slice()
}
// does card a beat card b (the best so far) when `led` was led; trump is -1 for no trump
function beats(a, b, led, trump) {
    if (a.s === b.s) return (a.s === led || a.s === trump) && rankOf(a) > rankOf(b)
    return a.s === trump
}
// trick = [{p, c}] in play order; returns the seat that wins it
function trickWinner(trick, trump) {
    var led = trick[0].c.s, best = trick[0]
    for (var i = 1; i < trick.length; i++) if (beats(trick[i].c, best.c, led, trump)) best = trick[i]
    return best.p
}
function cardOf(trick, seat) { for (var i = 0; i < trick.length; i++) if (trick[i].p === seat) return trick[i].c; return null }

// ---- a round ---------------------------------------------------------------------------------------------------------------
// A new round (a hand of whist). noTrump: nobody turns a card up. honours = how many of A K Q J of trump each whist side was dealt.
function newRound(mode, n, size, dealer, noTrump, rng) {
    var d = deal(n, size, dealer, rng), trump = noTrump ? -1 : d.turned.s, honours = [0, 0], won = [], bids = []
    for (var p = 0; p < n; p++) { won.push(0); bids.push(-1) }
    if (mode === "whist") d.hands.forEach(function(h, p) { h.forEach(function(c) { if (c.s === trump && (c.r === 1 || c.r >= 11)) honours[p % 2]++ }) })
    return { mode: mode, n: n, hs: size, dealer: dealer, trump: trump, turned: noTrump ? null : d.turned, hands: d.hands, trick: [],
             turn: (dealer + 1) % n, leader: (dealer + 1) % n, count: 0, won: won, bids: bids, hist: [], honours: honours }
}
// Plays card c for the seat to move; true when that completes the trick.
function playCard(st, c) {
    var h = st.hands[st.turn]
    for (var i = 0; i < h.length; i++) if (same(h[i], c)) { h.splice(i, 1); break }
    st.trick.push({ p: st.turn, c: c })
    st.turn = (st.turn + 1) % st.n
    return st.trick.length === st.n
}
// Gives the full trick to its winner, who leads next. Returns the winner.
function resolveTrick(st) {
    var w = trickWinner(st.trick, st.trump)
    st.won[w]++; st.count++
    st.hist.push({ cards: st.trick, winner: w })
    st.trick = []; st.turn = w; st.leader = w
    return w
}

// ---- scoring ---------------------------------------------------------------------------------------------------------------
// The bid the dealer may not make in Oh Hell (it would make the bids add up to the hand size); -1 when none.
function hookBid(st, seat) {
    var sum = 0
    for (var p = 0; p < st.n; p++) if (p !== seat) sum += st.bids[p]
    var f = st.hs - sum
    return f >= 0 && f <= st.hs ? f : -1
}
// Oh Hell: 10 + bid when you took exactly your bid; otherwise nothing, or minus the difference.
function ohPoints(bid, won, minus) { return bid === won ? 10 + bid : minus ? -Math.abs(bid - won) : 0 }
// Whist: a side scores a point for each trick over six; honours (A K Q J of trump): all four score 4, three score 2.
function whistHand(st, honoursOn) {
    var tricks = [st.won[0] + st.won[2], st.won[1] + st.won[3]], pts = [], hon = []
    for (var t = 0; t < 2; t++) {
        pts.push(Math.max(0, tricks[t] - BOOK))
        hon.push(honoursOn ? (st.honours[t] === 4 ? 4 : st.honours[t] === 3 ? 2 : 0) : 0)
    }
    return { tricks: tricks, pts: pts, hon: hon }
}
function reached(scores, to) { return scores[0] >= to ? 0 : scores[1] >= to ? 1 : -1 }
// Adds a whist hand to the scores: tricks first; honours only count when the tricks did not already end the game, and a side that
// started the deal one point short of the game ("at four" in short whist) cannot score them.
// Returns { scores, hon (honour points that counted), winner (side 0/1 or -1) }.
function whistApply(scores, hand, to) {
    var s = [scores[0] + hand.pts[0], scores[1] + hand.pts[1]], hon = [0, 0], w = reached(s, to)
    if (w < 0) { hon = hand.hon.map(function(v, t) { return scores[t] >= to - 1 ? 0 : v }); s = [s[0] + hon[0], s[1] + hon[1]]; w = reached(s, to) }
    return { scores: s, hon: hon, winner: w }
}
// A finished round: the sheet entry, the new running scores, and the winners (sides or seats) once the game is over.
// rules: { mode, n, sizes, hook, minus, honours, to }; sheetLen = rounds finished before this one.
function roundEntry(rules, st, scores, sheetLen) {
    if (rules.mode === "whist") {
        var h = whistHand(st, rules.honours), a = whistApply(scores, h, rules.to)
        return { entry: { trump: st.trump, tricks: h.tricks, pts: h.pts, hon: a.hon }, scores: a.scores, winners: a.winner < 0 ? [] : [a.winner] }
    }
    var pts = st.bids.map(function(b, p) { return ohPoints(b, st.won[p], rules.minus) })
    var tot = scores.map(function(v, p) { return v + pts[p] })
    var over = sheetLen + 1 >= rules.sizes.length, top = Math.max.apply(null, tot)
    return { entry: { size: st.hs, trump: st.trump, bids: st.bids.slice(), won: st.won.slice(), pts: pts }, scores: tot,
             winners: over ? tot.map(function(v, p) { return v === top ? p : -1 }).filter(function(p) { return p >= 0 }) : [] }
}

// ---- the computer players ---------------------------------------------------------------------------------------------------
// Every card not in `hand`, not played, and (Oh Hell) not the turned card from the stock: the cards other players may hold.
function unseenCards(st, hand) {
    var gone = {}, un = []
    hand.forEach(function(c) { gone[id(c)] = 1 })
    st.trick.forEach(function(x) { gone[id(x.c)] = 1 })
    st.hist.forEach(function(t) { t.cards.forEach(function(x) { gone[id(x.c)] = 1 }) })
    if (st.mode !== "whist" && st.turned) gone[id(st.turned)] = 1
    for (var s = 0; s < 4; s++) for (var r = 1; r <= 13; r++) if (!gone[id({ r: r, s: s })]) un.push({ r: r, s: s })
    return un
}
// voids[p][s] is true when seat p failed to follow suit s earlier, so holds none of it
function voidsOf(st) {
    var v = []
    for (var p = 0; p < st.n; p++) v.push([false, false, false, false])
    function scan(cards) { for (var i = 1; i < cards.length; i++) if (cards[i].c.s !== cards[0].c.s) v[cards[i].p][cards[0].c.s] = true }
    st.hist.forEach(function(t) { scan(t.cards) })
    if (st.trick.length) scan(st.trick)
    return v
}
// Raw strength of a starting hand in Oh Hell: for each card the chance that nobody holds a higher card of its suit, less the chance
// that an opponent who has run out of the suit trumps it. It overrates small hands and underrates big ones, so estimateTricks scales it.
function rawStrength(hand, trump, hs, n, turned) {
    var U = 52 - hs - (turned ? 1 : 0), q = Math.min(1, (n - 1) * hs / U), est = 0, mine = [0, 0, 0, 0], r, s
    hand.forEach(function(c) { mine[c.s]++ })
    function unseenIn(suit) { return 13 - mine[suit] - (turned && turned.s === suit ? 1 : 0) }
    var tU = trump >= 0 ? unseenIn(trump) : 0, hasTrump = 1 - Math.pow(1 - tU / U, hs)
    hand.forEach(function(c) {
        var h = 0
        for (r = 1; r <= 13; r++) if (rankOf({ r: r }) > rankOf(c) && !has(hand, { r: r, s: c.s }) && !(turned && turned.r === r && turned.s === c.s)) h++
        var p = Math.pow(1 - q, h)
        if (trump >= 0 && c.s !== trump) {
            var voidP = Math.pow(Math.max(0, 1 - unseenIn(c.s) / U), hs)
            p *= Math.pow(1 - voidP * hasTrump, n - 1)
        }
        est += p
    })
    // a short side suit lets low trumps ruff
    if (trump >= 0 && hs >= 3) {
        var low = hand.filter(function(c) { return c.s === trump }).length
        for (s = 0; s < 4; s++) if (s !== trump && mine[s] === 0 && low > 0) { est += 0.3; low-- }
    }
    return est
}
// Mean rawStrength of a random hand divided by the fair share hs / n, for n = 3, 4, 5 players and hand sizes 1..10 (measured by a test).
var RAW_MEAN = [[1.78, 1.30, 1.27, 1.07, 0.92, 0.80, 0.71, 0.65, 0.59, 0.54],
                [1.87, 1.20, 1.19, 0.96, 0.80, 0.69, 0.61, 0.55, 0.50, 0.46],
                [1.85, 1.07, 1.12, 0.88, 0.72, 0.61, 0.54, 0.49, 0.45, 0.42]]
// Expected number of tricks a starting hand takes in Oh Hell; over all hands it averages the fair share hs / n.
function estimateTricks(hand, trump, hs, n, turned) {
    return rawStrength(hand, trump, hs, n, turned) / RAW_MEAN[n - 3][hs - 1]
}
// Pick the allowed bid nearest to `want` (a fraction), not `bad` (the hook bid or -1).
function nearestBid(want, hs, bad) {
    var best = -1
    for (var b = 0; b <= hs; b++) {
        if (b === bad) continue
        if (best < 0 || Math.abs(b - want) < Math.abs(best - want) - 1e-9) best = b
    }
    return best
}
// The computer's bid: its estimate, rounded; easy and normal are less exact. bad = forbidden bid or -1.
function botBid(hand, st, level, bad, rng) {
    rng = rng || Math.random
    var est = estimateTricks(hand, st.trump, st.hs, st.n, st.turned)
    if (level === "easy") est += (rng() - 0.5) * 2.6
    else if (level === "normal") est += (rng() - 0.5) * 0.8
    return nearestBid(est, st.hs, bad)
}

function lowest(list, trump) {
    var key = function(c) { return rankOf(c) + (c.s === trump ? 20 : 0) }, b = list[0]
    for (var i = 1; i < list.length; i++) if (key(list[i]) < key(b)) b = list[i]
    return b
}
function highest(list, trump) {
    var key = function(c) { return rankOf(c) + (c.s === trump ? 20 : 0) }, b = list[0]
    for (var i = 1; i < list.length; i++) if (key(list[i]) > key(b)) b = list[i]
    return b
}
// What the seat to move is after: whist always wants tricks (with the partner across); in Oh Hell it wants tricks only while short of its bid.
function goalOf(st, seat) {
    if (st.mode === "whist") return { win: true, partner: (seat + 2) % 4 }
    return { win: st.bids[seat] > st.won[seat], partner: -1 }
}
// The card for the seat to move, with a reason code: only, lead_sure, lead_high, lead_short, lead_low, win_sure, win_cheap, win_trump,
// partner, dump, duck, dump_high, forced. Easy plays at random half the time; normal uses the rules of thumb; hard also counts the
// cards played and the suits players showed they lack.
function choosePlay(st, level, rng) {
    rng = rng || Math.random
    var seat = st.turn, hand = st.hands[seat], legal = legalPlays(hand, st.trick), T = st.trump
    if (legal.length === 1) return { c: legal[0], why: "only" }
    if (level === "easy" && rng() < 0.5) return { c: legal[Math.floor(rng() * legal.length)], why: "dump" }
    var deep = level === "hard", g = goalOf(st, seat), un = deep ? unseenCards(st, hand) : [], voids = deep ? voidsOf(st) : null
    var trumpOut = un.some(function(c) { return c.s === T })
    var higherOut = function(c) { return un.filter(function(x) { return x.s === c.s && rankOf(x) > rankOf(c) }).length }
    // no higher card of its suit is out, and nobody who is known to lack the suit can trump it
    var master = function(c) {
        if (!deep || higherOut(c) > 0) return false
        if (c.s === T || !trumpOut) return true
        for (var p = 0; p < st.n; p++) if (p !== seat && voids[p][c.s]) return false
        return true
    }
    var tr, i
    if (!st.trick.length) {
        if (g.win) {
            var sure = legal.filter(master)
            if (!deep) sure = legal.filter(function(c) { return c.r === 1 && c.s !== T })
            if (sure.length) return { c: highest(sure, T), why: "lead_sure" }
            tr = legal.filter(function(c) { return c.s === T && rankOf(c) >= 13 })
            if (tr.length) return { c: highest(tr, T), why: "lead_high" }
            var side = legal.filter(function(c) { return c.s !== T })
            if (!side.length) return { c: lowest(legal, T), why: "lead_low" }
            var cnt = [0, 0, 0, 0]
            hand.forEach(function(c) { cnt[c.s]++ })
            var fewest = side[0].s
            side.forEach(function(c) { if (cnt[c.s] < cnt[fewest]) fewest = c.s })
            return { c: lowest(side.filter(function(c) { return c.s === fewest }), T), why: "lead_short" }
        }
        if (!deep) return { c: lowest(legal, T), why: "lead_low" }
        // the card least likely to win: many higher cards still out, and not a trump
        var others = 0
        for (i = 0; i < st.n; i++) if (i !== seat) others += st.hands[i].length
        var q = Math.min(1, others / Math.max(1, un.length)), pick = legal[0], pv = 2
        legal.forEach(function(c) {
            var v = (c.s === T ? 1 : 0) + Math.pow(1 - q, higherOut(c)) + rankOf(c) / 1000
            if (v < pv) { pv = v; pick = c }
        })
        return { c: pick, why: "lead_low" }
    }
    var led = st.trick[0].c.s, winSeat = trickWinner(st.trick, T), winCard = cardOf(st.trick, winSeat)
    var last = st.trick.length === st.n - 1
    var winners = legal.filter(function(c) { return beats(c, winCard, led, T) })
    if (g.win) {
        if (g.partner === winSeat) {
            var secure = winners.filter(master)
            if (deep && !last && !master(winCard) && secure.length) return { c: lowest(secure, T), why: "win_sure" }
            return { c: lowest(legal, T), why: "partner" }
        }
        if (!winners.length) return { c: lowest(legal, T), why: "dump" }
        var m = deep && !last ? winners.filter(master) : []
        var w = lowest(m.length ? m : winners, T)
        return { c: w, why: w.s !== led ? "win_trump" : m.length ? "win_sure" : "win_cheap" }
    }
    var safe = legal.filter(function(c) { return !beats(c, winCard, led, T) })
    if (!safe.length) return { c: lowest(legal, T), why: "forced" }
    var inSuit = safe.filter(function(c) { return c.s === led })
    if (inSuit.length) return { c: highest(inSuit, T), why: "duck" }
    return { c: highest(safe, T), why: "dump_high" }
}

// ---- the hard computer: tries each card on random deals of the hidden cards ---------------------------------------------------
// A random deal of the cards `seat` can't see, to the other players' hand sizes, avoiding suits they showed they lack.
function sampleHands(st, seat, un, voids, rng) {
    var first = []
    if (st.mode === "whist" && seat !== st.dealer && st.turned) {         // the turned card is the dealer's until it is played
        var k = un.findIndex(function(c) { return same(c, st.turned) })
        if (k >= 0) first = un.splice(k, 1)
    }
    for (var attempt = 0; attempt < 31; attempt++) {
        var pool = shuffle(un.slice(), rng), hands = [], ok = true
        for (var p = 0; p < st.n && ok; p++) {
            if (p === seat) { hands.push(st.hands[p].slice()); continue }
            var h = p === st.dealer ? first.slice() : []
            for (var i = pool.length - 1; i >= 0 && h.length < st.hands[p].length; i--)
                if (attempt === 30 || !voids[p][pool[i].s]) h.push(pool.splice(i, 1)[0])
            if (h.length < st.hands[p].length) ok = false
            hands.push(h)
        }
        if (ok) return hands
    }
    return null
}
// A search for the best card of the seat to move; step it with stepSearch until it is done, then read bestCard.
function newSearch(st, rng) {
    var hand = st.hands[st.turn], legal = legalPlays(hand, st.trick)
    return { st: st, seat: st.turn, legal: legal, sums: legal.map(function() { return 0 }), samples: 0, t0: Date.now(), done: legal.length < 2,
             un: unseenCards(st, hand), voids: voidsOf(st), rng: rng || Math.random }
}
var SAMPLES = 150, SEARCH_MS = 1200
// Runs samples for about `ms` milliseconds (at least one). The value of a deal for the seat: whist, the tricks its side takes;
// Oh Hell, how near it comes to its bid, with a bonus for hitting it.
function stepSearch(s, ms) {
    var st = s.st, t0 = Date.now()
    do {
        var hands = sampleHands(st, s.seat, s.un.slice(), s.voids, s.rng)
        if (!hands) { s.done = true; return }
        for (var i = 0; i < s.legal.length; i++) {
            var sim = { mode: st.mode, n: st.n, hs: st.hs, dealer: st.dealer, trump: st.trump, turned: st.turned, hands: hands.map(function(h) { return h.slice() }),
                        trick: st.trick.slice(), turn: st.turn, leader: st.leader, count: st.count, won: st.won.slice(), bids: st.bids, hist: [], honours: st.honours }
            if (playCard(sim, s.legal[i])) resolveTrick(sim)
            while (sim.count < sim.hs) if (playCard(sim, choosePlay(sim, "normal", s.rng).c)) resolveTrick(sim)
            s.sums[i] += st.mode === "whist" ? sim.won[s.seat] + sim.won[(s.seat + 2) % 4]
                                             : -Math.abs(st.bids[s.seat] - sim.won[s.seat]) + (st.bids[s.seat] === sim.won[s.seat] ? 1 : 0)
        }
        s.samples++
    } while (Date.now() - t0 < ms && s.samples < SAMPLES)
    if (s.samples >= SAMPLES || Date.now() - s.t0 > SEARCH_MS) s.done = true
}
// The card the search found best (ties go to the normal play).
function bestCard(s) {
    var base = choosePlay(s.st, "normal", s.rng).c, b = 0
    for (var i = 0; i < s.legal.length; i++)
        if (s.sums[i] > s.sums[b] || (s.sums[i] === s.sums[b] && same(s.legal[i], base))) b = i
    return s.legal[b]
}

// ---- saved games -----------------------------------------------------------------------------------------------------------
function isInt(v, lo, hi) { return typeof v === "number" && Math.floor(v) === v && v >= lo && v <= hi }
function okCard(c) { return !!c && isInt(c.s, 0, 3) && isInt(c.r, 1, 13) }
function okInts(a, len, lo, hi) { return Array.isArray(a) && a.length === len && a.every(function(v) { return isInt(v, lo, hi) }) }
function okRules(r) {
    if (!r || ["whist", "ohhell"].indexOf(r.mode) < 0 || typeof r.hook !== "boolean" || typeof r.minus !== "boolean" || typeof r.honours !== "boolean") return false
    if (typeof r.noTrumpLast !== "boolean") return false
    if (r.mode === "whist") return r.n === 4 && r.noTrumpLast === false && [GAME.SHORT, GAME.LONG].indexOf(r.to) >= 0 && Array.isArray(r.sizes) && r.sizes.length === 1 && r.sizes[0] === 13
    if (!isInt(r.n, 3, 5) || !Array.isArray(r.sizes) || r.sizes.length < 1 || r.sizes.length > 19) return false
    return r.sizes.every(function(v) { return isInt(v, 1, 10) && v * r.n + 1 <= 52 })
}
function okState(st, rules, round) {
    if (!st || st.mode !== rules.mode || st.n !== rules.n || !isInt(st.hs, 1, 13) || !isInt(st.dealer, 0, st.n - 1)) return false
    if (!isInt(st.trump, -1, 3) || !isInt(st.count, 0, st.hs) || !isInt(st.turn, 0, st.n - 1) || !isInt(st.leader, 0, st.n - 1)) return false
    if (!Array.isArray(st.hands) || st.hands.length !== st.n || !Array.isArray(st.trick) || st.trick.length >= st.n + 1 || !Array.isArray(st.hist) || st.hist.length !== st.count) return false
    if (!okInts(st.won, st.n, 0, 13) || !okInts(st.bids, st.n, -1, st.hs) || !okInts(st.honours, 2, 0, 4)) return false
    if (st.hs !== rules.sizes[round] || st.won.reduce(function(a, b) { return a + b }, 0) !== st.count) return false
    if (rules.noTrumpLast && round === rules.sizes.length - 1 ? st.trump !== -1 : (st.trump < 0 || (st.turned && st.turned.s !== st.trump))) return false
    if (st.turned !== null && !okCard(st.turned)) return false
    var seen = {}, total = 0
    function take(c) { if (!okCard(c) || seen[id(c)]) return false; seen[id(c)] = 1; total++; return true }
    for (var p = 0; p < st.n; p++) {
        if (!Array.isArray(st.hands[p])) return false
        for (var i = 0; i < st.hands[p].length; i++) if (!take(st.hands[p][i])) return false
    }
    for (var k = 0; k < st.trick.length; k++) if (!isInt(st.trick[k].p, 0, st.n - 1) || st.trick[k].p !== (st.leader + k) % st.n || !take(st.trick[k].c)) return false
    for (var h = 0; h < st.hist.length; h++) {
        var t = st.hist[h]
        if (!t || !Array.isArray(t.cards) || t.cards.length !== st.n || !isInt(t.winner, 0, st.n - 1)) return false
        for (var q = 0; q < st.n; q++) if (!t.cards[q] || !isInt(t.cards[q].p, 0, st.n - 1) || !take(t.cards[q].c)) return false
        if (trickWinner(t.cards, st.trump) !== t.winner) return false
    }
    if (total !== st.n * st.hs) return false
    if (st.turn !== (st.leader + st.trick.length) % st.n) return false
    return true
}
// A saved game in progress ("whist_game"): { rules, phase, bidSeat, sheet, scores, st }; false for anything that doesn't fit.
function validGame(g) {
    if (!g || typeof g !== "object" || !okRules(g.rules)) return false
    var r = g.rules, n = r.n
    if (["bid", "play", "collect", "roundover"].indexOf(g.phase) < 0 || !isInt(g.bidSeat, 0, n - 1)) return false
    if (!Array.isArray(g.sheet) || g.sheet.length > (r.mode === "whist" ? 60 : r.sizes.length - 1) + (g.phase === "roundover" ? 1 : 0)) return false
    var sums = r.mode === "whist" ? [0, 0] : []
    if (r.mode !== "whist") for (var p = 0; p < n; p++) sums.push(0)
    for (var i = 0; i < g.sheet.length; i++) {
        var e = g.sheet[i]
        if (!e) return false
        if (r.mode === "whist") {
            if (!okInts(e.tricks, 2, 0, 13) || !okInts(e.pts, 2, 0, 7) || !okInts(e.hon, 2, 0, 4) || !isInt(e.trump, 0, 3)) return false
            sums[0] += e.pts[0] + e.hon[0]; sums[1] += e.pts[1] + e.hon[1]
        } else {
            if (!isInt(e.size, 1, 10) || !isInt(e.trump, -1, 3) || !okInts(e.bids, n, 0, 10) || !okInts(e.won, n, 0, 10) || !okInts(e.pts, n, -10, 20)) return false
            for (p = 0; p < n; p++) sums[p] += e.pts[p]
        }
    }
    if (!Array.isArray(g.scores) || g.scores.length !== sums.length || g.scores.some(function(v, k) { return v !== sums[k] })) return false
    if (r.mode === "whist" ? reached(g.scores, r.to) >= 0 : g.sheet.length >= r.sizes.length) return false
    var round = r.mode === "whist" ? 0 : g.phase === "roundover" ? g.sheet.length - 1 : g.sheet.length
    if (g.phase === "roundover" && g.sheet.length < 1) return false
    if (!okState(g.st, r, round)) return false
    if (g.phase === "bid") return r.mode === "ohhell" && g.st.count === 0 && g.st.trick.length === 0
    if (g.phase === "roundover") return g.st.count === g.st.hs
    if (g.phase === "collect") return g.st.trick.length === g.st.n
    return g.st.count < g.st.hs && g.st.trick.length < g.st.n && (r.mode === "whist" || g.st.bids.every(function(b) { return b >= 0 }))
}

if (typeof module !== "undefined") module.exports = { BOOK: BOOK, GAME: GAME, id: id, same: same, rankOf: rankOf, deck: deck, deal: deal, roundSizes: roundSizes,
    legalPlays: legalPlays, beats: beats, trickWinner: trickWinner, newRound: newRound, playCard: playCard, resolveTrick: resolveTrick, hookBid: hookBid,
    ohPoints: ohPoints, whistHand: whistHand, whistApply: whistApply, roundEntry: roundEntry, unseenCards: unseenCards, voidsOf: voidsOf,
    rawStrength: rawStrength, RAW_MEAN: RAW_MEAN, estimateTricks: estimateTricks, nearestBid: nearestBid, botBid: botBid, choosePlay: choosePlay, newSearch: newSearch, stepSearch: stepSearch, bestCard: bestCard, SAMPLES: SAMPLES, validGame: validGame }
