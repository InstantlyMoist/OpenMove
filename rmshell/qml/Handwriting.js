.pragma library
// Offline single-character handwriting recognition for the on-screen keyboard's "write" mode.
// A $P point-cloud recognizer (Vatavu, Anthony, Wobbrock 2012): strokes in any order and direction,
// any number of strokes per character. Templates are generated below from hand-made stroke
// definitions (unit box, height 1, y down); several per character where people write differently.
// rmshell/tools/hw_test.js measures accuracy on synthetic variations (noise, scale, rotation).

var N = 32                              // points per cloud

function arc(cx, cy, rx, ry, a0, a1) {   // degrees, screen angles (y down: +angle is clockwise)
    var n = Math.max(3, Math.ceil(Math.abs(a1 - a0) / 12)), p = []
    for (var i = 0; i <= n; i++) {
        var a = (a0 + (a1 - a0) * i / n) * Math.PI / 180
        p.push([cx + rx * Math.cos(a), cy + ry * Math.sin(a)])
    }
    return p
}
function line() { var p = []; for (var i = 0; i < arguments.length; i++) p.push(arguments[i]); return p }
function dot(x, y) { return [[x, y], [x, y + 0.04]] }

// each entry: [character, [stroke, stroke, ...]]
var DEFS = [
    ["0", [arc(.3, .5, .28, .5, -90, 270)]],
    ["1", [line([.08, .22], [.35, 0], [.35, 1])]],
    ["2", [arc(.3, .27, .27, .27, 200, 400).concat(line([.03, 1], [.6, 1]))]],
    ["3", [arc(.28, .25, .25, .25, -150, 90).concat(arc(.28, .75, .28, .25, -90, 150))]],
    ["4", [line([.45, 0], [0, .65], [.65, .65]), line([.45, .1], [.45, 1])]],
    ["4", [line([0, 0], [0, .6], [.6, .6]), line([.5, 0], [.5, 1])]],
    ["5", [line([.55, 0], [.1, 0], [.05, .45]).concat(arc(.28, .7, .3, .3, -110, 150))]],
    ["6", [line([.5, 0], [.2, .3], [.03, .65]).concat(arc(.3, .72, .27, .28, 180, 540))]],
    ["7", [line([0, 0], [.6, 0], [.2, 1])]],
    ["7", [line([0, 0], [.6, 0], [.2, 1]), line([.12, .5], [.45, .5])]],
    ["8", [arc(.3, .25, .24, .25, 90, 450).concat(arc(.3, .75, .28, .25, -90, 270))]],
    ["9", [arc(.3, .28, .27, .28, 0, 360).concat(line([.57, .28], [.5, .65], [.25, 1]))]],
    ["a", [arc(.36, .5, .34, .5, -35, 325), line([.7, 0], [.7, 1])]],
    ["b", [line([0, 0], [0, 1], [0, .6]).concat(arc(.3, .68, .3, .32, 200, 560))]],
    ["c", [arc(.45, .5, .42, .5, -40, -320)]],
    ["d", [arc(.3, .68, .3, .32, -20, 340), line([.6, 0], [.6, 1])]],
    ["e", [line([.05, .5], [.8, .5]).concat(arc(.43, .5, .38, .5, 0, -315))]],
    ["f", [arc(.45, .17, .2, .17, -30, -180).concat(line([.25, .17], [.25, 1])), line([0, .38], [.52, .38])]],
    ["g", [arc(.34, .3, .3, .3, -30, 330), line([.64, .1], [.64, .8]).concat(arc(.38, .8, .26, .2, 0, 150))]],
    ["h", [line([0, 0], [0, 1]), arc(.3, .62, .3, .28, 180, 360).concat(line([.6, .62], [.6, 1]))]],
    ["i", [line([0, .3], [0, 1]), dot(0, 0)]],
    ["j", [line([.3, .3], [.3, .9]).concat(arc(.1, .9, .2, .15, 0, 150)), dot(.3, 0)]],
    ["k", [line([0, 0], [0, 1]), line([.5, .3], [0, .7]), line([.15, .58], [.55, 1])]],
    ["l", [line([0, 0], [0, 1])]],
    ["m", [line([0, 1], [0, .38]), arc(.22, .38, .22, .28, 180, 360).concat(line([.44, .38], [.44, 1])),
           arc(.66, .38, .22, .28, 180, 360).concat(line([.88, .38], [.88, 1]))]],
    ["n", [line([0, 1], [0, .38]), arc(.28, .38, .28, .28, 180, 360).concat(line([.56, .38], [.56, 1]))]],
    ["o", [arc(.45, .5, .45, .5, -90, 270)]],
    ["p", [line([0, 0], [0, 1]), arc(.3, .3, .3, .3, -180, 180)]],
    ["q", [arc(.3, .3, .3, .3, -90, 270), line([.6, 0], [.6, 1])]],
    ["r", [line([0, 0], [0, 1]), arc(.25, .3, .25, .25, 180, 300)]],
    ["s", [arc(.3, .25, .28, .25, -30, -270).concat(arc(.3, .75, .28, .25, -90, 150))]],
    ["t", [line([.25, 0], [.25, .95]), line([0, .3], [.5, .3])]],
    ["u", [line([0, 0], [0, .6]).concat(arc(.28, .6, .28, .4, 180, 0)).concat(line([.56, .6], [.56, 0]))]],
    ["u", [line([0, 0], [0, .6]).concat(arc(.28, .6, .28, .4, 180, 0)), line([.56, 0], [.56, 1])]],
    ["v", [line([0, 0], [.28, 1], [.56, 0])]],
    ["w", [line([0, 0], [.2, 1], [.4, .3], [.6, 1], [.8, 0])]],
    ["x", [line([0, 0], [.7, 1]), line([.7, 0], [0, 1])]],
    ["y", [line([0, 0], [.3, .55]), line([.56, 0], [.15, 1])]],
    ["z", [line([0, 0], [.6, 0], [0, 1], [.6, 1])]]
]

