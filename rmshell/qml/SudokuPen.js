.pragma library
.import "Handwriting.js" as HW
// Pen input for the Sudoku board: classify the strokes written in one cell.
// strokes: [[{x, y}, ...], ...] in pixels, cell: cell size in pixels.
// Returns { kind: "tap" | "clear" | "digit" | "none", v: 1-9 (digit only) }.

function bbox(strokes) {
    var minx = 1e9, miny = 1e9, maxx = -1e9, maxy = -1e9
    strokes.forEach(function (s) { s.forEach(function (p) {
        minx = Math.min(minx, p.x); maxx = Math.max(maxx, p.x); miny = Math.min(miny, p.y); maxy = Math.max(maxy, p.y) }) })
    return { w: maxx - minx, h: maxy - miny }
}
function pathLen(s) {
    var l = 0
    for (var i = 1; i < s.length; i++) l += Math.hypot(s[i].x - s[i - 1].x, s[i].y - s[i - 1].y)
    return l
}
// sharp (> 90 degree) direction reversals along a stroke, ignoring jitter below `step` px
function reversals(s, step) {
    var n = 0, a = s[0], dx0 = 0, dy0 = 0
    for (var i = 1; i < s.length; i++) {
        var dx = s[i].x - a.x, dy = s[i].y - a.y
        if (Math.hypot(dx, dy) < step) continue
        if ((dx0 || dy0) && dx * dx0 + dy * dy0 < 0) n++
        dx0 = dx; dy0 = dy; a = s[i]
    }
    return n
}

// Digits that can go in cell i of a board (array of 81, 0 = empty): not already in its row, column or box.
function legalDigits(board, i) {
    var r = Math.floor(i / 9), c = i % 9, used = {}, k
    for (k = 0; k < 9; k++) { used[board[r * 9 + k]] = 1; used[board[k * 9 + c]] = 1 }
    var br = r - r % 3, bc = c - c % 3
    for (var y = 0; y < 3; y++) for (var x = 0; x < 3; x++) used[board[(br + y) * 9 + bc + x]] = 1
    var out = ""
    for (k = 1; k <= 9; k++) if (!used[k]) out += k
    return out
}

// Two straight diagonal strokes that cross each other: an X, however it is written (any order, any size, overshooting).
function isX(strokes, cell) {
    if (strokes.length !== 2) return false
    var v = strokes.map(function (s) {
        var a = s[0], e = s[s.length - 1], dx = e.x - a.x, dy = e.y - a.y, L = pathLen(s), c = Math.hypot(dx, dy)
        return { x: a.x, y: a.y, dx: dx, dy: dy, c: c, ok: L > 0 && c / L > 0.7 && c > 0.3 * cell && Math.abs(dy) > 0.3 * Math.abs(dx) && Math.abs(dy) < 3.5 * Math.abs(dx) }
    })
    var p = v[0], q = v[1]
    if (!p.ok || !q.ok) return false
    var den = p.dx * q.dy - p.dy * q.dx
    if (Math.abs(den) / (p.c * q.c) < 0.3) return false                    // near parallel
    var t = ((q.x - p.x) * q.dy - (q.y - p.y) * q.dx) / den, u = ((q.x - p.x) * p.dy - (q.y - p.y) * p.dx) / den
    return t > -0.25 && t < 1.25 && u > -0.25 && u < 1.25                  // lines meet on (or just past) both strokes
}
// One long straight diagonal stroke: probably the first half of an X.
function maybeX(s, cell) {
    var a = s[0], e = s[s.length - 1], dx = e.x - a.x, dy = e.y - a.y, L = pathLen(s), c = Math.hypot(dx, dy)
    return L > 0 && c / L > 0.7 && c > 0.3 * cell && Math.abs(dy) > 0.3 * Math.abs(dx) && Math.abs(dy) < 3.5 * Math.abs(dx)
}

// opts: { allowed: "1357" } (digits legal in this cell, see legalDigits); the strongest context constraint.
function classify(strokes, cell, opts) {
    strokes = strokes.filter(function (s) { return s.length > 0 })
    if (!strokes.length) return { kind: "none" }
    var b = bbox(strokes), big = Math.max(b.w, b.h)
    if (big < 0.12 * cell) return strokes.length === 1 ? { kind: "tap" } : { kind: "none" }
    if (isX(strokes, cell)) return { kind: "clear" }
    if (strokes.length === 1) {
        var s = strokes[0], L = pathLen(s), chord = Math.hypot(s[s.length - 1].x - s[0].x, s[s.length - 1].y - s[0].y)
        // long straight stroke that is not upright: strike-through / diagonal across the cell
        if (L > 0.8 * cell && chord / L > 0.85 && Math.abs(s[s.length - 1].x - s[0].x) > 0.45 * Math.abs(s[s.length - 1].y - s[0].y))
            return { kind: "clear" }
    }
    // dense zig-zag: several sharp reversals within a long path
    var rev = 0, total = 0
    strokes.forEach(function (s2) { rev += reversals(s2, 0.08 * cell); total += pathLen(s2) })
    if (rev >= 4 && total > 3 * Math.hypot(b.w, b.h)) return { kind: "clear" }
    if (big > 1.5 * cell) return { kind: "clear" }
    var r = HW.recognize(strokes, 800, true, opts)
    if (r.ch >= "1" && r.ch <= "9" && r.ch.length === 1) return { kind: "digit", v: +r.ch }
    return { kind: "none" }
}

// How long to wait after a pen lift before classifying, in ms. 0 = now: one stroke that is confidently a digit people
// write in one go (not 4, 5 or 7, whose first stroke may be followed by another). Otherwise a short pause for a
// possible second stroke.
var SETTLE_MS = 350
var X_MS = 800
function settleDelay(strokes, cell, opts) {
    strokes = strokes.filter(function (s) { return s.length > 0 })
    if (strokes.length !== 1) return SETTLE_MS
    if (maybeX(strokes[0], cell)) return X_MS                                  // wait for the second stroke of an X
    var r = classify(strokes, cell, opts)
    if (r.kind === "clear") return 0
    if (r.kind !== "digit" || r.v === 4 || r.v === 5 || r.v === 7) return SETTLE_MS
    var h = HW.recognize(strokes, 800, true, opts)
    return h.ranked.length > 1 && h.score < 0.08 && h.ranked[1].d - h.ranked[0].d >= 0.02 ? 0 : SETTLE_MS
}

// Learn from corrections. state: null or { cell, v, t, strokes, cleared }; ev: { type: "pen" | "set", cell, v, t, strokes }
// ("set" = number / Del button, v 0 = delete). Returns { state, learn: null | { v, strokes } }: the original strokes
// belong to digit `learn.v` when, within `window` ms, the same cell is cleared and then given another digit.
function track(state, ev, window) {
    window = window || 10000
    var learn = null
    if (state && state.cell === ev.cell && ev.t - state.t <= window) {
        if (ev.v === 0) state = { cell: state.cell, v: state.v, t: state.t, strokes: state.strokes, cleared: true }
        else if (ev.v !== state.v) { learn = { v: ev.v, strokes: state.strokes }; state = null }
    } else if (state && (state.cell !== ev.cell || ev.t - state.t > window)) state = null
    if (ev.type === "pen" && ev.v > 0) state = { cell: ev.cell, v: ev.v, t: ev.t, strokes: ev.strokes, cleared: false }
    return { state: state, learn: learn }
}
