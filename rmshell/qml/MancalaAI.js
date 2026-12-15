.pragma library
// Mancala: Kalah (6x4, stores), Oware (abapa, 6x4, captures go to a tally) and Toguz Kumalak (9x9, tuzdyks).
// A game state is { v, n, b, sc, tz, turn, quiet, over }:
//   b      seeds per house. Kalah: 0-5 side 0, 6 store 0, 7-12 side 1, 13 store 1. Oware / Toguz: side 0 is 0..n-1,
//          side 1 is n..2n-1. Sowing always runs to the next index (anticlockwise), side 0 is the player at the bottom.
//   sc     the two tallies (Oware, Toguz); Kalah keeps its score in the stores
//   tz     Toguz: index of the tuzdyk each side owns (it lies on the other side), or -1
//   quiet  Oware: moves in a row without a capture (both players)
//   hist   Oware: keys (board + side to move) of the positions since the last capture; the third time one comes up the game ends.
//          null inside the search (not tracked there)
//   why    set when the game ended early: "quiet" (100 moves without a capture) or "repeat" (same position a third time)
var VARIANTS = ["kalah", "oware", "toguz"]
var SIZE = { kalah: 6, oware: 6, toguz: 9 }
var SEEDS = { kalah: 48, oware: 48, toguz: 162 }
var QUIET_LIMIT = 100          // Oware: this many moves without a capture ends the game (the seeds just go round)
var WIN_AT = { oware: 25, toguz: 82 }

function newGame(v) {
    var n = SIZE[v], b = [], i
    if (v === "kalah") for (i = 0; i < 14; i++) b.push(i % 7 === 6 ? 0 : 4)
    else for (i = 0; i < 2 * n; i++) b.push(v === "oware" ? 4 : 9)
    var st = { v: v, n: n, b: b, sc: [0, 0], tz: [-1, -1], turn: 0, quiet: 0, over: false, why: "" }
    if (v === "oware") st.hist = [posKey(st)]
    return st
}
function posKey(st) { return st.b.join(",") + "|" + st.turn }
function stride(st) { return st.v === "kalah" ? 7 : st.n }
function first(st, s) { return s * stride(st) }          // index of the first house of side s
function sideOf(st, i) { return i < stride(st) ? 0 : 1 }
function score(st, s) { return st.v === "kalah" ? st.b[6 + 7 * s] : st.sc[s] }
function seeds(st, s) { var t = 0, f = first(st, s); for (var k = 0; k < st.n; k++) t += st.b[f + k]; return t }

// Houses the side to move may sow.
function legal(st) {
    var f = first(st, st.turn), m = [], k
    if (st.v === "oware" && seeds(st, 1 - st.turn) === 0) {        // an empty opponent must be fed
        for (k = 0; k < st.n; k++) if (k + st.b[f + k] >= st.n) m.push(f + k)
        return m
    }
    for (k = 0; k < st.n; k++) if (st.b[f + k] > 0) m.push(f + k)
    return m
}

// Play house `pit` for the side to move. Returns { st, cap, extra, tuz, grand, last, over }.
function play(st, pit) {
    var r
    if (st.v === "kalah") r = playKalah(st, pit)
    else if (st.v === "oware") r = playOware(st, pit)
    else r = playToguz(st, pit)
    return r
}

function playKalah(st, pit) {
    var r = sow(st.b, st.turn, pit)
    var ns = { v: st.v, n: st.n, b: r.b, sc: st.sc, tz: st.tz, turn: r.turn, quiet: 0, over: r.over, why: "" }
    return { st: ns, cap: r.cap, extra: r.extra, tuz: false, grand: false, last: r.last, over: r.over }
}

// Everything left on a side goes to its owner (Oware, Toguz end of game).
function sweep(ns) {
    for (var s = 0; s < 2; s++) { var f = first(ns, s); for (var k = 0; k < ns.n; k++) { ns.sc[s] += ns.b[f + k]; ns.b[f + k] = 0 } }
}
// After a move: the game is over when someone reached the winning tally or the next player cannot move.
function finish(ns) {
    var limit = WIN_AT[ns.v]
    if (ns.sc[0] >= limit || ns.sc[1] >= limit) ns.over = true
    else if (legal(ns).length === 0) { sweep(ns); ns.over = true }
    else if (ns.v === "oware" && ns.quiet >= QUIET_LIMIT) { sweep(ns); ns.over = true; ns.why = "quiet" }
    else if (ns.v === "oware" && ns.hist && repeats(ns.hist, posKey(ns)) >= 3) { sweep(ns); ns.over = true; ns.why = "repeat" }
    return ns.over
}

