.pragma library
// Hints for the board games whose rules live inside their QML pages (Noughts & Crosses, Four in a Row, Gomoku,
// Reversi, Dots & Boxes, Sea Battle). Each function takes the game's plain state, plays the move the game's own AI
// would play for the human side (same evaluation, sides swapped) and returns { ..., why } where `why` is one short
// plain-English reason. Pure: no Qt, no side effects on the caller's arrays.

// ---------- Noughts & Crosses: you are X, the tablet is O ----------
var TL = [[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]]
function tttWin(g) { for (var i = 0; i < 8; i++) { var l = TL[i]; if (g[l[0]] && g[l[0]] === g[l[1]] && g[l[1]] === g[l[2]]) return g[l[0]] } return g.indexOf("") < 0 ? "draw" : "" }
var tttMemo = {}
function tttMini(g, xTurn) {                  // +1 X wins, -1 O wins, 0 draw (memoised: 5478 positions in all)
    var key = g.join(".") + (xTurn ? "x" : "o"), hit = tttMemo[key]
    if (hit !== undefined) return hit
    var w = tttWin(g), best
    if (w === "X") best = 1; else if (w === "O") best = -1; else if (w === "draw") best = 0
    else {
        best = xTurn ? -2 : 2
        for (var i = 0; i < 9; i++) if (!g[i]) { g[i] = xTurn ? "X" : "O"; var v = tttMini(g, !xTurn); g[i] = ""; if (xTurn ? v > best : v < best) best = v }
    }
    tttMemo[key] = best
    return best
}
function tttHint(g0) {
    var g = g0.slice(), order = [4, 0, 2, 6, 8, 1, 3, 5, 7], best = -1, bv = -2, i, k
    for (k = 0; k < 9; k++) { i = order[k]; if (g[i]) continue
        g[i] = "X"; var v = tttMini(g, false); g[i] = ""
        if (v > bv) { bv = v; best = i } }
    if (best < 0) return null
    var why = "The strongest square"
    g[best] = "X"; if (tttWin(g) === "X") why = "Completes three in a row"
    else { g[best] = "O"; if (tttWin(g) === "O") why = "Blocks the tablet's three in a row"
           else if (bv === 1) why = "Forces a win"
           else if (best === 4) why = "The centre is the strongest square" }
    return { cell: best, why: why }
}

// ---------- Four in a Row: you are 1, the tablet is 2; 6 rows by 7 columns, index r * 7 + c ----------
var C4R = 6, C4C = 7, C4ORDER = [3, 2, 4, 1, 5, 0, 6]
function c4Drop(b, c, p) { for (var r = C4R - 1; r >= 0; r--) if (!b[r * C4C + c]) { b[r * C4C + c] = p; return r } return -1 }
function c4Check(b) {
    var dirs = [[0, 1], [1, 0], [1, 1], [1, -1]]
    for (var r = 0; r < C4R; r++) for (var c = 0; c < C4C; c++) { var p = b[r * C4C + c]; if (!p) continue
        for (var d = 0; d < 4; d++) { var cells = [r * C4C + c], ok = true
            for (var k = 1; k < 4; k++) { var rr = r + dirs[d][0] * k, cc = c + dirs[d][1] * k
                if (rr < 0 || rr >= C4R || cc < 0 || cc >= C4C || b[rr * C4C + cc] !== p) { ok = false; break } cells.push(rr * C4C + cc) }
            if (ok) return { p: p, cells: cells } } }
    return b.indexOf(0) < 0 ? { p: 3, cells: [] } : null
}
function c4Heur(b, me) {                      // windows of four, from `me`'s view
    var s = 0, dirs = [[0, 1], [1, 0], [1, 1], [1, -1]], op = 3 - me
    for (var r = 0; r < C4R; r++) for (var c = 0; c < C4C; c++) for (var d = 0; d < 4; d++) {
        var m = 0, o = 0, ok = true
        for (var k = 0; k < 4; k++) { var rr = r + dirs[d][0] * k, cc = c + dirs[d][1] * k
            if (rr < 0 || rr >= C4R || cc < 0 || cc >= C4C) { ok = false; break } var v = b[rr * C4C + cc]; if (v === me) m++; else if (v === op) o++ }
        if (!ok || (m && o)) continue
        s += [0, 1, 6, 40][m] || 0; s -= [0, 1, 7, 60][o] || 0
    }
    for (var r2 = 0; r2 < C4R; r2++) s += b[r2 * C4C + 3] === me ? 3 : b[r2 * C4C + 3] === op ? -3 : 0
    return s
}
function c4Search(b, d, a, be, max, me) {
    var w = c4Check(b); if (w) return w.p === me ? 100000 + d : w.p === 3 ? 0 : -100000 - d
    if (d === 0) return c4Heur(b, me)
    for (var i = 0; i < 7; i++) { var c = C4ORDER[i]; if (b[c]) continue
        var r = c4Drop(b, c, max ? me : 3 - me), v = c4Search(b, d - 1, a, be, !max, me); b[r * C4C + c] = 0
        if (max) { if (v > a) a = v } else { if (v < be) be = v }
        if (a >= be) break }
    return max ? a : be
}
function c4Hint(g, depth) {
    var b = g.slice(), best = -1, bv = -1e9
    for (var i = 0; i < 7; i++) { var c = C4ORDER[i]; if (b[c]) continue
        var r = c4Drop(b, c, 1), v = c4Search(b, (depth || 5) - 1, -1e9, 1e9, false, 1); b[r * C4C + c] = 0
        if (v > bv) { bv = v; best = c } }
    if (best < 0) return null
    var why = "The best column after looking ahead"
    var t = g.slice(); c4Drop(t, best, 1); var w = c4Check(t)
    if (w && w.p === 1) why = "Wins with four in a row"
    else { t = g.slice(); c4Drop(t, best, 2); w = c4Check(t); if (w && w.p === 2) why = "Blocks four in a row"
           else if (bv >= 90000) why = "Sets up a forced win"
           else if (best === 3) why = "The middle column gives the most options" }
    return { col: best, why: why }
}