// ── $P ──────────────────────────────────────────────────────────────────────
function dist(a, b) { var dx = a.x - b.x, dy = a.y - b.y; return Math.sqrt(dx * dx + dy * dy) }

function resample(pts, n) {
    var len = 0, i
    for (i = 1; i < pts.length; i++) if (pts[i].id === pts[i - 1].id) len += dist(pts[i - 1], pts[i])
    var I = len / (n - 1), D = 0, out = [pts[0]]
    if (I <= 0) { while (out.length < n) out.push(pts[0]); return out }
    var p = pts.slice()
    for (i = 1; i < p.length; i++) {
        if (p[i].id === p[i - 1].id) {
            var d = dist(p[i - 1], p[i])
            if (D + d >= I) {
                var q = { x: p[i - 1].x + ((I - D) / d) * (p[i].x - p[i - 1].x), y: p[i - 1].y + ((I - D) / d) * (p[i].y - p[i - 1].y), id: p[i].id }
                out.push(q); p.splice(i, 0, q); D = 0
            } else D += d
        }
    }
    while (out.length < n) out.push(p[p.length - 1])
    if (out.length > n) out.length = n
    return out
}

function normalize(pts) {                // uniform scale (keeps aspect), centroid at origin
    var minx = 1e9, miny = 1e9, maxx = -1e9, maxy = -1e9, i
    for (i = 0; i < pts.length; i++) {
        minx = Math.min(minx, pts[i].x); maxx = Math.max(maxx, pts[i].x)
        miny = Math.min(miny, pts[i].y); maxy = Math.max(maxy, pts[i].y)
    }
    var s = Math.max(maxx - minx, maxy - miny) || 1, out = [], cx = 0, cy = 0
    for (i = 0; i < pts.length; i++) out.push({ x: (pts[i].x - minx) / s, y: (pts[i].y - miny) / s, id: pts[i].id })
    for (i = 0; i < out.length; i++) { cx += out[i].x; cy += out[i].y }
    cx /= out.length; cy /= out.length
    for (i = 0; i < out.length; i++) { out[i].x -= cx; out[i].y -= cy }
    return out
}

