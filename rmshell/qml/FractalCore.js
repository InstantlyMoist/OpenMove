.pragma library
// Escape-time iteration. Returns iteration count (== maxIt when inside the set).
function iter(zr, zi, cr, ci, maxIt) {
    var n = 0, a = zr, b = zi, a2 = a * a, b2 = b * b
    while (n < maxIt && a2 + b2 <= 4) { b = 2 * a * b + ci; a = a2 - b2 + cr; a2 = a * a; b2 = b * b; n++ }
    return n
}
function hex2(v) { v = Math.max(0, Math.min(255, Math.round(v))); return (v < 16 ? "0" : "") + v.toString(16) }
function rgb(r, g, b) { return "#" + hex2(r) + hex2(g) + hex2(b) }
function lerp(a, b, t) { return a + (b - a) * t }
var NAMES = ["Grey", "Fire", "Ocean", "Forest"]   // t: "Grey"  // t: "Fire"  // t: "Ocean"  // t: "Forest"
// 32-step cyclic palette for each scheme; escaped points use it, inside points are black
function palette(kind) {
    var p = []
    for (var i = 0; i < 32; i++) {
        var t = i / 31, u = Math.abs(2 * t - 1)       // ping-pong 0..1..0 to avoid hard seam
        u = 1 - u
        if (kind === 0) { var v = lerp(40, 245, u); p.push(rgb(v, v, v)) }
        else if (kind === 1) p.push(rgb(lerp(120, 255, u), lerp(20, 210, u * u), 20))
        else if (kind === 2) p.push(rgb(lerp(20, 190, u * u), lerp(60, 225, u), lerp(140, 255, u)))
        else p.push(rgb(lerp(20, 200, u * u), lerp(90, 235, u), lerp(40, 190, u * u)))
    }
    return p
}
function colour(pal, it, maxIt) { return it >= maxIt ? "#000000" : pal[it % 32] }
// Pixel -> complex plane. view = {cx, cy, span}; size = pixel count of the square canvas
function toPlane(view, px, py, size) { return [view.cx + (px / size - 0.5) * view.span, view.cy + (py / size - 0.5) * view.span] }
function zoomAt(view, px, py, size, factor) {
    var p = toPlane(view, px, py, size)
    return { cx: p[0], cy: p[1], span: view.span / factor }
}
// Compute one row as run-length segments [{x, w, c}]
function row(view, y, size, mode, jc, maxIt, pal) {
    var segs = [], last = "", st = 0
    for (var x = 0; x < size; x++) {
        var p = toPlane(view, x + 0.5, y + 0.5, size), it
        it = mode === 0 ? iter(0, 0, p[0], p[1], maxIt) : iter(p[0], p[1], jc[0], jc[1], maxIt)
        var c = colour(pal, it, maxIt)
        if (c !== last) { if (x > 0) segs.push({ x: st, w: x - st, c: last }); last = c; st = x }
    }
    segs.push({ x: st, w: size - st, c: last })
    return segs
}
