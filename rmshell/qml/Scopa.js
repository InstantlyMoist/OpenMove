.pragma library
// Scopa (Italian) and Escoba (Spanish): the rules, scoring and the computer players. Pure logic, no Qt.
// A card is {r, s}: r = 1..7, 8 (Fante / Sota), 9 (Cavallo / Caballo), 10 (Re / Rey); the value of a card is its r.
// s = 0..3: cups, coins, clubs, swords (Coppe, Denari, Bastoni, Spade / Copas, Oros, Bastos, Espadas).
// Seats go round the table. Two players play for themselves; with four, seats 0 and 2 are one team and 1 and 3 the other.
var COINS = 1
var MODES = ["scopa", "escoba"]
var PRIM = { 7: 21, 6: 18, 1: 16, 5: 15, 4: 14, 3: 13, 2: 12, 8: 10, 9: 10, 10: 10 }   // the standard primiera values
var ESCOBA_SUM = 15
var SEARCH = 200                     // the computer's search budget per card (steps), so a big table stays quick
var REPLY = 60                      // ... and per rank when it looks at the replies
var MAXCAP = 14                      // the captures of one card it weighs
var SCOPA_VAL = 4                    // how much the computer likes a sweep, in the units of cardVal()

function id(c) { return c.s * 16 + c.r }
function same(a, b) { return a.r === b.r && a.s === b.s }
function team(st, seat) { return st.n === 2 ? seat : seat % 2 }

function shuffle(a, rng) {
    var f = rng || Math.random
    for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(f() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t }
    return a
}
function deck(rng) {
    var d = []
    for (var s = 0; s < 4; s++) for (var r = 1; r <= 10; r++) d.push({ r: r, s: s })
    return shuffle(d, rng)
}

// ---- a deal ---------------------------------------------------------------------------------------------------------
// Three cards each, four face up on the table. The stock is dealt three at a time when every hand is empty.
// Scopa: three or four kings among the four table cards are dealt again. Escoba: four table cards that add up to 15 (or 30) are
// an escoba (or two) for the dealer; the dealer captures the four cards. st.init says how many the dealer was given.
function newDeal(mode, n, dealer, rng) {
    for (;;) {
        var st = { mode: mode, n: n, dealer: dealer, turn: (dealer + 1) % n, stock: deck(rng), hands: [], table: [], cap: [], scopas: [], last: -1, over: false, init: 0 }
        for (var p = 0; p < n; p++) { st.hands.push([]); st.cap.push([]); st.scopas.push(0) }
        dealHands(st)
        st.table = st.stock.splice(0, 4)
        var sum = st.table.reduce(function(a, c) { return a + c.r }, 0)
        if (mode === "scopa" && st.table.filter(function(c) { return c.r === 10 }).length >= 3) continue
        if (mode === "escoba" && (sum === ESCOBA_SUM || sum === 2 * ESCOBA_SUM)) { st.init = sum / ESCOBA_SUM; st.scopas[dealer] = st.init; st.cap[dealer] = st.table; st.table = []; st.last = dealer }
        return st
    }
}
function dealHands(st) { for (var p = 0; p < st.n; p++) st.hands[p] = st.stock.splice(0, 3) }

// The ways a card may take cards from the table, each a list of table indexes.
// Scopa: a single card of the same rank when there is one (you must), else any set that adds up to the rank.
// Escoba: any set that adds up to 15 together with the card; laying the card down is always allowed there (see canLay).
// budget (optional) stops the search after that many steps, for the computer's lookahead on a big table.
function canLay(table, card, mode) { return mode === "escoba" || !options(table, card, mode).length }
function options(table, card, mode, budget) {
    var out = [], need = card.r, i
    if (mode === "scopa") {
        for (i = 0; i < table.length; i++) if (table[i].r === card.r) out.push([i])
        if (out.length) return out
    } else need = ESCOBA_SUM - card.r
    var cur = [], steps = budget || 1e9
    function dfs(from, left) {
        if (left === 0) { out.push(cur.slice()); return }
        for (var k = from; k < table.length && steps > 0; k++) if (table[k].r <= left) { steps--; cur.push(k); dfs(k + 1, left - table[k].r); cur.pop() }
    }
    dfs(0, need)
    return out
}
function without(table, idxs) { return table.filter(function(c, i) { return idxs.indexOf(i) < 0 }) }
function sameSet(a, b) {
    if (a.length !== b.length) return false
    var x = a.slice().sort(function(p, q) { return p - q }), y = b.slice().sort(function(p, q) { return p - q })
    return x.every(function(v, i) { return v === y[i] })
}
function cardsLeftToPlay(st) { return st.stock.length + st.hands.reduce(function(a, h) { return a + h.length }, 0) }