function repeats(h, key) { var c = 0; for (var i = 0; i < h.length; i++) if (h[i] === key) c++; return c }

function playOware(st, pit) {
    var b = st.b.slice(), sc = st.sc.slice(), me = st.turn, opp = 1 - me, n = b[pit], i = pit, cap = 0, grand = false
    b[pit] = 0
    while (n > 0) { i = (i + 1) % 12; if (i === pit) continue; b[i]++; n-- }     // a lap skips the house it started from
    if (sideOf(st, i) === opp && (b[i] === 2 || b[i] === 3)) {
        var t = b.slice(), j = i, got = 0
        while (j >= 0 && sideOf(st, j) === opp && (t[j] === 2 || t[j] === 3)) { got += t[j]; t[j] = 0; j-- }
        var left = 0, f = first(st, opp)
        for (var k = 0; k < 6; k++) left += t[f + k]
        if (left === 0) grand = true                                              // would take everything: takes nothing
        else { b = t; cap = got; sc[me] += got }
    }
    var ns = { v: st.v, n: st.n, b: b, sc: sc, tz: st.tz, turn: opp, quiet: cap ? 0 : st.quiet + 1, over: false, why: "", hist: null }
    if (st.hist) { ns.hist = cap ? [] : st.hist.slice(); ns.hist.push(posKey(ns)) }
    finish(ns)
    return { st: ns, cap: cap, extra: false, tuz: false, grand: grand, last: i, over: ns.over, why: ns.why }
}

// Houses are numbered 1..9 on their own side; position = index % 9.
function playToguz(st, pit) {
    var b = st.b.slice(), sc = st.sc.slice(), tz = st.tz.slice(), me = st.turn, opp = 1 - me, n = b[pit], i = pit, cap = 0, tuz = false
    b[pit] = 0
    for (var k = 0; k < n; k++) {
        i = n === 1 ? (pit + 1) % 18 : (pit + k) % 18        // the first stone goes back in its own house (a lone stone moves on)
        if (i === tz[0]) sc[0]++
        else if (i === tz[1]) sc[1]++
        else b[i]++
    }
    if (sideOf(st, i) === opp && i !== tz[me]) {
        if (b[i] % 2 === 0) { cap = b[i]; sc[me] += cap; b[i] = 0 }
        else if (b[i] === 3 && tz[me] < 0 && i % 9 !== 8 && (tz[opp] < 0 || tz[opp] % 9 !== i % 9)) {
            tz[me] = i; sc[me] += 3; b[i] = 0; tuz = true
        }
    }
    var ns = { v: st.v, n: st.n, b: b, sc: sc, tz: tz, turn: opp, quiet: 0, over: false, why: "" }
    finish(ns)
    return { st: ns, cap: cap, extra: false, tuz: tuz, grand: false, last: i, over: ns.over }
}

// Kalah 6x4 on its 14-index board. Returns {b, turn, extra, cap, over, last}; pit is an absolute index.
function store(s) { return 6 + 7 * s }
function sow(b0, turn, pit) {
    var b = b0.slice(), n = b[pit], i = pit, skip = store(1 - turn), cap = 0
    b[pit] = 0
    while (n > 0) { i = (i + 1) % 14; if (i === skip) continue; b[i]++; n-- }
    var mine = i >= 7 * turn && i <= 7 * turn + 5
    if (mine && b[i] === 1 && b[12 - i] > 0) {
        cap = b[12 - i] + 1; b[store(turn)] += cap; b[i] = 0; b[12 - i] = 0 }
    var extra = i === store(turn)
    var over = sideEmpty(b, 0) || sideEmpty(b, 1)
    if (over) { for (var s = 0; s < 2; s++) for (var k = 7 * s; k < 7 * s + 6; k++) { b[store(s)] += b[k]; b[k] = 0 } }
    return { b: b, turn: extra && !over ? turn : 1 - turn, extra: extra && !over, cap: cap, over: over, last: i }
}
function sideEmpty(b, s) { for (var k = 7 * s; k < 7 * s + 6; k++) if (b[k]) return false; return true }

// +1 / 0 / -1: how side 0 did when the game is over
function result(st) { var d = score(st, 0) - score(st, 1); return d > 0 ? 1 : d < 0 ? -1 : 0 }

