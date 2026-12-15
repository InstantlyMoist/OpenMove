.pragma library
// Dominoes: pure logic (set, dealing, the line of play with its spinner, scoring, computer player, layout).
// A tile is [x, y] with x <= y. The line is {main, sp, north, south}: main is a list of {a, b} placed left to right
// (a = left pip, b = right pip), sp the index of the spinner in main (-1 none), north/south the spinner's arms,
// each {a, b} with a next to the spinner. Sides: "C" first tile, "L"/"R" ends of main, "N"/"S" spinner arms.
// Variants: "block" (no drawing), "draw" (draw until you can play), "fives" (All Fives: draws too, scores ends).

// Pip cells (0..8 of a 3x3 grid) for each face value.
var PIPS = [[], [4], [0, 8], [0, 4, 8], [0, 2, 6, 8], [0, 2, 4, 6, 8], [0, 2, 3, 5, 6, 8], [0, 2, 3, 4, 5, 6, 8],
            [0, 1, 2, 3, 5, 6, 7, 8], [0, 1, 2, 3, 4, 5, 6, 7, 8]]

function clone(o) { return JSON.parse(JSON.stringify(o)) }
function pips(t) { return t[0] + t[1] }
function isDouble(t) { return t[0] === t[1] }

function allTiles(max) {
    var t = []
    for (var x = 0; x <= max; x++) for (var y = x; y <= max; y++) t.push([x, y])
    return t
}

function shuffled(a, rnd) {
    var r = a.slice()
    for (var i = r.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)); var k = r[i]; r[i] = r[j]; r[j] = k }
    return r
}

// The double-nine set is only used with 3 or 4 players.
function maxFor(set, n) { return set === 9 && n >= 3 ? 9 : 6 }
function handSize(max, n) { return max === 6 ? 7 : n === 3 ? 12 : 10 }

function handPips(h) { var s = 0; for (var i = 0; i < h.length; i++) s += pips(h[i]); return s }
function sortHand(h) { return h.sort(function (p, q) { return p[0] - q[0] || p[1] - q[1] }) }

// Opening rank: any double beats any other tile, then more pips, then the higher end.
function rank(t) { return (isDouble(t) ? 1000 : 0) + pips(t) * 10 + t[1] }

// The player holding the highest double (or, with none, the heaviest tile) and its index in that hand.
function opener(hands) {
    var best = { p: 0, i: 0, r: -1 }
    for (var p = 0; p < hands.length; p++) for (var i = 0; i < hands[p].length; i++) {
        var r = rank(hands[p][i]); if (r > best.r) best = { p: p, i: i, r: r } }
    return best
}

function newLine() { return { main: [], sp: -1, north: [], south: [] } }
function armsOpen(L) { return L.sp > 0 && L.sp < L.main.length - 1 }

function endValue(L, side) {
    var m = L.main
    if (side === "L") return m[0].a
    if (side === "R") return m[m.length - 1].b
    var arm = side === "N" ? L.north : L.south
    return arm.length ? arm[arm.length - 1].b : m[L.sp].a
}

// Open ends: [{side, v}] (empty before the first tile). The spinner's arms count once both its sides have a tile.
function ends(L) {
    if (!L.main.length) return []
    var e = [{ side: "L", v: endValue(L, "L") }, { side: "R", v: endValue(L, "R") }]
    if (armsOpen(L)) e.push({ side: "N", v: endValue(L, "N") }, { side: "S", v: endValue(L, "S") })
    return e
}

function place(L, t, side, fives) {
    if (side === "C") L.main = [{ a: t[0], b: t[1] }]
    else {
        var v = endValue(L, side), o = t[0] === v ? t[1] : t[0]
        if (side === "L") { L.main.unshift({ a: o, b: v }); if (L.sp >= 0) L.sp++ }
        else if (side === "R") L.main.push({ a: v, b: o })
        else (side === "N" ? L.north : L.south).push({ a: v, b: o })
    }
    if (fives && L.sp < 0 && isDouble(t)) L.sp = side === "R" ? L.main.length - 1 : 0     // first double played is the spinner
}

// All Fives: the sum of the open ends (a spinner arm counts only once a tile lies on it; a double at an end counts both halves, a lone first tile counts all its pips).
function endsSum(L) {
    var m = L.main, n = m.length
    if (n === 1) return m[0].a + m[0].b
    var s = 0, f = function (it, v) { return it.a === it.b ? 2 * v : v }
    s += f(m[0], m[0].a) + f(m[n - 1], m[n - 1].b)
    if (armsOpen(L)) {
        var arms = [L.north, L.south]
        for (var k = 0; k < 2; k++) if (arms[k].length) s += f(arms[k][arms[k].length - 1], arms[k][arms[k].length - 1].b)
    }
    return s
}
function fivesPts(L) { var s = endsSum(L); return s > 0 && s % 5 === 0 ? s : 0 }

