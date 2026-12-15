.pragma library
// Durak logic (36 cards, ranks 6..A = 6..14). Card id = suit * 9 + rank - 6, suit 0-3 = ♠ ♥ ♦ ♣. Player 0 is you.
// A game g is plain JSON (so it can be saved as it is):
//   cfg {opp, variant "throw" | "transfer"}, hands, stock (the last card is the top, stock[0] is the trump card shown
//   under it), trump (suit), out (discarded cards), table [{a: attack card, d: card that beats it or -1}], att (leads
//   the attack), def (defends), turn, phase, passes (players done adding in this round), known (per player: cards everybody
//   has seen go into that hand: taken from the table, or the trump card), last, loser.
//   phase: "lead" (att leads) | "defend" (def answers) | "attack" (all beaten: others may add) |
//          "pickup" (def takes the cards: others may still add) | "over" (loser: the durak, or -1 for a draw).
function rank(id) { return id % 9 + 6 }
function suit(id) { return Math.floor(id / 9) }
function players(g) { return g.cfg.opp + 1 }
var HAND = 6          // hands are refilled to 6
var MAX_ATTACK = 6    // most attack cards in one round

function newGame(cfg, rng) {
    var r = rng || Math.random, n = cfg.opp + 1, d = []
    for (var i = 0; i < 36; i++) d.push(i)
    for (var k = 35; k > 0; k--) { var j = Math.floor(r() * (k + 1)); var t = d[k]; d[k] = d[j]; d[j] = t }
    var g = { cfg: { opp: cfg.opp, variant: cfg.variant }, hands: [], stock: [], trump: 0, out: [], table: [], att: 0, def: 1, turn: 0,
              phase: "lead", passes: [], known: [], last: null, loser: -1 }
    for (var p = 0; p < n; p++) { g.hands.push(d.splice(0, HAND)); g.known.push([]) }
    g.stock = d; g.trump = suit(d[0])
    // the lowest trump in any hand leads; with no trump dealt, anybody
    var low = -1, first = Math.floor(r() * n)
    g.hands.forEach(function(h, q) { h.forEach(function(c) { if (suit(c) === g.trump && (low < 0 || rank(c) < rank(low))) { low = c; first = q } }) })
    g.att = first; g.def = nextActive(g, first); g.turn = first
    return g
}
// A hand for display: by suit and rank, the trump suit last.
function sorted(g, hand) {
    var key = function(c) { return (suit(c) === g.trump ? 4 : suit(c)) * 20 + rank(c) }
    return hand.slice().sort(function(a, b) { return key(a) - key(b) })
}
// the next player after p who still holds cards
function nextActive(g, p) {
    for (var k = 1; k < players(g); k++) { var q = (p + k) % players(g); if (g.hands[q].length) return q }
    return p
}
function beats(g, a, d) { return (suit(d) === suit(a) && rank(d) > rank(a)) || (suit(d) === g.trump && suit(a) !== g.trump) }
function unbeaten(g) { return g.table.filter(function(x) { return x.d < 0 }).length }
function tableRanks(g) {
    var o = {}
    g.table.forEach(function(x) { o[rank(x.a)] = 1; if (x.d >= 0) o[rank(x.d)] = 1 })
    return o
}
// Cards player p may add to the table: any card to lead, later only ranks already on the table, at most 6 attack cards
// and never more unbeaten ones than the defender has cards in hand.
function adds(g, p) {
    if (p === g.def || (g.phase !== "lead" && g.phase !== "attack" && g.phase !== "pickup") || (g.phase === "lead" && p !== g.att)) return []
    if (g.table.length >= MAX_ATTACK || unbeaten(g) >= g.hands[g.def].length) return []
    if (g.phase === "lead") return g.hands[p].slice()
    var rk = tableRanks(g)
    return g.hands[p].filter(function(c) { return rk[rank(c)] })
}
// The defender's cards that beat table card i.
function beaters(g, i) {
    return g.hands[g.def].filter(function(c) { return g.table[i].d < 0 && beats(g, g.table[i].a, c) })
}
// Perevodnoy: before any card is beaten the defender may add a card of the same rank and pass the attack to the next
// player, who needs at least as many cards in hand as there are attack cards then. The cards that may be used.
function transfers(g) {
    if (g.cfg.variant !== "transfer" || g.phase !== "defend" || g.table.length >= MAX_ATTACK || g.table.some(function(x) { return x.d >= 0 })) return []
    var nd = nextActive(g, g.def)
    if (nd === g.def || g.hands[nd].length < g.table.length + 1) return []
    var rk = rank(g.table[0].a)
    return g.hands[g.def].filter(function(c) { return rank(c) === rk })
}