// Is a saved game state well formed? (every seed accounted for, tuzdyks on the right side)
function valid(o) {
    var n = SIZE[o.v]
    if (!n || !Array.isArray(o.b) || o.b.length !== (o.v === "kalah" ? 14 : 2 * n)) return false
    var tot = 0, k
    for (k = 0; k < o.b.length; k++) { if (typeof o.b[k] !== "number" || o.b[k] < 0 || Math.floor(o.b[k]) !== o.b[k]) return false; tot += o.b[k] }
    if (o.turn !== 0 && o.turn !== 1) return false
    if (o.v !== "kalah") {
        if (!Array.isArray(o.sc) || o.sc.length !== 2 || !Array.isArray(o.tz) || o.tz.length !== 2) return false
        for (k = 0; k < 2; k++) {
            if (typeof o.sc[k] !== "number" || o.sc[k] < 0 || Math.floor(o.sc[k]) !== o.sc[k]) return false
            if (o.tz[k] !== -1 && !(o.v === "toguz" && Math.floor(o.tz[k]) === o.tz[k] && o.tz[k] >= n * (1 - k) && o.tz[k] < n * (2 - k) && o.tz[k] % 9 !== 8 && o.b[o.tz[k]] === 0)) return false
            tot += o.sc[k]
        }
        if (o.tz[0] >= 0 && o.tz[1] >= 0 && o.tz[0] % 9 === o.tz[1] % 9) return false
    }
    if (tot !== SEEDS[o.v]) return false
    return !!legal(restore(o)).length
}
function histOk(h) {
    if (!Array.isArray(h) || h.length > QUIET_LIMIT + 2) return false
    for (var i = 0; i < h.length; i++) if (typeof h[i] !== "string" || h[i].length > 80) return false
    return true
}
function restore(o) {
    return { v: o.v, n: SIZE[o.v], b: o.b.slice(), sc: o.v === "kalah" ? [0, 0] : o.sc.slice(), tz: o.v === "kalah" ? [-1, -1] : o.tz.slice(),
             turn: o.turn, quiet: o.quiet > 0 ? Math.floor(o.quiet) : 0, over: false, why: "",
             hist: o.v !== "oware" ? undefined : histOk(o.hist) ? o.hist.slice() : [posKey(o)] }
}

// ---- evaluation, from side p's view ----
function evalSt(st, p) {
    var q = 1 - p, e = (score(st, p) - score(st, q)) * 10
    if (st.v === "kalah") return e + (seeds(st, p) - seeds(st, q)) * 1.5
    if (st.v === "oware") {
        var ne = 0, nq = 0
        for (var k = 0; k < 6; k++) { if (st.b[first(st, p) + k]) ne++; if (st.b[first(st, q) + k]) nq++ }
        return e + (seeds(st, p) - seeds(st, q)) * 0.3 + (ne - nq) * 0.5
    }
    return e + (st.tz[p] >= 0 ? 50 : 0) - (st.tz[q] >= 0 ? 50 : 0) + (seeds(st, p) - seeds(st, q)) * 0.2
}
function termValue(st, p) {
    var d = score(st, p) - score(st, 1 - p)
    return (d > 0 ? 10000 : d < 0 ? -10000 : 0) + d * 100
}
// Kalah: the house nearest the store first (free turns); the rest in their order
function ordered(st, mv) {
    if (st.v !== "kalah") return mv
    var s = store(st.turn) - 1
    return mv.slice().sort(function (x, y) { return (x === s ? 0 : 1) - (y === s ? 0 : 1) })
}

