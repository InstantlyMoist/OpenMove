.pragma library
// Sevens (Fan Tan): logic. Card id = suit * 13 + rank - 1 (suit 0-3 = ♠ ♥ ♦ ♣, rank 1-13 = A..K).
// Player 0 is you, the others are computer players. A game g is plain JSON so it can be saved as it is:
//   cfg {opp, rounds, start "d"|"h", penalty (chips per pass), scoring "cards"|"chips"}, round, hands, rows (per suit
//   null or [lowest, highest] rank on the table), turn, first (the opening seven is still to be played),
//   phase "play" | "round" (a round is over) | "over" (the match is over), pts, chips, pot, last, res.
function rank(id) { return id % 13 + 1 }
function suit(id) { return Math.floor(id / 13) }
function cardId(r, s) { return s * 13 + r - 1 }
function startId(cfg) { return cardId(7, cfg.start === "h" ? 1 : 2) }
function players(g) { return g.cfg.opp + 1 }
function next(g, p) { return (p + 1) % players(g) }

function shuffled(rng) {
    var d = []
    for (var i = 0; i < 52; i++) d.push(i)
    for (var k = 51; k > 0; k--) { var j = Math.floor(rng() * (k + 1)); var t = d[k]; d[k] = d[j]; d[j] = t }
    return d
}
function numeric(a, b) { return a - b }

// A new match; the first round is dealt.
function newMatch(cfg, rng) {
    var n = cfg.opp + 1
    var g = { cfg: { opp: cfg.opp, rounds: cfg.rounds, start: cfg.start, penalty: cfg.penalty, scoring: cfg.scoring }, round: 0,
              pts: [], chips: [], pot: 0, hands: [], rows: [], turn: 0, first: true, phase: "play", last: null, res: null }
    for (var p = 0; p < n; p++) { g.pts.push(0); g.chips.push(0) }
    deal(g, rng || Math.random)
    return g
}
// Deals the next round: every card goes round the table, the holder of the starting seven opens.
function deal(g, rng) {
    var n = players(g), d = shuffled(rng)
    g.round++; g.phase = "play"; g.first = true; g.res = null; g.last = null; g.pot = 0
    g.hands = []
    for (var p = 0; p < n; p++) { g.hands.push([]) }
    for (var i = 0; i < 52; i++) g.hands[i % n].push(d[i])
    g.hands.forEach(function(h) { h.sort(numeric) })
    g.rows = [null, null, null, null]
    g.turn = g.hands.findIndex(function(h) { return h.indexOf(startId(g.cfg)) >= 0 })
}
function nextRound(g, rng) { if (g.phase === "round") deal(g, rng || Math.random) }

// Cards anybody could play right now (not counting the opening move).
function openIds(rows) {
    var o = []
    for (var s = 0; s < 4; s++) {
        var r = rows[s]
        if (!r) o.push(cardId(7, s))
        else { if (r[0] > 1) o.push(cardId(r[0] - 1, s)); if (r[1] < 13) o.push(cardId(r[1] + 1, s)) }
    }
    return o
}
// The cards player p may play.
function legal(g, p) {
    if (g.phase !== "play") return []
    var h = g.hands[p]
    if (g.first) return h.indexOf(startId(g.cfg)) >= 0 ? [startId(g.cfg)] : []
    var o = openIds(g.rows)
    return h.filter(function(c) { return o.indexOf(c) >= 0 })
}
function play(g, p, id) {
    if (p !== g.turn || legal(g, p).indexOf(id) < 0) throw new Error("illegal play")
    var r = rank(id), s = suit(id), row = g.rows[s]
    if (!row) g.rows[s] = [7, 7]
    else if (r < row[0]) row[0] = r
    else row[1] = r
    g.hands[p].splice(g.hands[p].indexOf(id), 1)
    g.first = false; g.last = { p: p, id: id }
    if (!g.hands[p].length) endRound(g, p)
    else g.turn = next(g, p)
}
// Passing is only allowed with no playable card; with a penalty the chip goes to the pot.
function pass(g, p) {
    if (p !== g.turn || g.phase !== "play" || legal(g, p).length) throw new Error("illegal pass")
    g.chips[p] -= g.cfg.penalty; g.pot += g.cfg.penalty
    g.last = { p: p, id: -1 }
    g.turn = next(g, p)
}
// The round ends when someone is out of cards: the others score their cards left (as chips paid to the winner in chips scoring).
function endRound(g, w) {
    var left = g.hands.map(function(h) { return h.length }), paid = 0
    for (var p = 0; p < left.length; p++) {
        if (p === w) continue
        g.pts[p] += left[p]
        if (g.cfg.scoring === "chips") { g.chips[p] -= left[p]; paid += left[p] }
    }
    g.chips[w] += paid + g.pot
    g.res = { winner: w, left: left, pot: g.pot }
    g.pot = 0
    g.phase = g.round >= g.cfg.rounds ? "over" : "round"
}
// Winners of a finished match: the fewest cards left in total, or the most chips in chips scoring (a tie shares the win).
function matchWinners(g) {
    var v = g.cfg.scoring === "chips" ? g.chips.map(function(c) { return -c }) : g.pts
    var best = Math.min.apply(null, v)
    return v.map(function(x, p) { return x === best ? p : -1 }).filter(function(p) { return p >= 0 })
}