// Plays hand card number i for seat, taking the table cards idxs ([] puts it on the table). Returns what happened, or null
// when the move isn't legal. ev: {seat, card, taken, scopa, dealt, over, swept}. A sweep on the very last play is not scored.
function play(st, seat, i, idxs) {
    if (st.over || seat !== st.turn || i < 0 || i >= st.hands[seat].length) return null
    var card = st.hands[seat][i], opts = options(st.table, card, st.mode)
    if (idxs.length ? !opts.some(function(o) { return sameSet(o, idxs) }) : !canLay(st.table, card, st.mode)) return null
    var ev = { seat: seat, card: card, taken: [], scopa: false, dealt: false, over: false, swept: [] }
    var lastPlay = cardsLeftToPlay(st) === 1
    st.hands[seat].splice(i, 1)
    if (idxs.length) {
        ev.taken = idxs.map(function(k) { return st.table[k] })
        st.table = without(st.table, idxs)
        st.cap[seat] = st.cap[seat].concat([card], ev.taken)
        st.last = seat
        if (!st.table.length && !lastPlay) { st.scopas[seat]++; ev.scopa = true }
    } else st.table = st.table.concat([card])
    st.turn = (seat + 1) % st.n
    if (st.hands.every(function(h) { return !h.length })) {
        if (st.stock.length) { dealHands(st); ev.dealt = true }
        else {
            ev.swept = st.table
            st.cap[st.last >= 0 ? st.last : seat] = st.cap[st.last >= 0 ? st.last : seat].concat(st.table)
            st.table = []; st.over = true; ev.over = true
        }
    }
    return ev
}

// ---- scoring --------------------------------------------------------------------------------------------------------
function tallyCards(cards, scopas) {
    var t = { cards: cards.length, coins: 0, sevens: 0, sixes: 0, sevenCoins: 0, prim: 0, suits: 0, scopas: scopas }
    var best = [0, 0, 0, 0]
    cards.forEach(function(c) {
        if (c.s === COINS) t.coins++
        if (c.r === 7) t.sevens++
        if (c.r === 6) t.sixes++
        if (c.s === COINS && c.r === 7) t.sevenCoins = 1
        if (PRIM[c.r] > best[c.s]) best[c.s] = PRIM[c.r]
    })
    t.prim = best[0] + best[1] + best[2] + best[3]
    t.suits = best.filter(function(v) { return v > 0 }).length      // a primiera needs a card of every suit
    return t
}
// What each team holds so far: [{cards, coins, sevens, sixes, sevenCoins, prim, scopas}, ...]
function tally(st) {
    var out = []
    for (var t = 0; t < 2; t++) {
        var cards = [], sc = 0
        for (var p = 0; p < st.n; p++) if (team(st, p) === t) { cards = cards.concat(st.cap[p]); sc += st.scopas[p] }
        out.push(tallyCards(cards, sc))
    }
    return out
}
// A side missing a suit cannot win the primiera; if neither side has all four suits nobody does.
function primWin(x, y) {
    var okx = x.suits === 4, oky = y.suits === 4
    if (okx && oky) return lead(x.prim, y.prim)
    return okx ? 0 : oky ? 1 : -1
}
function lead(a, b) { return a > b ? 0 : a < b ? 1 : -1 }
// The points of a finished deal. lines: [{key, a, b, win}] where win is the team that scores the point (-1 nobody, 2 for scopas, both count).
// keys: cards, coins, seven (settebello / the 7 of oros), prim (primiera / most 7s, ties broken by the 6s in escoba), scopas.
function scoreDeal(st) {
    var t = tally(st), escoba = st.mode === "escoba"
    var lines = [
        { key: "cards", a: t[0].cards, b: t[1].cards, win: lead(t[0].cards, t[1].cards) },
        { key: "coins", a: t[0].coins, b: t[1].coins, win: lead(t[0].coins, t[1].coins) },
        { key: "seven", a: t[0].sevenCoins, b: t[1].sevenCoins, win: lead(t[0].sevenCoins, t[1].sevenCoins) },
        escoba ? { key: "prim", a: t[0].sevens, b: t[1].sevens, win: t[0].sevens !== t[1].sevens ? lead(t[0].sevens, t[1].sevens) : lead(t[0].sixes, t[1].sixes) }
               : { key: "prim", a: t[0].prim, b: t[1].prim, win: primWin(t[0], t[1]) },
        { key: "scopas", a: t[0].scopas, b: t[1].scopas, win: 2 }
    ]
    var pts = [t[0].scopas, t[1].scopas]
    lines.slice(0, 4).forEach(function(l) { if (l.win >= 0) pts[l.win]++ })
    return { lines: lines, pts: pts, tally: t }
}
// The winning team once the totals reach the target (the higher total wins; level totals play another deal), else -1.
function gameWinner(totals, target) {
    if (Math.max(totals[0], totals[1]) < target || totals[0] === totals[1]) return -1
    return totals[0] > totals[1] ? 0 : 1
}

