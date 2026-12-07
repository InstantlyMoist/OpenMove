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

function classify(strokes, cell) {
    strokes = strokes.filter(function (s) { return s.length > 0 })
    if (!strokes.length) return { kind: "none" }
    var b = bbox(strokes), big = Math.max(b.w, b.h)
    if (big < 0.12 * cell) return strokes.length === 1 ? { kind: "tap" } : { kind: "none" }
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
    var r = HW.recognize(strokes, 800, true)
    if (r.ch >= "1" && r.ch <= "9" && r.ch.length === 1) return { kind: "digit", v: +r.ch }
    return { kind: "none" }
}