// The player who may add next (in order from the attacker, skipping the defender and those who are done), or -1.
function nextThrower(g) {
    for (var k = 0; k < players(g); k++) {
        var q = (g.att + k) % players(g)
        if (q !== g.def && g.passes.indexOf(q) < 0) return q
    }
    return -1
}
// After a change: players with nothing to add are skipped (you too when autoEnd), and the round ends when everyone is done.
function settle(g, autoEnd) {
    while (g.phase === "attack" || g.phase === "pickup") {
        var t = nextThrower(g)
        if (t < 0) { endRound(g, g.phase === "pickup"); return }
        if (!g.hands[t].length || (!adds(g, t).length && (t !== 0 || autoEnd))) { g.passes.push(t); continue }
        g.turn = t
        return
    }
}
// Cards go to the discard pile (or the defender's hand), everybody refills from the stock (attackers first, the defender last)
// and the next round starts, or the game is over.
function endRound(g, took) {
    var cards = []
    g.table.forEach(function(x) { cards.push(x.a); if (x.d >= 0) cards.push(x.d) })
    if (took) { g.hands[g.def] = g.hands[g.def].concat(cards); g.known[g.def] = g.known[g.def].concat(cards) }
    else g.out = g.out.concat(cards)
    g.table = []; g.passes = []
    var order = []
    for (var k = 0; k < players(g); k++) { var q = (g.att + k) % players(g); if (q !== g.def) order.push(q) }
    order.push(g.def)
    order.forEach(function(q) {
        while (g.hands[q].length < HAND && g.stock.length) {
            var c = g.stock.pop()
            g.hands[q].push(c)
            if (!g.stock.length) g.known[q].push(c)               // the trump card was face up
        }
    })
    var alive = g.hands.map(function(h, q) { return h.length ? q : -1 }).filter(function(q) { return q >= 0 })
    g.last = { t: "end", took: took, p: g.def }
    if (alive.length < 2) { g.phase = "over"; g.loser = alive.length ? alive[0] : -1; return }
    var d = g.def
    g.att = !took && g.hands[d].length ? d : nextActive(g, d)
    g.def = nextActive(g, g.att); g.turn = g.att; g.phase = "lead"
}

// Plays one action: {t: "add", p, id} | {t: "beat", id, i} | {t: "transfer", id} | {t: "take"} | {t: "pass", p}.
// autoEnd: player 0 is skipped when there is nothing to add.
function apply(g, a, autoEnd) {
    var ph = g.phase
    var played = function(q, id) { g.hands[q].splice(g.hands[q].indexOf(id), 1); var k = g.known[q].indexOf(id); if (k >= 0) g.known[q].splice(k, 1) }
    if (ph === "over") throw new Error("game over")
    if (a.t === "add") {
        if (a.p !== g.turn || adds(g, a.p).indexOf(a.id) < 0) throw new Error("illegal add")
        played(a.p, a.id)
        g.table.push({ a: a.id, d: -1 })
        if (ph !== "pickup") { g.phase = "defend"; g.turn = g.def; g.passes = [] }
    } else if (a.t === "beat") {
        if (ph !== "defend" || g.turn !== g.def || !g.table[a.i] || beaters(g, a.i).indexOf(a.id) < 0) throw new Error("illegal beat")
        played(g.def, a.id)
        g.table[a.i].d = a.id
        if (!unbeaten(g)) { g.phase = "attack"; g.passes = [] }
    } else if (a.t === "transfer") {
        if (transfers(g).indexOf(a.id) < 0) throw new Error("illegal transfer")
        played(g.def, a.id)
        g.table.push({ a: a.id, d: -1 })
        g.att = g.def; g.def = nextActive(g, g.def); g.turn = g.def; g.passes = []
    } else if (a.t === "take") {
        if (ph !== "defend" || g.turn !== g.def) throw new Error("illegal take")
        g.phase = "pickup"; g.passes = []
    } else if (a.t === "pass") {
        if ((ph !== "attack" && ph !== "pickup") || a.p !== g.turn) throw new Error("illegal pass")
        g.passes.push(a.p)
    } else throw new Error("unknown action")
    g.last = a.t === "take" ? { t: "take", p: g.def } : a.t === "pass" ? { t: "pass", p: a.p } : a.t === "add" ? { t: "add", p: a.p, id: a.id }
           : a.t === "beat" ? { t: "beat", p: g.def, id: a.id, i: a.i } : { t: "transfer", p: g.att, id: a.id }
    settle(g, autoEnd)
}