function cloudDistance(a, b, start) {
    var n = a.length, matched = [], i, sum = 0
    for (i = 0; i < n; i++) matched.push(false)
    i = start
    do {
        var min = 1e9, idx = -1
        for (var j = 0; j < n; j++) if (!matched[j]) {
            var d = dist(a[i], b[j])
            if (d < min) { min = d; idx = j }
        }
        matched[idx] = true
        sum += (1 - ((i - start + n) % n) / n) * min
        i = (i + 1) % n
    } while (i !== start)
    return sum
}

function cloudMatch(a, b) {
    var n = a.length, step = Math.floor(Math.pow(n, 0.5)), min = 1e9
    for (var i = 0; i < n; i += step)
        min = Math.min(min, cloudDistance(a, b, i), cloudDistance(b, a, i))
    return min
}

function toCloud(strokes) {              // strokes: [[{x,y}, ...], ...] → normalised cloud
    var pts = []
    for (var s = 0; s < strokes.length; s++)
        for (var i = 0; i < strokes[s].length; i++) pts.push({ x: strokes[s][i].x, y: strokes[s][i].y, id: s })
    return normalize(resample(pts, N))
}

var TEMPLATES = (function () {
    var t = []
    for (var i = 0; i < DEFS.length; i++) {
        var strokes = DEFS[i][1].map(function (st) { return st.map(function (p) { return { x: p[0], y: p[1] } }) })
        t.push({ ch: DEFS[i][0], cloud: toCloud(strokes) })
    }
    return t
})()

// Recognise one character. strokes: [[{x,y}...]...] in pad pixels; digits: true = only 0-9, false = only a-z
// (the pad has a letters/digits switch, which removes the o/0, z/2, l/1 style ambiguities).
// Returns { ch, score, ranked }.
// Special results: " " (long swipe right), "\b" (long swipe left), "." (a tap), "" (nothing / unsure).
function recognize(strokes, padW, digits) {
    strokes = strokes.filter(function (s) { return s.length > 0 })
    if (!strokes.length) return { ch: "", score: 1e9, ranked: [] }
    var minx = 1e9, miny = 1e9, maxx = -1e9, maxy = -1e9
    strokes.forEach(function (s) { s.forEach(function (p) {
        minx = Math.min(minx, p.x); maxx = Math.max(maxx, p.x); miny = Math.min(miny, p.y); maxy = Math.max(maxy, p.y) }) })
    var w = maxx - minx, h = maxy - miny, size = padW || 800
    if (strokes.length === 1 && w > 0.4 * size && h < 0.25 * w) {        // swipe: space / backspace
        var s0 = strokes[0]
        return { ch: s0[s0.length - 1].x > s0[0].x ? " " : "\b", score: 0, ranked: [] }
    }
    if (Math.max(w, h) < 0.03 * size) return { ch: ".", score: 0, ranked: [] }
    var cloud = toCloud(strokes), best = {}, i
    for (i = 0; i < TEMPLATES.length; i++) {
        if ((TEMPLATES[i].ch >= "0" && TEMPLATES[i].ch <= "9") !== !!digits) continue
        var d = cloudMatch(cloud, TEMPLATES[i].cloud)
        if (best[TEMPLATES[i].ch] === undefined || d < best[TEMPLATES[i].ch]) best[TEMPLATES[i].ch] = d
    }
    var ranked = Object.keys(best).map(function (c) { return { ch: c, d: best[c] } }).sort(function (a, b) { return a.d - b.d })
    return { ch: ranked[0].d < 6 ? ranked[0].ch : "", score: ranked[0].d, ranked: ranked.slice(0, 3) }
}

if (typeof module !== "undefined") module.exports = { recognize: recognize, DEFS: DEFS, TEMPLATES: TEMPLATES, resample: resample, normalize: normalize }
