.pragma library
// Hex 11x11. Board array 121: 0 empty, 1 red (connects top-bottom), 2 blue (connects left-right).
// Cell (r,c) = r*11+c. Neighbours: (r,c±1) (r±1,c) (r-1,c+1) (r+1,c-1). Row r is drawn shifted right by r/2.
var N = 11, NN = 121
var NB = []
for (var i0 = 0; i0 < NN; i0++) {
    var r = Math.floor(i0 / N), c = i0 % N, a = [], d = [[0, -1], [0, 1], [-1, 0], [1, 0], [-1, 1], [1, -1]]
    for (var k = 0; k < 6; k++) { var rr = r + d[k][0], cc = c + d[k][1]; if (rr >= 0 && rr < N && cc >= 0 && cc < N) a.push(rr * N + cc) }
    NB.push(a)
}
function newBoard() { var b = []; for (var i = 0; i < NN; i++) b.push(0); return b }
// does colour p have a complete chain? returns array of cells in the chain or null
function chain(b, p) {
    var seen = [], par = [], st = [], i
    for (i = 0; i < NN; i++) { seen.push(false); par.push(-1) }
    for (i = 0; i < N; i++) { var s = p === 1 ? i : i * N; if (b[s] === p) { seen[s] = true; st.push(s) } }
    while (st.length) {
        var q = st.pop(), rq = Math.floor(q / N), cq = q % N
        if ((p === 1 && rq === N - 1) || (p === 2 && cq === N - 1)) { var out = [], x = q; while (x >= 0) { out.push(x); x = par[x] } return out }
        var nb = NB[q]
        for (var k = 0; k < nb.length; k++) { var n = nb[k]; if (!seen[n] && b[n] === p) { seen[n] = true; par[n] = q; st.push(n) } }
    }
    return null
}
function won(b, p) {
    var seen = [], st = [], i
    for (i = 0; i < NN; i++) seen.push(false)
    for (i = 0; i < N; i++) { var s = p === 1 ? i : i * N; if (b[s] === p) { seen[s] = true; st.push(s) } }
    while (st.length) {
        var q = st.pop()
        if ((p === 1 && q >= NN - N) || (p === 2 && q % N === N - 1)) return true
        var nb = NB[q]
        for (var k = 0; k < nb.length; k++) { var n = nb[k]; if (!seen[n] && b[n] === p) { seen[n] = true; st.push(n) } }
    }
    return false
}
// fewest empty cells p still needs to fill to connect (0-1 BFS). 999 if blocked.
function dist(b, p) {
    var INF = 999, d = [], i, dq = [], head = 0
    for (i = 0; i < NN; i++) d.push(INF)
    var front = []
    for (i = 0; i < N; i++) { var s = p === 1 ? i : i * N; if (b[s] !== 3 - p) { d[s] = b[s] === 0 ? 1 : 0; front.push(s) } }
    // Dijkstra with small integer costs via bucket relaxation
    var buckets = [[], [], [], [], [], [], [], [], [], [], [], [], [], [], [], [], [], [], [], [], [], [], [], []]
    for (i = 0; i < front.length; i++) buckets[d[front[i]]].push(front[i])
    for (var lv = 0; lv < buckets.length; lv++) {
        var bk = buckets[lv]
        for (var j = 0; j < bk.length; j++) {
            var q = bk[j]
            if (d[q] !== lv) continue
            if ((p === 1 && q >= NN - N) || (p === 2 && q % N === N - 1)) return lv
            var nb = NB[q]
            for (var k = 0; k < nb.length; k++) {
                var n = nb[k], v = b[n]
                if (v === 3 - p) continue
                var nd = lv + (v === 0 ? 1 : 0)
                if (nd < d[n] && nd < buckets.length) { d[n] = nd; buckets[nd].push(n) }
            }
        }
    }
    return INF
}
// quick random fill: who wins if all empties get filled randomly, `next` to move
function fill(b, next, rnd) {
    var t = b.slice(), e = [], i
    for (i = 0; i < NN; i++) if (t[i] === 0) e.push(i)
    for (i = e.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)), x = e[i]; e[i] = e[j]; e[j] = x }
    for (i = 0; i < e.length; i++) t[e[i]] = (i % 2 === 0) ? next : 3 - next
    return won(t, 1) ? 1 : 2
}
function genMove(b, c, ms, rnd) {
    var t0 = Date.now(), o = 3 - c, i, cands = [], empt = 0
    for (i = 0; i < NN; i++) if (b[i] === 0) empt++
    if (!empt) return -1
    for (i = 0; i < NN; i++) {
        if (b[i] !== 0) continue
        b[i] = c
        var dm = dist(b, c)
        if (dm === 0) { b[i] = 0; return i }
        var dopp = dist(b, o)
        b[i] = 0
        var r = Math.floor(i / N), cc = i % N, cen = Math.abs(r - 5) + Math.abs(cc - 5)
        cands.push({ i: i, h: (dopp - dm) * 10 - cen * 0.3 + rnd() * 0.5, n: 0, w: 0 })
    }
    cands.sort(function (x, y) { return y.h - x.h })
    var K = Math.min(cands.length, 14); cands.length = K
    var total = 0
    function run(cd) {
        b[cd.i] = c
        var w = fill(b, o, rnd)
        b[cd.i] = 0
        cd.n++; if (w === c) cd.w++
        total++
    }
    for (var rep = 0; rep < 4; rep++) for (i = 0; i < K; i++) run(cands[i])
    while (Date.now() - t0 < ms) {
        for (var q = 0; q < 20; q++) {
            var bi = 0, bv = -1, lg = Math.log(total + 1)
            for (i = 0; i < K; i++) { var cd = cands[i], v = cd.w / cd.n + 0.4 * Math.sqrt(lg / cd.n) + cd.h * 0.002; if (v > bv) { bv = v; bi = i } }
            run(cands[bi])
        }
    }
    var best = 0, bs = -1
    for (i = 0; i < K; i++) { var s = cands[i].w / cands[i].n + cands[i].n * 0.0005; if (s > bs) { bs = s; best = i } }
    return cands[best].i
}
// would the AI swap this opening stone? (stone at index i placed by red)
function shouldSwap(i) {
    var r = Math.floor(i / N), c = i % N
    var line = Math.min(r, c, N - 1 - r, N - 1 - c)
    if (r === 0 || r === N - 1) return false
    if (line >= 2) return true
    if (line === 1 && Math.abs(r - 5) <= 2 && Math.abs(c - 5) <= 3) return true
    return false
}
function randomOpening(rnd) { var r = 4 + Math.floor(rnd() * 3), c = 4 + Math.floor(rnd() * 3); return r * N + c }
function balancedOpening(rnd) { var cs = [1, 2]; return (2 + Math.floor(rnd() * 7)) * N + cs[Math.floor(rnd() * 2)] }

// ---- Hint: the stone the AI would play for colour c. { cell, why } ----
function hint(b, c, ms, rnd) {
    var cell = genMove(b.slice(), c, ms, rnd || Math.random); if (cell < 0) return null
    var t = b.slice(); t[cell] = c
    var d0 = dist(b, c), d1 = dist(t, c), o0 = dist(b, 3 - c), o1 = dist(t, 3 - c), why
    // t: "Completes your chain and wins"
    // t: "Shortens your chain to %1 and blocks the tablet"
    // t: "Shortens your chain to %1 stones"
    // t: "Blocks the tablet's shortest route"
    // t: "A strong point near the middle"
    if (d1 === 0) why = "Completes your chain and wins"
    else if (d1 < d0 && o1 > o0) why = "Shortens your chain to " + d1 + " and blocks the tablet"
    else if (d1 < d0) why = "Shortens your chain to " + d1 + " stones"
    else if (o1 > o0) why = "Blocks the tablet's shortest route"
    else why = "A strong point near the middle"
    return { cell: cell, why: why }
}
if (typeof module !== "undefined") module.exports = { newBoard: newBoard, dist: dist, won: won, hint: hint }