// ---------- Gomoku: 15x15, you are 1 (black), the tablet is 2 ----------
var GN = 15
function gmAt(b, r, c) { return r < 0 || r >= GN || c < 0 || c >= GN ? -1 : b[r * GN + c] }
// What a stone of p at empty cell i would be worth: { score, run (longest line through it), open (that line has a free end) }
function gmLine(b, i, p) {
    var r = Math.floor(i / GN), c = i % GN, dirs = [[0, 1], [1, 0], [1, 1], [1, -1]], total = 0, run = 0, open = 0
    for (var d = 0; d < 4; d++) { var cnt = 1, op = 0
        for (var s = -1; s <= 1; s += 2) { var k = 1; while (gmAt(b, r + dirs[d][0] * k * s, c + dirs[d][1] * k * s) === p) { cnt++; k++ }
            if (gmAt(b, r + dirs[d][0] * k * s, c + dirs[d][1] * k * s) === 0) op++ }
        total += cnt >= 5 ? 1000000 : op === 0 ? 0 : [0, 1, 10, 100, 2000][cnt] * (op === 2 ? 10 : 1)
        if (cnt > run || (cnt === run && op > open)) { run = cnt; open = op } }
    return { score: total, run: run, open: open }
}
function gmHint(b) {
    var best = -1, bv = -1, any = false
    for (var i = 0; i < GN * GN; i++) { if (b[i]) { any = true; continue } }
    if (!any) return { cell: Math.floor(GN * GN / 2), why: "Start in the centre" }
    for (i = 0; i < GN * GN; i++) { if (b[i]) continue
        var r = Math.floor(i / GN), c = i % GN, near = false
        for (var dr = -2; dr <= 2 && !near; dr++) for (var dc = -2; dc <= 2; dc++) if (gmAt(b, r + dr, c + dc) > 0) { near = true; break }
        if (!near) continue
        var v = gmLine(b, i, 1).score * 1.1 + gmLine(b, i, 2).score
        if (v > bv) { bv = v; best = i } }
    if (best < 0) return null
    var me = gmLine(b, best, 1), op = gmLine(b, best, 2), why
    if (me.run >= 5) why = "Wins with five in a row"
    else if (op.run >= 5) why = "Blocks five in a row"
    else if (me.run === 4) why = "Makes four in a row"
    else if (op.run === 4) why = "Blocks four in a row"
    else if (me.run === 3 && me.open === 2) why = "Builds an open three"
    else if (op.run === 3) why = "Blocks three in a row"
    else why = "A strong point next to the stones"
    return { cell: best, why: why }
}

