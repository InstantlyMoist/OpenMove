.pragma library
// A depth-limited alpha-beta search for two-player board games that can be paused and resumed, so the UI never
// freezes: newSearch() makes the state, stepSearch() works on it for a little while until it returns true.
// A game object (see BaghChal.js) supplies: moves(st), apply(st, m), over(st, moves) (a value in the maximiser's
// favour, or null while the game goes on), evalf(st, moves), maxim(st) (true when the side to move maximises),
// prio(m) (higher is tried first) and noisy(moves) (true when a capture is on offer; the search then looks a ply
// deeper, up to EXTRA times in a row, so it does not stop in the middle of an exchange).
var WIN = 100000
var INF = 1e9
var EXTRA = 3
var LEVELS = { easy: { depth: 2, ms: 300, slip: 0.3 }, normal: { depth: 4, ms: 700, slip: 0 }, hard: { depth: 12, ms: 1400, slip: 0 } }
var HINT = { depth: 6, ms: 700, slip: 0 }

// level: "easy" / "normal" / "hard" (anything else is normal)
function levelOf(v) { return v === "easy" || v === "hard" ? v : "normal" }

function frame(S, st, ms, d, a, b, ext) {
    return { st: st, ms: ms, d: d, a: a, b: b, ext: ext, mx: S.g.maxim(st), i: 0, best: S.g.maxim(st) ? -INF : INF, bm: -1 }
}
function openDepth(S) { S.stack = [frame(S, S.st, S.mv.slice(), S.depth, -INF, INF, 0)] }

// opt: { depth, ms (total thinking time, CPU), slip (chance of a random move), rnd }
function newSearch(g, st, opt) {
    var rnd = opt.rnd || Math.random
    var S = { g: g, st: st, done: false, best: null, used: 0, total: opt.ms === undefined ? Infinity : opt.ms,
              maxDepth: opt.depth || 1, nodes: 0, ticks: 0, depth: 1, stack: [], mv: g.moves(st) }
    if (!S.mv.length) { S.done = true; return S }
    if (opt.slip && rnd() < opt.slip) { S.best = S.mv[Math.floor(rnd() * S.mv.length)]; S.done = true; return S }
    // shuffle first so equal moves are picked at random, then the likely good ones (captures) go first
    for (var i = S.mv.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)), x = S.mv[i]; S.mv[i] = S.mv[j]; S.mv[j] = x }
    S.mv = S.mv.map(function (m, k) { return [m, g.prio(m), k] }).sort(function (p, q) { return q[1] - p[1] || p[2] - q[2] }).map(function (p) { return p[0] })
    S.best = S.mv[0]
    openDepth(S)
    return S
}

// hands v to the frame on top of the stack, for the move it was trying
function give(S, v) {
    var f = S.stack[S.stack.length - 1]
    if (f.mx) { if (v > f.best) { f.best = v; f.bm = f.i } if (v > f.a) f.a = v }
    else { if (v < f.best) { f.best = v; f.bm = f.i } if (v < f.b) f.b = v }
    f.i++
}

// Works for sliceMs milliseconds (or for `nodes` positions when that is given: tests); true when the search is finished.
function stepSearch(S, sliceMs, nodes) {
    if (S.done) return true
    var g = S.g, t0 = Date.now(), room = S.total - S.used
    var timeEnd = t0 + (sliceMs ? Math.min(sliceMs, room) : room), nodeEnd = nodes ? S.nodes + nodes : Infinity
    while (true) {
        if ((++S.ticks & 15) === 0 && Date.now() >= timeEnd || S.nodes >= nodeEnd) {
            S.used += Date.now() - t0
            if (S.used >= S.total) {                           // out of time: the best move found so far in the unfinished depth stands
                var r = S.stack[0]
                if (r && r.bm >= 0) S.best = S.mv[r.bm]
                S.done = true
            }
            return S.done
        }
        var f = S.stack[S.stack.length - 1], v
        if (f.i >= f.ms.length || f.a >= f.b) {
            v = f.best
            S.stack.pop()
            if (S.stack.length) { give(S, v); continue }
            // a whole depth is done: its best move goes first next time
            S.best = S.mv[f.bm]
            S.mv.splice(f.bm, 1); S.mv.unshift(S.best)
            if (Math.abs(v) > WIN - 200 || S.depth >= S.maxDepth) { S.done = true; S.used += Date.now() - t0; return true }
            S.depth++
            openDepth(S)
            continue
        }
        var child = g.apply(f.st, f.ms[f.i]), cm = g.moves(child)
        S.nodes++
        v = g.over(child, cm)
        if (v !== null) { give(S, v > 0 ? v - S.stack.length : v < 0 ? v + S.stack.length : 0); continue }
        var extend = f.d <= 1 && f.ext < EXTRA && g.noisy(cm)
        if (f.d <= 1 && !extend) { give(S, g.evalf(child, cm)); continue }
        S.stack.push(frame(S, child, cm, f.d <= 1 ? 1 : f.d - 1, f.a, f.b, extend ? f.ext + 1 : f.ext))
    }
}

// the move found (null when there is none)
function searchMove(S) { return S.best }

// All in one go (tests)
function search(g, st, opt) {
    var S = newSearch(g, st, opt)
    while (!stepSearch(S, 0)) { /* until done */ }
    return S.best
}

if (typeof module !== "undefined") module.exports = { newSearch: newSearch, stepSearch: stepSearch, searchMove: searchMove, search: search, levelOf: levelOf, LEVELS: LEVELS, HINT: HINT, WIN: WIN }