function newGame(cfg, rnd) {
    var g = { cfg: { variant: cfg.variant, n: cfg.n, max: maxFor(cfg.set, cfg.n), target: cfg.target },
              hands: [], yard: [], line: newLine(), turn: 0, passes: 0, scores: [], round: 0, lead: 0, nots: [], last: null, over: null, champion: -1 }
    for (var p = 0; p < cfg.n; p++) g.scores.push(0)
    startRound(g, rnd)
    return g
}

// Deals a new round. The first round starts with the highest double; later rounds start with the last winner.
function startRound(g, rnd) {
    var c = g.cfg, d = shuffled(allTiles(c.max), rnd), hs = handSize(c.max, c.n)
    g.round++; g.hands = []; g.nots = []
    for (var p = 0; p < c.n; p++) { g.hands.push(sortHand(d.splice(0, hs))); g.nots.push([]) }
    g.yard = d; g.line = newLine(); g.passes = 0; g.last = null; g.over = null
    if (g.round === 1) { var o = opener(g.hands); g.lead = o.p; g.turn = o.p; play(g, o.p, o.i, "C") }
    else g.turn = g.lead
}

function nextRound(g, rnd) { startRound(g, rnd) }

// Moves for player p: [{i: hand index, side}].
function legal(g, p) {
    var h = g.hands[p], out = [], E = ends(g.line)
    for (var i = 0; i < h.length; i++) {
        if (!E.length) { out.push({ i: i, side: "C" }); continue }
        for (var k = 0; k < E.length; k++) if (h[i][0] === E[k].v || h[i][1] === E[k].v) out.push({ i: i, side: E[k].side })
    }
    return out
}
function canDraw(g, p) { return g.cfg.variant !== "block" && g.yard.length > 0 && !legal(g, p).length }
function mustPass(g, p) { return !legal(g, p).length && (g.cfg.variant === "block" || !g.yard.length) }

// Points the move would score (All Fives only), without playing it.
function preview(g, p, i, side) {
    if (g.cfg.variant !== "fives") return 0
    var L = clone(g.line)
    place(L, g.hands[p][i], side, true)
    return fivesPts(L)
}

// Plays hand tile i of player p on side; returns the points scored. Ends the round when the hand is empty.
function play(g, p, i, side) {
    var t = g.hands[p].splice(i, 1)[0], f = g.cfg.variant === "fives"
    place(g.line, t, side, f)
    var pts = f ? fivesPts(g.line) : 0
    g.scores[p] += pts; g.last = { p: p, t: t, side: side, pts: pts }; g.passes = 0
    if (!g.hands[p].length) endRound(g, p)
    else g.turn = (p + 1) % g.cfg.n
    return pts
}

function drawTile(g, p) { var t = g.yard.pop(); g.hands[p].push(t); sortHand(g.hands[p]); return t }

// A pass; the values still open are remembered as ones this player lacked. Everyone passing in a row blocks the round.
function pass(g, p) {
    var E = ends(g.line)
    for (var k = 0; k < E.length; k++) if (g.nots[p].indexOf(E[k].v) < 0) g.nots[p].push(E[k].v)
    g.passes++
    if (g.passes >= g.cfg.n) endRound(g, -1)
    else g.turn = (p + 1) % g.cfg.n
}

// w: the player who went out, or -1 when the round is blocked (the lowest hand wins; a tie scores nothing).
// The winner scores the other hands' pips minus their own (All Fives rounds that to the nearest 5).
function endRound(g, w) {
    var left = g.hands.map(handPips), kind = "out", pts = 0, total = 0, q
    for (q = 0; q < left.length; q++) total += left[q]
    if (w < 0) {
        kind = "blocked"
        var lo = Math.min.apply(null, left), who = []
        for (q = 0; q < left.length; q++) if (left[q] === lo) who.push(q)
        w = who.length === 1 ? who[0] : -1
    }
    if (w >= 0) {
        pts = total - 2 * left[w]
        if (g.cfg.variant === "fives") pts = Math.round(pts / 5) * 5
        g.scores[w] += pts; g.lead = w
    } else kind = "tie"
    g.over = { winner: w, kind: kind, pts: pts, left: left }
    var best = Math.max.apply(null, g.scores), top = []
    for (q = 0; q < g.scores.length; q++) if (g.scores[q] === best) top.push(q)
    if (best >= g.cfg.target && top.length === 1) g.champion = top[0]
}

