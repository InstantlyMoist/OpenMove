.pragma library
// Nine Men's Morris. Points 0-23: ring r = floor(i/8) (0 outer), k = i%8 clockwise from top-left corner.
var ADJ = [], MILLS = []
;(function () {
    for (var i = 0; i < 24; i++) ADJ.push([])
    for (var r = 0; r < 3; r++) for (var k = 0; k < 8; k++) {
        var a = r * 8 + k, b = r * 8 + (k + 1) % 8
        ADJ[a].push(b); ADJ[b].push(a)
        if (k % 2 === 1 && r < 2) { var c = (r + 1) * 8 + k; ADJ[a].push(c); ADJ[c].push(a) }
    }
    for (var r2 = 0; r2 < 3; r2++) for (var s = 0; s < 4; s++) MILLS.push([r2 * 8 + 2 * s, r2 * 8 + 2 * s + 1, r2 * 8 + (2 * s + 2) % 8])
    for (var k2 = 1; k2 < 8; k2 += 2) MILLS.push([k2, 8 + k2, 16 + k2])
})()
function newState() { var g = []; for (var i = 0; i < 24; i++) g.push(0); return { g: g, h: [9, 9], t: 0, nc: 0 } }
function count(s, p) { var n = 0; for (var i = 0; i < 24; i++) if (s.g[i] === p + 1) n++; return n }
function inMill(g, i) { var v = g[i]; if (!v) return false
    for (var m = 0; m < MILLS.length; m++) { var L = MILLS[m]
        if ((L[0] === i || L[1] === i || L[2] === i) && g[L[0]] === v && g[L[1]] === v && g[L[2]] === v) return true }
    return false }
function removable(g, p) { // opponent (of p) pieces p may take
    var o = 2 - p, free = [], all = []        // p is index 0/1: opponent id = 2 - p
    for (var i = 0; i < 24; i++) if (g[i] === o) { all.push(i); if (!inMill(g, i)) free.push(i) }
    return free.length ? free : all }
function flying(s, p) { return s.h[p] === 0 && count(s, p) === 3 }
// moves: {f: from or -1, to, rem: -1 or point}
function moves(s) {
    var p = s.t, id = p + 1, out = [], g = s.g
    function add(f, to) {
        var g2 = g.slice(); if (f >= 0) g2[f] = 0; g2[to] = id
        if (inMill(g2, to)) { var rs = removable(g2, p); for (var k = 0; k < rs.length; k++) out.push({ f: f, to: to, rem: rs[k] }) }
        else out.push({ f: f, to: to, rem: -1 }) }
    if (s.h[p] > 0) { for (var i = 0; i < 24; i++) if (!g[i]) add(-1, i) }
    else if (flying(s, p)) { for (var a = 0; a < 24; a++) if (g[a] === id) for (var b = 0; b < 24; b++) if (!g[b]) add(a, b) }
    else for (var c = 0; c < 24; c++) if (g[c] === id) for (var d = 0; d < ADJ[c].length; d++) if (!g[ADJ[c][d]]) add(c, ADJ[c][d])
    return out
}
function apply(s, m) {
    var p = s.t, g = s.g.slice(), h = s.h.slice(), nc = s.nc + 1
    if (m.f >= 0) g[m.f] = 0; else h[p]--
    g[m.to] = p + 1
    if (m.rem >= 0) { g[m.rem] = 0; nc = 0 }
    return { g: g, h: h, t: 1 - p, nc: nc }
}
// winner: -1 none, 0/1 player index that has won, 2 draw
function result(s) {
    var p = s.t
    if (s.h[p] + count(s, p) < 3) return 1 - p
    if (s.nc >= 80) return 2
    if (s.h[p] === 0 && moves(s).length === 0) return 1 - p
    return -1
}
function evalS(s, p) {
    var o = 1 - p, g = s.g, e = 0
    e += 100 * ((s.h[p] + count(s, p)) - (s.h[o] + count(s, o)))
    var two = 0, mills = 0
    for (var m = 0; m < MILLS.length; m++) { var L = MILLS[m], a = [0, 0, 0]
        for (var k = 0; k < 3; k++) a[g[L[k]]]++
        if (a[p + 1] === 3) mills++; else if (a[o + 1] === 3) mills--
        else if (a[0] === 1 && a[p + 1] === 2) two++; else if (a[0] === 1 && a[o + 1] === 2) two-- }
    e += 25 * mills + 18 * two
    var mob = 0
    for (var i = 0; i < 24; i++) if (g[i]) { var n = 0; for (var d = 0; d < ADJ[i].length; d++) if (!g[ADJ[i][d]]) n++; mob += g[i] === p + 1 ? n : -n }
    e += 5 * mob
    return e
}
var deadline = 0, timedOut = false
function search(s, depth, a, b, p, ply) {
    var r = result(s)
    if (r === 2) return 0
    if (r >= 0) return (r === p ? 1 : -1) * (100000 - ply)
    if (depth === 0) return evalS(s, p)
    if ((++nodes & 255) === 0 && Date.now() > deadline) timedOut = true
    if (timedOut) return 0
    var ms = moves(s), mx = s.t === p, best = mx ? -1e9 : 1e9
    // order: captures first
    ms.sort(function (x, y) { return (y.rem >= 0 ? 1 : 0) - (x.rem >= 0 ? 1 : 0) })
    for (var i = 0; i < ms.length; i++) {
        var v = search(apply(s, ms[i]), depth - 1, a, b, p, ply + 1)
        if (mx) { if (v > best) best = v; if (best > a) a = best } else { if (v < best) best = v; if (best < b) b = best }
        if (a >= b) break }
    return best
}
var nodes = 0
function bestMove(s, maxDepth, ms) {
    var list = moves(s), p = s.t, best = list[0]
    if (list.length === 1) return best
    deadline = Date.now() + ms; timedOut = false; nodes = 0
    for (var d = 1; d <= maxDepth; d++) {
        var bv = -1e9, bm = null
        // put previous best first
        list.sort(function (x, y) { return (y === best ? 1 : 0) - (x === best ? 1 : 0) })
        for (var i = 0; i < list.length; i++) {
            var v = search(apply(s, list[i]), d - 1, -1e9, 1e9, p, 1) + Math.random() * 2
            if (timedOut) break
            if (v > bv) { bv = v; bm = list[i] } }
        if (timedOut) break
        best = bm
        if (bv > 90000) break }
    return best
}

// ---- Hint: the move the AI would play for the side to move (you, player 0). { m: {f, to, rem}, why } ----
function hint(s) {
    var ms = moves(s); if (!ms.length) return null
    var m = bestMove(s, 5, 900), p = s.t, why
    // t: "Makes a mill and takes a piece"
    // t: "Blocks a mill the tablet was building"
    // t: "A strong point to place on"
    // t: "The best move after looking ahead"
    if (m.rem >= 0) why = "Makes a mill and takes a piece"
    else {
        var g = s.g.slice(); g[m.to] = 2 - p
        why = s.h[p] > 0 && inMill(g, m.to) ? "Blocks a mill the tablet was building" : s.h[p] > 0 ? "A strong point to place on" : "The best move after looking ahead"
    }
    return { m: m, why: why }
}
if (typeof module !== "undefined") module.exports = { newState: newState, moves: moves, apply: apply, hint: hint, inMill: inMill }