// ---------- Reversi: you are 1 (black), the tablet is 2 ----------
var RW = [100, -20, 10, 5, 5, 10, -20, 100, -20, -50, -2, -2, -2, -2, -50, -20, 10, -2, 1, 1, 1, 1, -2, 10, 5, -2, 1, 0, 0, 1, -2, 5,
          5, -2, 1, 0, 0, 1, -2, 5, 10, -2, 1, 1, 1, 1, -2, 10, -20, -50, -2, -2, -2, -2, -50, -20, 100, -20, 10, 5, 5, 10, -20, 100]
function rvFlips(g, i, p) {
    if (g[i]) return []
    var out = [], r = Math.floor(i / 8), c = i % 8, o = 3 - p
    for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) { if (!dr && !dc) continue
        var line = [], rr = r + dr, cc = c + dc
        while (rr >= 0 && rr < 8 && cc >= 0 && cc < 8 && g[rr * 8 + cc] === o) { line.push(rr * 8 + cc); rr += dr; cc += dc }
        if (line.length && rr >= 0 && rr < 8 && cc >= 0 && cc < 8 && g[rr * 8 + cc] === p) out = out.concat(line) }
    return out
}
function rvMoves(g, p) { var m = []; for (var i = 0; i < 64; i++) if (rvFlips(g, i, p).length) m.push(i); return m }
function rvApply(g, i, p) { var n = g.slice(), f = rvFlips(g, i, p); n[i] = p; f.forEach(function(k) { n[k] = p }); return n }
function rvScore(g) { var s = 0; for (var i = 0; i < 64; i++) s += g[i] === 2 ? RW[i] : g[i] === 1 ? -RW[i] : 0; return s + 4 * (rvMoves(g, 2).length - rvMoves(g, 1).length) }
function rvMini(g, d, a, be, p) {              // positive = good for the tablet (2)
    var ms = rvMoves(g, p); if (d === 0 || (!ms.length && !rvMoves(g, 3 - p).length)) return rvScore(g)
    if (!ms.length) return rvMini(g, d - 1, a, be, 3 - p)
    for (var k = 0; k < ms.length; k++) { var v = rvMini(rvApply(g, ms[k], p), d - 1, a, be, 3 - p)
        if (p === 2) a = Math.max(a, v); else be = Math.min(be, v); if (a >= be) break }
    return p === 2 ? a : be
}
function rvHint(g) {
    var ms = rvMoves(g, 1), best = -1, bv = 1e9
    for (var k = 0; k < ms.length; k++) { var v = rvMini(rvApply(g, ms[k], 1), 3, -1e9, 1e9, 2); if (v < bv) { bv = v; best = ms[k] } }
    if (best < 0) return null
    var n = rvFlips(g, best, 1).length
    var why = [0, 7, 56, 63].indexOf(best) >= 0 ? "Takes a corner" : "Flips " + n + " disc" + (n === 1 ? "" : "s") + " and keeps your position safe"
    return { cell: best, why: why }
}

// ---------- Dots & Boxes: k boxes a side; H = (k+1)*k horizontal edges, V = k*(k+1) vertical edges (0 = free) ----------
function dbSides(k, H, V, bi) { var r = Math.floor(bi / k), c = bi % k; return (H[r * k + c] ? 1 : 0) + (H[(r + 1) * k + c] ? 1 : 0) + (V[r * (k + 1) + c] ? 1 : 0) + (V[r * (k + 1) + c + 1] ? 1 : 0) }
function dbBoxesOf(k, kind, i) { var out = []
    if (kind === "h") { var r = Math.floor(i / k), c = i % k; if (r > 0) out.push((r - 1) * k + c); if (r < k) out.push(r * k + c) }
    else { var r2 = Math.floor(i / (k + 1)), c2 = i % (k + 1); if (c2 > 0) out.push(r2 * k + c2 - 1); if (c2 < k) out.push(r2 * k + c2) }
    return out }