// ---- the computer players --------------------------------------------------------------------------------------------
// Cards nobody has shown: not in my hand, on the table, or in anybody's captured pile.
function unseen(st, seat) {
    var known = {}
    st.hands[seat].forEach(function(c) { known[id(c)] = 1 })
    st.table.forEach(function(c) { known[id(c)] = 1 })
    st.cap.forEach(function(p) { p.forEach(function(c) { known[id(c)] = 1 }) })
    var out = []
    for (var s = 0; s < 4; s++) for (var r = 1; r <= 10; r++) if (!known[s * 16 + r]) out.push({ r: r, s: s })
    return out
}
// How much a card is worth to the side that takes it (about a quarter of a point per unit).
function cardVal(c, mode) {
    var v = 0.4
    if (c.s === COINS) v += 0.6
    if (mode === "scopa") v += (PRIM[c.r] - 10) / 20
    else if (c.r === 7) v += 1.2
    if (c.s === COINS && c.r === 7) v += mode === "scopa" ? 4 : 3
    return v
}
function takeGain(mode, card, taken, scopa) {
    var g = cardVal(card, mode)
    taken.forEach(function(t) { g += cardVal(t, mode) })
    return scopa ? g + SCOPA_VAL : g
}
function canClear(table, mode) {                               // can one card (of some rank) take the whole table?
    if (!table.length) return false
    var sum = table.reduce(function(a, c) { return a + c.r }, 0)
    if (mode === "escoba") return sum >= ESCOBA_SUM - 10 && sum <= ESCOBA_SUM - 1
    return table.length === 1 || sum <= 10
}
// Every move of a seat: {i, card, idxs, taken, table (after), scopa}
function moves(st, seat) {
    var out = [], last = cardsLeftToPlay(st) === 1
    st.hands[seat].forEach(function(card, i) {
        var o = options(st.table, card, st.mode, SEARCH).slice(0, MAXCAP)
        if (canLay(st.table, card, st.mode)) out.push({ i: i, card: card, idxs: [], taken: [], table: st.table.concat([card]), scopa: false })
        o.forEach(function(idxs) {
            var rest = without(st.table, idxs)
            out.push({ i: i, card: card, idxs: idxs, taken: idxs.map(function(k) { return st.table[k] }), table: rest, scopa: !rest.length && !last })
        })
    })
    return out
}
// What the opponents can expect to take from this table, given the cards nobody has shown and how many they hold.
function replyValue(st, seat, table, pool) {
    var held = 0
    for (var p = 0; p < st.n; p++) if (team(st, p) !== team(st, seat)) held += st.hands[p].length
    if (held === 0) held = 3
    var chance = Math.min(1, held / Math.max(1, pool.length))
    var byRank = {}
    var gains = pool.map(function(u) {
        if (!byRank[u.r]) byRank[u.r] = options(table, u, st.mode, REPLY).slice(0, MAXCAP)
        var best = 0
        byRank[u.r].forEach(function(idxs) {
            var rest = without(table, idxs), taken = idxs.map(function(k) { return table[k] })
            best = Math.max(best, takeGain(st.mode, u, taken, !rest.length))
        })
        return best
    }).sort(function(a, b) { return b - a })
    var e = 0, left = 1
    gains.forEach(function(g) { e += g * chance * left; left *= 1 - chance })
    return e
}
function score(st, seat, mv, level, pool) {
    var mine = mv.idxs.length ? takeGain(st.mode, mv.card, mv.taken, mv.scopa) : -0.5 * cardVal(mv.card, st.mode)
    if (level === "hard") return mine - 0.9 * replyValue(st, seat, mv.table, pool)
    return canClear(mv.table, st.mode) ? mine - 2.5 : mine
}
function why(st, mv) {
    if (mv.scopa) return "scopa"
    if (mv.idxs.length) {
        var all = mv.taken.concat([mv.card])
        if (all.some(function(c) { return c.s === COINS && c.r === 7 })) return "seven_coins"
        if (all.filter(function(c) { return c.r === 7 }).length) return "sevens"
        if (all.filter(function(c) { return c.s === COINS }).length >= 2) return "coins"
        return all.length >= 4 ? "many" : "take"
    }
    return canClear(mv.table, st.mode) ? "place" : "safe"
}
// The computer's move: {i, idxs, why}. Easy plays at random a third of the time and otherwise takes the most cards; Normal values
// the cards it takes and avoids leaving a table that one card can sweep; Hard also knows the cards nobody has shown and weighs
// what the opponents could take in reply.
function choose(st, seat, level, rng) {
    var f = rng || Math.random, ms = moves(st, seat)
    if (ms.length === 1) return { i: ms[0].i, idxs: ms[0].idxs, why: why(st, ms[0]) }
    var best = null, bestV = -1e9, pool = level === "hard" ? unseen(st, seat) : null
    ms.forEach(function(mv) {
        var v
        if (level === "easy") v = (f() < 0.33 ? 0 : mv.taken.length * (mv.idxs.length ? 1 : 0)) + f()
        else v = score(st, seat, mv, level, pool) + f() * 0.01
        if (v > bestV) { bestV = v; best = mv }
    })
    return { i: best.i, idxs: best.idxs, why: why(st, best) }
}
// The best move for the player, with a reason code for the hint.
function hint(st, seat) { return choose(st, seat, "hard", function() { return 0 }) }