// How good a move looks for the computer (higher is better).
function rate(g, p, m, level) {
    var t = g.hands[p][m.i], f = g.cfg.variant === "fives", L = clone(g.line)
    place(L, t, m.side, f)
    var r = (f ? fivesPts(L) : 0) * 10 + pips(t) + (isDouble(t) ? 1 : 0)
    if (level < 2) return r
    // Hard: leave ends the others passed on, keep tiles that fit my open ends and a mix of numbers.
    var rest = g.hands[p].filter(function (x, k) { return k !== m.i }), E = ends(L), seen = {}
    for (var k = 0; k < E.length; k++) {
        for (var q = 0; q < g.cfg.n; q++) if (q !== p && g.nots[q].indexOf(E[k].v) >= 0) r += 4
        for (var j = 0; j < rest.length; j++) if (rest[j][0] === E[k].v || rest[j][1] === E[k].v) r += 2
    }
    for (var h = 0; h < rest.length; h++) { seen[rest[h][0]] = 1; seen[rest[h][1]] = 1 }
    return r + Object.keys(seen).length * 0.5
}

// Easy plays at random, Normal takes points then dumps heavy tiles, Hard also plays the blocking game.
function aiMove(g, p, level, rnd) {
    var mv = legal(g, p)
    if (level === 0) return mv[Math.floor(rnd() * mv.length)]
    var best = mv[0], br = -1e9
    for (var k = 0; k < mv.length; k++) { var r = rate(g, p, mv[k], level); if (r > br) { br = r; best = mv[k] } }
    return best
}

// Lays the line out as a table: one snake that runs right, turns a corner with an upright tile, runs left, and so on.
// With the spinner's arms open, the spinner sits in the middle: its two sides snake down on either half of the
// screen and the arms stand as vertical tiles above and below it. Every end gets an empty slot to tap.
// Takes the largest tile size (s = one half of a tile) that fits W x H. Items: {k: "t"|"s", a, b, x, y, w, h, vert}
// where a/b are the pips shown left/right (top/bottom when vert) and k "s" is an end slot with its side.
function layout(L, W, H) {
    var sizes = [66, 60, 54, 48, 44, 40, 36, 32, 28, 24, 20, 16, 12, 10, 8], r
    if (!L.main.length) return { items: [], h: 0, s: sizes[0] }
    for (var k = 0; k < sizes.length; k++) { r = flow(L, sizes[k], W); if (r.ok && r.h <= H) break }
    return r
}

// chain: [{k, a, b}] with a the pip toward the start. Snakes from (ox, cy) in direction dir between walls wl..wr.
function snake(chain, ox, cy, dir, wl, wr, s, out) {
    var x = ox, first = true, turned = false
    chain.forEach(function (c, i) {
        var dbl = c.k === "t" && c.a === c.b
        var w = dbl && !turned ? s : 2 * s, end = x + dir * w, last = i === chain.length - 1
        var fits = dir > 0 ? end + (last ? 0 : s) <= wr : end - (last ? 0 : s) >= wl
        if (fits || first) {
            var up = dbl && !turned       // a double stands upright, except right after a corner
            var flip = dir < 0
            out.push({ k: c.k, side: c.side, a: flip ? c.b : c.a, b: flip ? c.a : c.b, x: dir > 0 ? x : end, y: cy - (up ? s : s / 2), w: w, h: up ? 2 * s : s, vert: up })
            x = end; first = false; turned = false
        } else {          // no room: this tile stands across the line as the corner and the next row runs back
            out.push({ k: c.k, side: c.side, a: c.a, b: c.b, x: dir > 0 ? x : x - s, y: cy - s / 2, w: s, h: 2 * s, vert: true })
            x += dir * s; cy += 2 * s; dir = -dir; turned = true; first = true
        }
    })
}