// How well a card suits player p, higher is better. Playing a card frees the cards behind it (towards the A or the K):
// that is good for the ones in my own hand and bad for the ones the others hold. Normal only counts its own, hard
// also weighs the others' (a little, since they are many).
var OTHERS_WEIGHT = 0.15
function value(g, p, id, level) {
    var r = rank(id), s = suit(id), mine = 0, others = 0
    var dirs = r === 7 ? [-1, 1] : r < 7 ? [-1] : [1]
    dirs.forEach(function(d) {
        for (var k = r + d; k >= 1 && k <= 13; k += d) { if (g.hands[p].indexOf(cardId(k, s)) >= 0) mine++; else others++ }
    })
    return mine - (level > 1 ? OTHERS_WEIGHT * others : 0)
}
// The card the computer plays (level 0 easy, 1 normal, 2 hard); at least one card must be legal.
function choose(g, p, level, rng) {
    var L = legal(g, p), r = rng || Math.random
    if (L.length === 1 || level < 1) return L[Math.floor(r() * L.length)]
    var best = -1, bv = -1e9
    L.forEach(function(c) { var v = value(g, p, c, level) + r() * 0.2; if (v > bv) { bv = v; best = c } })
    return best
}
// A hint for you: the card to play and why ("start", "only", "chain", "open"), or why = "pass".
function hint(g, p) {
    var L = legal(g, p)
    if (!L.length) return { id: -1, why: "pass" }
    var id = choose(g, p, 2, function() { return 0 })
    var why = g.first ? "start" : L.length === 1 ? "only" : "open"
    if (why === "open") {
        var r = rank(id), nx = r < 7 ? id - 1 : r > 7 ? id + 1 : -1
        if (nx >= 0 && g.hands[p].indexOf(nx) >= 0) why = "chain"
    }
    return { id: id, why: why }
}

// A saved game is only used when it is consistent: every card is in a hand or on the table, exactly once.
function valid(g) {
    var isInt = function(v, lo, hi) { return typeof v === "number" && Math.floor(v) === v && v >= lo && v <= hi }
    var isArr = function(a, n) { return Array.isArray(a) && a.length === n }
    if (!g || typeof g !== "object" || !g.cfg) return false
    var c = g.cfg
    if (!isInt(c.opp, 2, 4) || !isInt(c.rounds, 1, 99) || (c.start !== "d" && c.start !== "h") || !isInt(c.penalty, 0, 9) || (c.scoring !== "cards" && c.scoring !== "chips")) return false
    var n = c.opp + 1
    if (!isInt(g.round, 1, c.rounds) || !isInt(g.turn, 0, n - 1) || !isInt(g.pot, 0, 9999) || typeof g.first !== "boolean") return false
    if (g.phase !== "play" && g.phase !== "round") return false
    if (!isArr(g.pts, n) || !isArr(g.chips, n) || !isArr(g.hands, n) || !isArr(g.rows, 4)) return false
    if (!g.pts.every(function(x) { return isInt(x, 0, 99999) }) || !g.chips.every(function(x) { return isInt(x, -99999, 99999) })) return false
    var seen = {}, total = 0
    for (var s = 0; s < 4; s++) {
        var r = g.rows[s]
        if (r === null) continue
        if (!isArr(r, 2) || !isInt(r[0], 1, 7) || !isInt(r[1], 7, 13)) return false
        for (var k = r[0]; k <= r[1]; k++) { seen[cardId(k, s)] = 1; total++ }
    }
    for (var p = 0; p < n; p++) {
        if (!Array.isArray(g.hands[p])) return false
        for (var i = 0; i < g.hands[p].length; i++) {
            var id = g.hands[p][i]
            if (!isInt(id, 0, 51) || seen[id]) return false
            seen[id] = 1; total++
        }
    }
    if (total !== 52) return false
    if (g.first && g.rows.some(function(x) { return x !== null })) return false
    if (g.phase === "round" && (!g.res || !isArr(g.res.left, n) || !isInt(g.res.winner, 0, n - 1))) return false
    return true
}
function clone(g) { return JSON.parse(JSON.stringify(g)) }
if (typeof module !== "undefined") module.exports = { rank: rank, suit: suit, cardId: cardId, startId: startId, newMatch: newMatch, nextRound: nextRound, openIds: openIds,
    legal: legal, play: play, pass: pass, matchWinners: matchWinners, choose: choose, hint: hint, valid: valid, clone: clone }
