.pragma library
// Ultimate tic-tac-toe. cell index = board*9 + pos. Players 1 (X, you) and 2 (O, tablet).
var LINES = [[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]]
function newState() { var c = []; for (var i = 0; i < 81; i++) c.push(0); return { c: c, bw: [0,0,0,0,0,0,0,0,0], nx: -1, t: 1, w: 0, last: -1 } }
function copy(s) { return { c: s.c.slice(), bw: s.bw.slice(), nx: s.nx, t: s.t, w: s.w, last: s.last } }
function lineWin(a, p) { for (var i = 0; i < 8; i++) { var L = LINES[i]; if (a[L[0]] === p && a[L[1]] === p && a[L[2]] === p) return L } return null }
function boardFull(c, b) { for (var i = 0; i < 9; i++) if (!c[b * 9 + i]) return false; return true }
function legal(s) {
    var out = []
    if (s.w) return out
    if (s.nx >= 0 && s.bw[s.nx] === 0) { for (var i = 0; i < 9; i++) if (!s.c[s.nx * 9 + i]) out.push(s.nx * 9 + i); return out }
    for (var b = 0; b < 9; b++) if (s.bw[b] === 0) for (var j = 0; j < 9; j++) if (!s.c[b * 9 + j]) out.push(b * 9 + j)
    return out
}
function play(s, m) { // mutates s
    var b = Math.floor(m / 9), p = m % 9, t = s.t
    s.c[m] = t; s.last = m
    var sub = s.c.slice(b * 9, b * 9 + 9)
    if (lineWin(sub, t)) { s.bw[b] = t
        if (lineWin(s.bw, t)) s.w = t }
    else if (boardFull(s.c, b)) s.bw[b] = 3
    s.nx = s.bw[p] === 0 ? p : -1
    s.t = 3 - t
    if (!s.w) { var any = false; for (var i = 0; i < 9; i++) if (s.bw[i] === 0) { any = true; break }
        if (!any) s.w = 3 }
    return s
}
// MCTS
function rollout(s) {
    var guard = 0
    while (!s.w && guard++ < 90) {
        var l = legal(s); if (!l.length) { s.w = 3; break }
        // light heuristic: take a winning small board if available
        var pick = -1
        for (var k = 0; k < l.length && k < 40; k++) { var m = l[Math.floor(Math.random() * l.length)]
            var b = Math.floor(m / 9), sub = s.c.slice(b * 9, b * 9 + 9); sub[m % 9] = s.t
            if (lineWin(sub, s.t)) { pick = m; break } }
        if (pick < 0) pick = l[Math.floor(Math.random() * l.length)]
        play(s, pick) }
    return s.w
}
function bestMove(s0, ms) {
    var rootMoves = legal(s0)
    if (rootMoves.length === 1) return rootMoves[0]
    var root = { s: s0, par: null, mv: -1, ch: [], un: rootMoves.slice(), n: 0, w: 0 }   // w: wins for player who moved into node
    var end = Date.now() + ms, it = 0
    while (true) {
        if ((it++ & 15) === 0 && Date.now() > end) break
        var nd = root
        while (!nd.un.length && nd.ch.length && !nd.s.w) {
            var bs = -1, bn = null, ln = Math.log(nd.n + 1)
            for (var i = 0; i < nd.ch.length; i++) { var c = nd.ch[i]
                var u = c.w / c.n + 1.2 * Math.sqrt(ln / c.n); if (u > bs) { bs = u; bn = c } }
            nd = bn }
        if (nd.un.length && !nd.s.w) {
            var j = Math.floor(Math.random() * nd.un.length), mv = nd.un[j]; nd.un[j] = nd.un[nd.un.length - 1]; nd.un.pop()
            var ns = copy(nd.s); play(ns, mv)
            var ch = { s: ns, par: nd, mv: mv, ch: [], un: legal(ns), n: 0, w: 0 }
            nd.ch.push(ch); nd = ch }
        var res = rollout(copy(nd.s))
        while (nd) { nd.n++
            var mover = 3 - nd.s.t            // player who moved into nd
            if (res === mover) nd.w += 1; else if (res === 3) nd.w += 0.5
            nd = nd.par }
    }
    var best = null, bn2 = -1
    for (var q = 0; q < root.ch.length; q++) if (root.ch[q].n > bn2) { bn2 = root.ch[q].n; best = root.ch[q] }
    return best ? best.mv : rootMoves[0]
}

// ---- Hint: the move the AI would play for the side to move (you, player 1). { move, why } ----
function hint(s, ms) {
    if (s.w) return null
    var l = legal(s); if (!l.length) return null
    var m = bestMove(s, ms || 800), p = s.t, ns = copy(s)
    play(ns, m)
    var b = Math.floor(m / 9), why
    if (ns.w === p) why = "Wins the whole game"   // t: "Wins the whole game"
    else if (ns.bw[b] === p && s.bw[b] === 0) why = "Wins this small board"   // t: "Wins this small board"
    else {
        var sub = s.c.slice(b * 9, b * 9 + 9); sub[m % 9] = 3 - p
        why = lineWin(sub, 3 - p) ? "Blocks the tablet in this small board" : "The best move after a short search"   // t: "Blocks the tablet in this small board"  // t: "The best move after a short search"
    }
    return { move: m, why: why }
}
if (typeof module !== "undefined") module.exports = { newState: newState, copy: copy, play: play, legal: legal, hint: hint }