// ---- Alpha-beta that can be paused and resumed (explicit stack), so a slow CPU can think in slices ----
// newSearch(st, { depth, ms, slip, rnd }): iterative deepening, the best move found so far first. ms is the thinking time
// in total. Call stepSearch(S, sliceMs) until it returns true; searchMove(S) is then the house to sow.
// stepSearch(S, 0, nodes) slices by node count instead (tests).
function newSearch(st, opt) {
    var rnd = opt.rnd || Math.random, mv = legal(st)
    if (st.hist) st = { v: st.v, n: st.n, b: st.b, sc: st.sc, tz: st.tz, turn: st.turn, quiet: st.quiet, over: st.over, why: "", hist: null }   // repetition is not searched
    var S = { done: false, best: mv.length ? mv[0] : null, p: st.turn, root: st, maxDepth: opt.depth || 1, total: opt.ms === undefined ? Infinity : opt.ms,
              used: 0, nodes: 0, nodeLimit: Infinity, sliceEnd: Infinity, depth: 1, mv: mv, F: [] }
    if (mv.length < 2) { S.done = true; return S }
    if (opt.slip && rnd() < opt.slip) { S.best = mv[Math.floor(rnd() * mv.length)]; S.done = true; return S }
    for (var i = mv.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)), x = mv[i]; mv[i] = mv[j]; mv[j] = x }   // ties are random
    S.mv = ordered(st, mv); S.best = S.mv[0]
    openRoot(S)
    return S
}
function frame(st, mv, d, a, b, p) {
    var mx = st.turn === p
    return { st: st, mv: mv, i: 0, d: d, a: a, b: b, mx: mx, best: mx ? -1e9 : 1e9, pick: -1 }
}
function openRoot(S) { S.F = [frame(S.root, S.mv.slice(), S.depth, -1e9, 1e9, S.p)] }
function give(f, v) {
    if (f.mx) { if (v > f.best) { f.best = v; f.pick = f.i - 1 } if (v > f.a) f.a = v }
    else { if (v < f.best) { f.best = v; f.pick = f.i - 1 } if (v < f.b) f.b = v }
    if (f.a >= f.b) f.i = f.mv.length
}
// Works until the current depth is finished (true) or the slice runs out (false).
function runDepth(S) {
    var F = S.F
    while (true) {
        var f = F[F.length - 1]
        if (f.i >= f.mv.length) {
            if (F.length === 1) return true
            F.pop(); give(F[F.length - 1], f.best); continue
        }
        if (S.nodes >= S.nodeLimit || ((S.nodes & 31) === 0 && Date.now() >= S.sliceEnd)) return false
        S.nodes++
        var r = play(f.st, f.mv[f.i++])
        if (r.over) give(f, termValue(r.st, S.p))
        else if (f.d === 1) give(f, evalSt(r.st, S.p))
        else F.push(frame(r.st, ordered(r.st, legal(r.st)), f.d - 1, f.a, f.b, S.p))
    }
}
function stepSearch(S, sliceMs, nodes) {
    if (S.done) return true
    var t0 = Date.now()
    S.nodeLimit = nodes ? S.nodes + nodes : Infinity
    S.sliceEnd = Math.min(sliceMs ? t0 + sliceMs : Infinity, t0 + (S.total - S.used))
    while (true) {
        if (!runDepth(S)) {
            S.used += Date.now() - t0
            if (S.used >= S.total) S.done = true             // out of time: the last finished depth decides
            return S.done
        }
        var f = S.F[0]
        S.best = S.mv[f.pick]
        S.mv.splice(f.pick, 1); S.mv.unshift(S.best)         // search the best move first next time
        S.depth++
        if (S.depth > S.maxDepth || Math.abs(f.best) >= 5000) { S.done = true; S.used += Date.now() - t0; return true }
        openRoot(S)
    }
}
function searchMove(S) { return S.best }

var LEVELS = { easy: { depth: 2, ms: 250, slip: 0.25 }, normal: { depth: 5, ms: 600, slip: 0 }, hard: { depth: 14, ms: 1000, slip: 0 } }
var HINT = { depth: 8, ms: 900, slip: 0 }
function levelSearch(st, level) { return newSearch(st, LEVELS[LEVELS[level] ? level : "normal"]) }
function bestMove(st, opt) {
    var S = newSearch(st, opt)
    while (!stepSearch(S, 0)) { /* until done */ }
    return S.best
}

// ---- Hint: why `pit` is a good move for the side to move. { pit, why, n } (n fills the %1) ----
function hintFor(st, pit) {
    var r = play(st, pit), me = st.turn, why, n = 0
    // t: "Finishes the game with you ahead"
    // t: "Ends in your store, so you go again"
    // t: "Captures %1 seeds"
    // t: "Captures %1 stones"
    // t: "Makes a tuzdyk: that house is yours for good"
    // t: "The best move after looking ahead"
    if (r.over && score(r.st, me) > score(r.st, 1 - me)) why = "Finishes the game with you ahead"
    else if (r.extra) why = "Ends in your store, so you go again"
    else if (r.tuz) why = "Makes a tuzdyk: that house is yours for good"
    else if (r.cap) { why = st.v === "toguz" ? "Captures %1 stones" : "Captures %1 seeds"; n = r.cap }
    else why = "The best move after looking ahead"
    return { pit: pit, why: why, n: n }
}
// All in one go (tests); the app runs the search in slices and calls hintFor
function hint(st) {
    if (!legal(st).length) return null
    return hintFor(st, bestMove(st, HINT))
}

if (typeof module !== "undefined") module.exports = { VARIANTS: VARIANTS, SIZE: SIZE, SEEDS: SEEDS, newGame: newGame, legal: legal, play: play, score: score, seeds: seeds,
    first: first, result: result, valid: valid, restore: restore, newSearch: newSearch, stepSearch: stepSearch, searchMove: searchMove, levelSearch: levelSearch,
    bestMove: bestMove, hint: hint, hintFor: hintFor, evalSt: evalSt, posKey: posKey, LEVELS: LEVELS, HINT: HINT, sow: sow }