function flow(L, s, W) {
    var out = [], m = L.main
    var slot = function (side) { return { k: "s", side: side } }
    var tile = function (it) { return { k: "t", a: it.a, b: it.b } }
    var back = function (it) { return { k: "t", a: it.b, b: it.a } }
    if (!armsOpen(L)) snake([slot("L")].concat(m.map(tile), [slot("R")]), 0, 0, 1, 0, W, s, out)
    else {
        var cx = W / 2, sp = L.sp
        out.push({ k: "t", a: m[sp].a, b: m[sp].b, x: cx - s / 2, y: -s, w: s, h: 2 * s, vert: true })
        snake(m.slice(0, sp).reverse().map(back).concat([slot("L")]), cx - s / 2, 0, -1, 0, cx - s - 4, s, out)
        snake(m.slice(sp + 1).map(tile).concat([slot("R")]), cx + s / 2, 0, 1, cx + s + 4, W, s, out)
        var arm = function (items, side, up) {
            var y = up ? -s : s
            items.concat([slot(side)]).forEach(function (c) {
                var dbl = c.k === "t" && c.a === c.b, w = dbl ? 2 * s : s, h = dbl ? s : 2 * s, top = up ? y - h : y
                out.push({ k: c.k, side: c.side, a: c.a, b: c.b, x: cx - w / 2, y: top, w: w, h: h, vert: !dbl })
                y = up ? top : top + h })
        }
        arm(L.north.map(back), "N", true)
        arm(L.south.map(tile), "S", false)
    }
    var x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9
    out.forEach(function (it) { x0 = Math.min(x0, it.x); x1 = Math.max(x1, it.x + it.w); y0 = Math.min(y0, it.y); y1 = Math.max(y1, it.y + it.h) })
    var dx = armsOpen(L) ? 0 : (W - (x1 - x0)) / 2 - x0       // a plain line is centred; with arms it is symmetric about the spinner
    out.forEach(function (it) { it.y -= y0; it.x += dx })
    x0 += dx; x1 += dx
    return { items: out, h: y1 - y0, s: s, ok: x0 >= -0.01 && x1 <= W + 0.01 }
}

// Checks a saved game: shapes, a consistent line, and every tile of the set present exactly once.
function valid(g) {
    var isI = function (v, lo, hi) { return typeof v === "number" && Math.floor(v) === v && v >= lo && v <= hi }
    var c = g.cfg
    if (!c || !isI(c.n, 2, 4) || (c.max !== 6 && c.max !== 9) || ["block", "draw", "fives"].indexOf(c.variant) < 0 || !isI(c.target, 1, 100000)) return false
    var max = c.max, L = g.line
    if (!Array.isArray(g.hands) || g.hands.length !== c.n || !Array.isArray(g.yard) || !L || !Array.isArray(L.main) || !Array.isArray(L.north) || !Array.isArray(L.south)) return false
    if (!isI(g.turn, 0, c.n - 1) || !isI(g.passes, 0, c.n) || !isI(g.round, 1, 100000) || !isI(g.lead, 0, c.n - 1) || !isI(g.champion, -1, c.n - 1)) return false
    if (!isI(L.sp, -1, L.main.length - 1) || (L.sp >= 0 && L.main[L.sp].a !== L.main[L.sp].b)) return false
    if (!Array.isArray(g.scores) || g.scores.length !== c.n || !g.scores.every(function (v) { return isI(v, 0, 1000000) })) return false
    if (!Array.isArray(g.nots) || g.nots.length !== c.n || !g.nots.every(Array.isArray)) return false
    if (g.over !== null && (typeof g.over !== "object" || !isI(g.over.winner, -1, c.n - 1) || ["out", "blocked", "tie"].indexOf(g.over.kind) < 0 || !isI(g.over.pts, 0, 100000) || !Array.isArray(g.over.left) || g.over.left.length !== c.n)) return false
    var seen = {}, count = 0, ok = true
    var take = function (x, y) {
        if (!isI(x, 0, max) || !isI(y, 0, max)) { ok = false; return }
        var key = Math.min(x, y) * 10 + Math.max(x, y); if (seen[key]) ok = false; seen[key] = 1; count++ }
    g.hands.forEach(function (h) { if (!Array.isArray(h)) ok = false; else h.forEach(function (t) { if (Array.isArray(t) && t.length === 2) take(t[0], t[1]); else ok = false }) })
    g.yard.forEach(function (t) { if (Array.isArray(t) && t.length === 2) take(t[0], t[1]); else ok = false })
    var chain = function (items, from) {
        items.forEach(function (it) { if (!it || it.a !== from) ok = false; else { take(it.a, it.b); from = it.b } }) }
    L.main.forEach(function (it, k) { if (!it) ok = false; else { take(it.a, it.b); if (k && it.a !== L.main[k - 1].b) ok = false } })
    if (!ok) return false
    ;[L.north, L.south].forEach(function (arm) {
        if (arm.length && !armsOpen(L)) ok = false
        else if (arm.length) chain(arm, L.main[L.sp].a) })
    return ok && count === (max + 1) * (max + 2) / 2
}

if (typeof module !== "undefined") module.exports = { PIPS: PIPS, clone: clone, pips: pips, allTiles: allTiles, shuffled: shuffled, maxFor: maxFor, handSize: handSize, handPips: handPips, opener: opener, newLine: newLine, armsOpen: armsOpen, endValue: endValue, ends: ends, place: place, endsSum: endsSum, fivesPts: fivesPts, newGame: newGame, nextRound: nextRound, legal: legal, canDraw: canDraw, mustPass: mustPass, preview: preview, play: play, drawTile: drawTile, pass: pass, endRound: endRound, aiMove: aiMove, layout: layout, valid: valid }