// ── the computer ─────────────────────────────────────────────────────────
// cost of spending a card: trumps are worth far more than other cards
function cost(g, c) { return rank(c) + (suit(c) === g.trump ? 20 : 0) }
function byCost(g) { return function(a, b) { return cost(g, a) - cost(g, b) } }
function pick(arr, rng) { return arr[Math.floor(rng() * arr.length)] }
// cards that are not in my hand, not played and not on the table: where the other hands (and the stock) come from
function unknownCards(g, p) {
    var seen = {}
    g.hands[p].concat(g.out).forEach(function(c) { seen[c] = 1 })
    g.table.forEach(function(x) { seen[x.a] = 1; if (x.d >= 0) seen[x.d] = 1 })
    var u = []
    for (var c = 0; c < 36; c++) if (!seen[c]) u.push(c)
    return u
}
// Can the defender beat every unbeaten table card with different cards? (greedy: the hardest cards first, cheapest answer)
function canBeatAll(g) {
    var free = g.hands[g.def].slice().sort(byCost(g)), need = []
    g.table.forEach(function(x) { if (x.d < 0) need.push(x.a) })
    need.sort(function(a, b) { return cost(g, b) - cost(g, a) })
    for (var k = 0; k < need.length; k++) {
        var i = free.findIndex(function(c) { return beats(g, need[k], c) })
        if (i < 0) return false
        free.splice(i, 1)
    }
    return true
}
// The action of the computer player whose turn it is (level 0 easy, 1 normal, 2 hard). Hard searches (see search);
// opts {rounds, ms} limit how long: that many random deals, or that many milliseconds, whichever comes first.
function aiAction(g, level, rng, opts) {
    if (level > 1) return search(g, rng || Math.random, opts || {})
    var r = rng || Math.random, p = g.turn, h = g.hands[p]
    var sort = byCost(g)
    if (g.phase === "lead") {
        if (level < 1) return { t: "add", p: p, id: pick(h, r) }
        return { t: "add", p: p, id: h.slice().sort(sort)[0] }
    }
    if (g.phase === "attack" || g.phase === "pickup") {
        var A = adds(g, p).sort(sort)
        if (!A.length) return { t: "pass", p: p }
        if (level < 1) return r() < 0.5 ? { t: "add", p: p, id: pick(A, r) } : { t: "pass", p: p }
        // keep trumps (they would only make the defender's hand stronger) unless the stock is gone
        var ok = A.filter(function(c) { return suit(c) !== g.trump || !g.stock.length })
        return ok.length ? { t: "add", p: p, id: ok[0] } : { t: "pass", p: p }
    }
    // defend
    var T = transfers(g).sort(sort)
    if (T.length && (level < 1 ? r() < 0.3 : suit(T[0]) !== g.trump)) return { t: "transfer", id: T[0] }
    var open = []
    g.table.forEach(function(x, i) { if (x.d < 0) open.push(i) })
    var i0 = open[0], B = beaters(g, i0).sort(sort)
    if (!B.length) return { t: "take" }
    if (level < 1) return r() < 0.15 ? { t: "take" } : { t: "beat", id: pick(B, r), i: i0 }
    if (!canBeatAll(g)) return { t: "take" }
    var c = B[0]
    // a trump is not worth spending on a low card early in the game
    if (suit(c) === g.trump && suit(g.table[i0].a) !== g.trump && g.stock.length > 3 && rank(c) > 10) return { t: "take" }
    return { t: "beat", id: c, i: i0 }
}


// Every action the player to move may choose, the normal computer's choice first.
function candidates(g) {
    var p = g.turn, first = aiAction(g, 1, function() { return 0 }), all = [first], key = JSON.stringify
    var add = function(a) { if (all.every(function(x) { return key(x) !== key(a) })) all.push(a) }
    if (g.phase === "lead") g.hands[p].forEach(function(c) { add({ t: "add", p: p, id: c }) })
    else if (g.phase === "defend") {
        transfers(g).forEach(function(c) { add({ t: "transfer", id: c }) })
        var i = g.table.findIndex(function(x) { return x.d < 0 })
        beaters(g, i).forEach(function(c) { add({ t: "beat", id: c, i: i }) })
        add({ t: "take" })
    } else { adds(g, p).forEach(function(c) { add({ t: "add", p: p, id: c }) }); add({ t: "pass", p: p }) }
    return all
}
// A possible state of the hidden cards (the other hands and the stock) that fits what player p has seen.
function deal(g, p, rng) {
    var w = clone(g), knownAll = {}
    g.known.forEach(function(k, q) { if (q !== p) k.forEach(function(c) { knownAll[c] = 1 }) })
    var trumpCard = g.stock.length ? g.stock[0] : -1
    var pool = unknownCards(g, p).filter(function(c) { return !knownAll[c] && c !== trumpCard })
    for (var k = pool.length - 1; k > 0; k--) { var j = Math.floor(rng() * (k + 1)); var t = pool[k]; pool[k] = pool[j]; pool[j] = t }
    for (var q = 0; q < players(g); q++) {
        if (q === p) continue
        w.hands[q] = g.known[q].concat(pool.splice(0, g.hands[q].length - g.known[q].length))
    }
    w.stock = trumpCard >= 0 ? [trumpCard].concat(pool) : []
    return w
}
// Hard: plays the options out on random deals of the hidden cards with the normal player at every seat and takes the one
// that keeps this player from being the durak most often.
function search(g, rng, opts) {
    var C = candidates(g), p = g.turn
    if (C.length === 1) return C[0]
    var score = C.map(function() { return 0 }), rounds = opts.rounds || 12, until = Date.now() + (opts.ms || 700)
    for (var n = 0; n < rounds && (n < 1 || Date.now() < until); n++) {
        var w = deal(g, p, rng)
        C.forEach(function(a, i) {
            var x = clone(w), steps = 0
            apply(x, a, true)
            while (x.phase !== "over" && steps++ < 600) apply(x, aiAction(x, 1, rng), true)
            score[i] += x.phase !== "over" ? 0.5 : x.loser === p ? 0 : x.loser < 0 ? 0.5 : 1
        })
    }
    var best = 0
    score.forEach(function(v, i) { if (v > score[best]) best = i })
    return C[best]
}

