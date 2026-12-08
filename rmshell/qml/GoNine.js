.pragma library
// 9x9 Go: simple-ko, area scoring, komi 6.5. Board: array of 81, 0 empty, 1 black, 2 white.
var N = 9, NN = 81, KOMI = 6.5
var NB = [], DG = []
for (var i0 = 0; i0 < NN; i0++) {
    var r0 = Math.floor(i0 / N), c0 = i0 % N, a = [], d = []
    if (r0 > 0) a.push(i0 - N); if (r0 < N - 1) a.push(i0 + N); if (c0 > 0) a.push(i0 - 1); if (c0 < N - 1) a.push(i0 + 1)
    for (var dr = -1; dr <= 1; dr += 2) for (var dc = -1; dc <= 1; dc += 2) { var rr = r0 + dr, cc = c0 + dc; d.push(rr < 0 || rr >= N || cc < 0 || cc >= N ? -1 : rr * N + cc) }
    NB.push(a); DG.push(d)
}
var koPt = -1
var stamp = [], lstamp = [], stampN = 0
for (var s0 = 0; s0 < NN; s0++) { stamp.push(0); lstamp.push(0) }
function newBoard() { var b = []; for (var i = 0; i < NN; i++) b.push(0); return b }
// flood-fill group at i. returns { s: stones, l: liberty count }
function group(b, i) {
    var col = b[i], st = [i], out = [i], libs = 0
    stampN++; stamp[i] = stampN
    while (st.length) {
        var p = st.pop(), nb = NB[p]
        for (var k = 0; k < nb.length; k++) {
            var q = nb[k], v = b[q]
            if (v === 0) { if (lstamp[q] !== stampN) { lstamp[q] = stampN; libs++ } }
            else if (v === col && stamp[q] !== stampN) { stamp[q] = stampN; st.push(q); out.push(q) }
        }
    }
    return { s: out, l: libs }
}
// place stone in-place. returns captured count, or -1 if illegal (board unchanged). sets koPt.
function place(b, i, c, ko) {
    if (b[i] !== 0 || i === ko) return -1
    var o = 3 - c, cap = 0, capPt = -1, nb = NB[i]
    b[i] = c
    for (var k = 0; k < nb.length; k++) {
        var n = nb[k]
        if (b[n] === o) { var g = group(b, n); if (g.l === 0) { for (var j = 0; j < g.s.length; j++) b[g.s[j]] = 0; cap += g.s.length; capPt = g.s[0] } }
    }
    var mine = group(b, i)
    if (mine.l === 0) { b[i] = 0; return -1 }
    koPt = (cap === 1 && mine.s.length === 1 && mine.l === 1) ? capPt : -1
    return cap
}
function isEye(b, i, c) {
    var nb = NB[i], k
    for (k = 0; k < nb.length; k++) if (b[nb[k]] !== c) return false
    var enemy = 0, off = 0, d = DG[i]
    for (k = 0; k < 4; k++) { if (d[k] < 0) off++; else if (b[d[k]] === 3 - c) enemy++ }
    return off ? enemy === 0 : enemy < 2
}
// area score of a board: { b, w, own[] } own: 1 black, 2 white, 0 neutral
function areaScore(b) {
    var own = [], seen = [], bs = 0, ws = 0, i
    for (i = 0; i < NN; i++) { own.push(b[i]); seen.push(false); if (b[i] === 1) bs++; else if (b[i] === 2) ws++ }
    for (i = 0; i < NN; i++) {
        if (b[i] !== 0 || seen[i]) continue
        var st = [i], reg = [i], tb = false, tw = false
        seen[i] = true
        while (st.length) {
            var p = st.pop(), nb = NB[p]
            for (var k = 0; k < nb.length; k++) {
                var q = nb[k]
                if (b[q] === 1) tb = true; else if (b[q] === 2) tw = true
                else if (!seen[q]) { seen[q] = true; st.push(q); reg.push(q) }
            }
        }
        var o = tb && !tw ? 1 : tw && !tb ? 2 : 0
        for (var j = 0; j < reg.length; j++) own[reg[j]] = o
        if (o === 1) bs += reg.length; else if (o === 2) ws += reg.length
    }
    return { b: bs, w: ws, own: own }
}
function tactical(b, last, c, ko) {
    var nb = NB[last], res = []
    for (var k = 0; k < nb.length; k++) {
        var n = nb[k]
        if (b[n] === 0) continue
        var g = group(b, n)
        if (g.l !== 1) continue
        // find the liberty
        var lib = -1
        for (var j = 0; j < g.s.length && lib < 0; j++) { var m = NB[g.s[j]]; for (var t = 0; t < m.length; t++) if (b[m[t]] === 0) { lib = m[t]; break } }
        if (lib >= 0) res.push(lib)
    }
    return res
}
function playout(b0, toMove, ko0, rnd) {
    var b = b0.slice(), c = toMove, passes = 0, ko = ko0, last = -1, m = 0, i, mv
    while (passes < 2 && m < 160) {
        mv = -1
        if (last >= 0 && rnd() < 0.7) {
            var tl = tactical(b, last, c, ko)
            for (i = 0; i < tl.length; i++) { if (place(b, tl[i], c, ko) >= 0) { mv = tl[i]; break } }
        }
        if (mv < 0) {
            var e = []
            for (i = 0; i < NN; i++) if (b[i] === 0) e.push(i)
            var len = e.length
            if (len) {
                var st = Math.floor(rnd() * len)
                for (var t = 0; t < len; t++) {
                    var p = e[(st + t) % len]
                    if (isEye(b, p, c)) continue
                    if (place(b, p, c, ko) >= 0) { mv = p; break }
                }
            }
        }
        if (mv < 0) { passes++; ko = -1; last = -1 }
        else { passes = 0; ko = koPt; last = mv }
        c = 3 - c; m++
    }
    return b
}
function diff(b) { var s = areaScore(b); return s.b - s.w - KOMI }   // > 0 black wins
function ownership(b, toMove, ko, n, rnd) {
    var o = []; for (var i = 0; i < NN; i++) o.push(0)
    for (var k = 0; k < n; k++) { var sc = areaScore(playout(b, toMove, ko, rnd)).own; for (i = 0; i < NN; i++) o[i] += sc[i] === 1 ? 1 : sc[i] === 2 ? -1 : 0 }
    for (i = 0; i < NN; i++) o[i] /= n
    return o
}
// dead stones from an ownership estimate; group-level decision. returns array of indices
function deadStones(b, own) {
    var seen = {}, dead = []
    for (var i = 0; i < NN; i++) {
        if (b[i] === 0 || seen[i]) continue
        var g = group(b, i), sum = 0
        for (var j = 0; j < g.s.length; j++) { seen[g.s[j]] = 1; sum += own[g.s[j]] }
        var avg = sum / g.s.length
        if ((b[i] === 1 && avg < -0.3) || (b[i] === 2 && avg > 0.3)) dead = dead.concat(g.s)
    }
    return dead
}
function scoreWithDead(b, dead) {
    var t = b.slice(); for (var i = 0; i < dead.length; i++) t[dead[i]] = 0
    var s = areaScore(t); return { b: s.b, w: s.w, own: s.own, margin: s.b - s.w - KOMI }
}
// choose a move for colour c. returns { mv: index or -1 for pass, wr }
// lite (hints): only the 14 most promising candidates, one playout each before the time budget
function genMove(b, c, ko, ms, lastWasPass, moves, rnd, lite) {
    var t0 = Date.now(), cands = [], i
    for (i = 0; i < NN; i++) {
        if (b[i] !== 0 || i === ko) continue
        if (isEye(b, i, c)) continue
        var t = b.slice(), cap = place(t, i, c, ko)
        if (cap < 0) continue
        var nko = koPt, r = Math.floor(i / N), cl = i % N, line = Math.min(r, cl, N - 1 - r, N - 1 - cl), pen = 0
        if (cap === 0) {
            var near = false
            for (var dr = -2; dr <= 2 && !near; dr++) for (var dc = -2; dc <= 2; dc++) { var rr = r + dr, cc = cl + dc; if (rr >= 0 && rr < N && cc >= 0 && cc < N && b[rr * N + cc]) { near = true; break } }
            if (line === 0 && !near) pen += 0.2
            else if (line === 0) pen += 0.03
            var g = group(t, i); if (g.l === 1) pen += 0.3
        }
        cands.push({ i: i, t: t, ko: nko, pen: pen, n: 0, w: 0, pri: cap * 3 + Math.min(line, 3) * 0.5 - pen * 5 + (cap === 0 && near ? 1 : 0) })
    }
    if (!cands.length) return { mv: -1, wr: 0.5 }
    if (lite && cands.length > 14) { cands.sort(function (x, y) { return y.pri - x.pri }); cands.length = 14 }
    if (moves >= 14 || lastWasPass) {
        var own = ownership(b, c, ko, lastWasPass ? 60 : 30, rnd), dead = deadStones(b, own), sc = scoreWithDead(b, dead)
        var mine = c === 1 ? sc.margin : -sc.margin
        var settled = true
        for (i = 0; i < NN; i++) if (b[i] === 0 && Math.abs(own[i]) < 0.8) { settled = false; break }
        if (lastWasPass && mine > 0) return { mv: -1, wr: 1 }
        if (settled && mine > 0 && dead.length === 0) return { mv: -1, wr: 1 }
        if (moves > 190) return { mv: -1, wr: 0.5 }
    }
    var total = 0, K = cands.length
    function run(cd) {
        var f = playout(cd.t, 3 - c, cd.ko, rnd), d = diff(f)
        cd.n++; if ((c === 1 && d > 0) || (c === 2 && d < 0)) cd.w++
        total++
    }
    for (var rep = 0; rep < (lite ? 1 : 3); rep++) for (i = 0; i < K; i++) run(cands[i])
    while (Date.now() - t0 < ms) {
        for (var q = 0; q < 24; q++) {
            var bi = 0, bv = -1, lg = Math.log(total + 1)
            for (i = 0; i < K; i++) { var cd = cands[i], v = cd.w / cd.n - cd.pen + 0.5 * Math.sqrt(lg / cd.n); if (v > bv) { bv = v; bi = i } }
            run(cands[bi])
        }
    }
    var mx = 0; for (i = 0; i < K; i++) if (cands[i].n > mx) mx = cands[i].n
    var best = -1, bs = -9
    for (i = 0; i < K; i++) { var cc2 = cands[i]; if (cc2.n < mx * 0.25) continue; var s = cc2.w / cc2.n - cc2.pen; if (s > bs) { bs = s; best = i } }
    return { mv: cands[best].i, wr: cands[best].w / cands[best].n }
}
function lastKo() { return koPt }

// ---- Hint: the move the AI would play for colour c. { mv (-1 = pass), why } ----
function hint(b, c, ko, moveNo) {
    var r = genMove(b, c, ko, 400, false, moveNo, Math.random, true)
    if (r.mv < 0) return { mv: -1, why: "Pass: nothing worth playing is left" }
    var t = b.slice(), cap = place(t, r.mv, c, ko)
    var why = cap > 0 ? "Captures " + cap + " stone" + (cap === 1 ? "" : "s") : "A good point on the board"
    return { mv: r.mv, why: why }
}
if (typeof module !== "undefined") module.exports = { newBoard: newBoard, place: place, hint: hint }
