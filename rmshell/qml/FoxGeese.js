.pragma library
// Fox and Geese on the 33-point cross board (7x7 grid, corners cut). Orthogonal moves only.
// Geese move one step forward (up) or sideways; the fox moves one step any way, or jumps (chains allowed).
// State: { g: [49 of 0/1], f: foxIndex, n: geeseCount }
var MINGEESE = 8          // geese win by trapping the fox; the fox wins once fewer than 8 geese remain
function valid(r, c) { return r >= 0 && r < 7 && c >= 0 && c < 7 && ((r >= 2 && r <= 4) || (c >= 2 && c <= 4)) }
var PTS = []
for (var i0 = 0; i0 < 49; i0++) if (valid(Math.floor(i0 / 7), i0 % 7)) PTS.push(i0)
function start() {
    var g = []
    for (var i = 0; i < 49; i++) g.push(0)
    for (var c = 0; c < 7; c++) g[4 * 7 + c] = 1
    for (c = 2; c <= 4; c++) { g[5 * 7 + c] = 1; g[6 * 7 + c] = 1 }
    return { g: g, f: 2 * 7 + 3, n: 13 }
}
var D = [[-1, 0], [1, 0], [0, -1], [0, 1]]
function foxMoves(S) {
    var out = [], fr = Math.floor(S.f / 7), fc = S.f % 7, k
    for (k = 0; k < 4; k++) {
        var r = fr + D[k][0], c = fc + D[k][1]
        if (valid(r, c) && !S.g[r * 7 + c]) out.push({ to: r * 7 + c, caps: [] })
    }
    var gone = {}
    function jump(r, c, caps) {
        for (var k = 0; k < 4; k++) {
            var r1 = r + D[k][0], c1 = c + D[k][1], r2 = r1 + D[k][0], c2 = c1 + D[k][1]
            if (!valid(r2, c2)) continue
            var m = r1 * 7 + c1
            if (S.g[m] && !gone[m] && (!S.g[r2 * 7 + c2] || gone[r2 * 7 + c2]) ) {
                gone[m] = 1
                var nc = caps.concat([m])
                out.push({ to: r2 * 7 + c2, caps: nc })
                jump(r2, c2, nc)
                delete gone[m]
            }
        }
    }
    jump(fr, fc, [])
    return out
}
function gooseMoves(S) {
    var out = []
    for (var i = 0; i < 49; i++) {
        if (!S.g[i]) continue
        var r = Math.floor(i / 7), c = i % 7
        var t = [[r - 1, c], [r, c - 1], [r, c + 1]]
        for (var k = 0; k < 3; k++) {
            var rr = t[k][0], cc = t[k][1]
            if (valid(rr, cc) && !S.g[rr * 7 + cc] && rr * 7 + cc !== S.f) out.push({ from: i, to: rr * 7 + cc })
        }
    }
    return out
}
function applyFox(S, m) {
    var g = S.g.slice()
    for (var i = 0; i < m.caps.length; i++) g[m.caps[i]] = 0
    return { g: g, f: m.to, n: S.n - m.caps.length }
}
function applyGoose(S, m) { var g = S.g.slice(); g[m.from] = 0; g[m.to] = 1; return { g: g, f: S.f, n: S.n } }
// 0 = going on, 1 = geese win (fox trapped on fox's turn), 2 = fox wins
function status(S, foxToMove) {
    if (S.n < MINGEESE) return 2
    if (foxToMove) { if (foxMoves(S).length === 0) return 1 }
    else if (gooseMoves(S).length === 0) return 2
    return 0
}
// number of points the fox can reach by plain steps
function region(S) {
    var seen = {}, st = [S.f], cnt = 0
    seen[S.f] = 1
    while (st.length) {
        var p = st.pop(), r = Math.floor(p / 7), c = p % 7; cnt++
        for (var k = 0; k < 4; k++) { var rr = r + D[k][0], cc = c + D[k][1], q = rr * 7 + cc; if (valid(rr, cc) && !S.g[q] && !seen[q]) { seen[q] = 1; st.push(q) } }
    }
    return cnt
}
// evaluation from the geese's point of view
function evalS(S, foxToMove) {
    var fm = foxMoves(S), hang = 0, mx = 0
    for (var i = 0; i < fm.length; i++) if (fm[i].caps.length > mx) mx = fm[i].caps.length
    var adv = 0, tot = 0
    for (i = 0; i < 49; i++) if (S.g[i]) { adv += 6 - Math.floor(i / 7); var r = Math.floor(i / 7), c = i % 7
        // goose next to fox-free back gaps are weak; reward geese protected from behind
        if (valid(r + 1, c) && !S.g[(r + 1) * 7 + c] && valid(r - 1, c)) tot += 1 }
    var v = 400 * S.n - 6 * region(S) + 3 * adv - 8 * tot - 90 * mx * (foxToMove ? 1 : 0.4) - 4 * fm.length
    // fox far forward (small row) is good for geese
    v += 3 * Math.floor(S.f / 7)
    return v
}
function search(S, foxToMove, depth, alpha, beta, dl) {
    var st = status(S, foxToMove)
    if (st === 1) return 100000 + depth
    if (st === 2) return -100000 - depth
    if (depth === 0) return evalS(S, foxToMove)
    var ms = foxToMove ? foxMoves(S) : gooseMoves(S), best, v, i
    if (foxToMove) {
        ms.sort(function (a, b) { return b.caps.length - a.caps.length })
        best = 1e9
        for (i = 0; i < ms.length; i++) {
            v = search(applyFox(S, ms[i]), false, depth - 1, alpha, beta, dl)
            if (v < best) best = v
            if (best < beta) beta = best
            if (beta <= alpha) break
            if (dl.over) break
        }
    } else {
        best = -1e9
        ms.sort(function (a, b) { return (Math.floor(a.to / 7) - Math.floor(b.to / 7)) })
        for (i = 0; i < ms.length; i++) {
            v = search(applyGoose(S, ms[i]), true, depth - 1, alpha, beta, dl)
            if (v > best) best = v
            if (best > alpha) alpha = best
            if (beta <= alpha) break
            if (dl.over) break
        }
    }
    if (Date.now() > dl.t) dl.over = true
    return best
}
// returns a move (fox: {to,caps}, geese: {from,to}) or null
function aiMove(S, asFox, ms, maxDepth) {
    var dl = { t: Date.now() + ms, over: false }
    var moves = asFox ? foxMoves(S) : gooseMoves(S)
    if (!moves.length) return null
    var best = moves[0], bestV = null
    for (var d = 1; d <= (maxDepth || 8); d++) {
        var cur = null, curV = asFox ? 1e9 : -1e9, done = true
        var ord = moves.slice()
        if (bestV !== null) { ord.splice(ord.indexOf(best), 1); ord.unshift(best) }
        for (var i = 0; i < ord.length; i++) {
            var N2 = asFox ? applyFox(S, ord[i]) : applyGoose(S, ord[i])
            var v = search(N2, !asFox, d - 1, -1e9, 1e9, dl) + Math.random() * 0.01
            if (dl.over && i > 0) { done = false; break }
            if (asFox ? v < curV : v > curV) { curV = v; cur = ord[i] }
        }
        if (cur && (done || bestV === null)) { best = cur; bestV = curV }
        if (!done || Date.now() > dl.t) break
        if (Math.abs(curV) > 90000) break
    }
    return best
}

// ---- Hint: what the AI would play for the human's side ----
// asFox true: { m: {to, caps}, why }; false: { m: {from, to}, why }. null when there is no move.
function hint(S, asFox) {
    var m = aiMove(S, asFox, 500, 6); if (!m) return null
    // t: "Captures %1 goose"  // t: "Captures %1 geese"  // t: "The fox's best step"
    // t: "Traps the fox"  // t: "Closes in and leaves no goose open to capture"  // t: "Keeps the line together"
    var why
    if (asFox) why = m.caps.length ? "Captures " + m.caps.length + (m.caps.length === 1 ? " goose" : " geese") : "The fox's best step"
    else {
        var after = applyGoose(S, m), fm = foxMoves(after), mx = 0
        for (var i = 0; i < fm.length; i++) if (fm[i].caps.length > mx) mx = fm[i].caps.length
        why = status(after, true) === 1 ? "Traps the fox" : mx === 0 ? "Closes in and leaves no goose open to capture" : "Keeps the line together"
    }
    return { m: m, why: why }
}
if (typeof module !== "undefined") module.exports = { start: start, foxMoves: foxMoves, gooseMoves: gooseMoves, applyFox: applyFox, applyGoose: applyGoose, status: status, hint: hint }