function dbGives(k, h, v, kind, i) {            // boxes the opponent could then chain-capture
    var H = h.slice(), V = v.slice(); if (kind === "h") H[i] = 1; else V[i] = 1
    var total = 0, changed = true
    while (changed) { changed = false
        for (var bi = 0; bi < k * k; bi++) if (dbSides(k, H, V, bi) === 3) {
            var r = Math.floor(bi / k), c = bi % k
            if (!H[r * k + c]) H[r * k + c] = 1; else if (!H[(r + 1) * k + c]) H[(r + 1) * k + c] = 1; else if (!V[r * (k + 1) + c]) V[r * (k + 1) + c] = 1; else V[r * (k + 1) + c + 1] = 1
            total++; changed = true } }
    return total
}
function dbHint(k, h, v) {
    var e = [], i
    for (i = 0; i < h.length; i++) if (!h[i]) e.push(["h", i])
    for (i = 0; i < v.length; i++) if (!v[i]) e.push(["v", i])
    if (!e.length) return null
    var take = e.filter(function(x) { return dbBoxesOf(k, x[0], x[1]).some(function(bi) { return dbSides(k, h, v, bi) === 3 }) })
    if (take.length) return { kind: take[0][0], i: take[0][1], why: "Completes a box, and you go again" }
    var safe = e.filter(function(x) { return !dbBoxesOf(k, x[0], x[1]).some(function(bi) { return dbSides(k, h, v, bi) === 2 }) })
    if (safe.length) return { kind: safe[0][0], i: safe[0][1], why: "A safe line: it gives no box away" }
    var bv = 1e9, pick = e[0]
    e.forEach(function(x) { var g = dbGives(k, h, v, x[0], x[1]); if (g < bv) { bv = g; pick = x } })
    return { kind: pick[0], i: pick[1], why: "Gives away the fewest boxes (" + bv + ")" }
}

// ---------- Sea Battle: where is an enemy ship most likely to be? ----------
// shots: 100 cells, 0 untouched / 1 miss / 2 hit. resolved[i] true for hits that belong to an already sunk ship.
// remaining: lengths of the enemy ships still afloat. Ships never touch, not even diagonally.
function seaHint(shots, resolved, remaining) {
    var N = 10, dens = [], active = [], i, r, c
    for (i = 0; i < 100; i++) { dens.push(0); if (shots[i] === 2 && !resolved[i]) active.push(i) }
    function blocked(x) {
        if (shots[x] === 1 || resolved[x]) return true
        var rr = Math.floor(x / N), cc = x % N
        for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) {
            var nr = rr + dr, nc = cc + dc
            if (nr >= 0 && nr < N && nc >= 0 && nc < N && resolved[nr * N + nc]) return true }
        return false
    }
    function sweep(onlyHits) {
        var any = false
        for (var s = 0; s < remaining.length; s++) { var L = remaining[s]
            for (var hor = 0; hor < 2; hor++) for (r = 0; r < N; r++) for (c = 0; c < N; c++) {
                if (hor ? c + L > N : r + L > N) continue
                var cells = [], ok = true, cover = 0
                for (var k = 0; k < L; k++) { var x = hor ? r * N + c + k : (r + k) * N + c
                    if (blocked(x)) { ok = false; break } cells.push(x); if (shots[x] === 2) cover++ }
                if (!ok || (onlyHits && !cover)) continue
                var w = onlyHits ? cover * cover : 1
                for (k = 0; k < L; k++) if (!shots[cells[k]]) { dens[cells[k]] += w; any = true } } }
        return any
    }
    var hunting = active.length > 0
    if (!(hunting && sweep(true))) { hunting = false; for (i = 0; i < 100; i++) dens[i] = 0; sweep(false) }
    var best = -1, bv = 0
    for (i = 0; i < 100; i++) if (!shots[i] && dens[i] > bv) { bv = dens[i]; best = i }
    if (best < 0) { for (i = 0; i < 100; i++) if (!shots[i]) { best = i; break } if (best < 0) return null }
    return { cell: best, why: hunting ? "Next to a hit: a ship runs through here" : "The most likely spot for a ship" }
}

if (typeof module !== "undefined") module.exports = { tttHint: tttHint, c4Hint: c4Hint, c4Check: c4Check, c4Drop: c4Drop, gmHint: gmHint, rvHint: rvHint, rvMoves: rvMoves,
    dbHint: dbHint, seaHint: seaHint }