// ---- checking saved data ------------------------------------------------------------------------------------------
function isInt(v, lo, hi) { return typeof v === "number" && Math.floor(v) === v && v >= lo && v <= hi }
function okCards(a, maxLen) {
    return Array.isArray(a) && a.length <= maxLen && a.every(function(c) { return !!c && isInt(c.s, 0, 3) && isInt(c.r, 1, 10) })
}
// A deal in progress: every one of the 40 cards is in exactly one place and the turn belongs to a seat that holds a card.
function okDeal(st) {
    if (!st || typeof st !== "object" || MODES.indexOf(st.mode) < 0 || (st.n !== 2 && st.n !== 4)) return false
    if (!isInt(st.dealer, 0, st.n - 1) || !isInt(st.turn, 0, st.n - 1) || !isInt(st.last, -1, st.n - 1) || typeof st.over !== "boolean") return false
    if (!okCards(st.stock, 40) || !okCards(st.table, 40)) return false
    if (!Array.isArray(st.hands) || st.hands.length !== st.n || !Array.isArray(st.cap) || st.cap.length !== st.n) return false
    if (!Array.isArray(st.scopas) || st.scopas.length !== st.n || !st.scopas.every(function(v) { return isInt(v, 0, 40) })) return false
    var all = st.stock.concat(st.table)
    for (var p = 0; p < st.n; p++) {
        if (!okCards(st.hands[p], 3) || !okCards(st.cap[p], 40)) return false
        all = all.concat(st.hands[p], st.cap[p])
    }
    if (all.length !== 40 || new Set(all.map(id)).size !== 40) return false
    return st.over || st.hands[st.turn].length > 0
}
function okPair(a, hi) { return Array.isArray(a) && a.length === 2 && isInt(a[0], 0, hi) && isInt(a[1], 0, hi) }
// phase: "play" (a deal is on), "dealover" (waiting for Next deal, st is finished), "gameover"
function validGame(g) {
    if (!g || typeof g !== "object" || MODES.indexOf(g.mode) < 0 || (g.n !== 2 && g.n !== 4) || [11, 15, 16, 21].indexOf(g.target) < 0) return false
    if (["play", "dealover", "gameover"].indexOf(g.phase) < 0 || !okPair(g.totals, 1000) || !isInt(g.deals, 0, 1000)) return false
    if (!okDeal(g.st) || g.st.mode !== g.mode || g.st.n !== g.n) return false
    return (g.phase === "play") === !g.st.over
}

if (typeof module !== "undefined") module.exports = { COINS: COINS, PRIM: PRIM, id: id, same: same, team: team, deck: deck, newDeal: newDeal, options: options, play: play, tally: tally,
    scoreDeal: scoreDeal, gameWinner: gameWinner, unseen: unseen, cardVal: cardVal, canLay: canLay, sameSet: sameSet, moves: moves, choose: choose, hint: hint, canClear: canClear, validGame: validGame, okDeal: okDeal,
    cardsLeftToPlay: cardsLeftToPlay }