// A hint for you: an action and why ("lead", "add", "pass", "beat", "trump", "take", "transfer").
function hint(g) {
    var a = aiAction(g, 1, function() { return 0 })
    var why = a.t === "add" ? (g.phase === "lead" ? "lead" : "add") : a.t === "beat" ? (suit(a.id) === g.trump && suit(g.table[a.i].a) !== g.trump ? "trump" : "beat") : a.t
    return { act: a, why: why }
}

// A saved game is only used when it is consistent: every card exactly once, and a state that can be played on.
function valid(g) {
    var isInt = function(v, lo, hi) { return typeof v === "number" && Math.floor(v) === v && v >= lo && v <= hi }
    if (!g || typeof g !== "object" || !g.cfg || !isInt(g.cfg.opp, 1, 3) || (g.cfg.variant !== "throw" && g.cfg.variant !== "transfer")) return false
    var n = g.cfg.opp + 1
    if (!Array.isArray(g.hands) || g.hands.length !== n || !Array.isArray(g.stock) || !Array.isArray(g.out) || !Array.isArray(g.table) || !Array.isArray(g.passes)) return false
    if (!isInt(g.trump, 0, 3) || !isInt(g.att, 0, n - 1) || !isInt(g.def, 0, n - 1) || !isInt(g.turn, 0, n - 1) || g.att === g.def) return false
    if (["lead", "defend", "attack", "pickup"].indexOf(g.phase) < 0) return false
    if (!Array.isArray(g.known) || g.known.length !== n) return false
    for (var kp = 0; kp < n; kp++) {
        var kn = g.known[kp]
        if (!Array.isArray(kn) || kn.some(function(c, i) { return g.hands[kp].indexOf(c) < 0 || kn.indexOf(c) !== i })) return false
    }
    var seen = {}, count = 0
    var take = function(c) { if (!isInt(c, 0, 35) || seen[c]) return false; seen[c] = 1; count++; return true }
    for (var p = 0; p < n; p++) { if (!Array.isArray(g.hands[p]) || !g.hands[p].every(take)) return false }
    if (!g.stock.every(take) || !g.out.every(take)) return false
    if (g.table.length > MAX_ATTACK) return false
    for (var i = 0; i < g.table.length; i++) {
        var x = g.table[i]
        if (!x || !take(x.a) || (x.d !== -1 && !take(x.d))) return false
    }
    if (count !== 36 || !g.passes.every(function(q) { return isInt(q, 0, n - 1) })) return false
    if (g.stock.length && suit(g.stock[0]) !== g.trump) return false
    if (g.phase === "lead") return g.table.length === 0 && g.turn === g.att && g.hands[g.att].length > 0 && g.hands[g.def].length > 0
    if (g.table.length === 0 || g.hands[g.def].length === 0 && g.phase === "defend") return false
    var open = g.table.filter(function(x) { return x.d < 0 }).length
    if (g.phase === "defend") return g.turn === g.def && open > 0 && open <= g.hands[g.def].length
    if (g.phase === "attack") return open === 0 && g.turn !== g.def
    return g.turn !== g.def
}
function clone(g) { return JSON.parse(JSON.stringify(g)) }
if (typeof module !== "undefined") module.exports = { rank: rank, suit: suit, newGame: newGame, beats: beats, sorted: sorted, adds: adds, beaters: beaters, transfers: transfers,
    apply: apply, canBeatAll: canBeatAll, aiAction: aiAction, hint: hint, valid: valid, clone: clone }
