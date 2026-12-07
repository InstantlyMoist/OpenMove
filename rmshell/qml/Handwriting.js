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
    ["1", [line([.3, 0], [.3, 1])]],
    ["1", [line([.12, .28], [.38, 0], [.38, 1]), line([.05, 1], [.7, 1])]],
    ["3", [line([0, 0], [.6, 0], [.25, .42]).concat(arc(.28, .72, .3, .28, -100, 150))]],
    ["4", [line([.5, 0], [.02, .68], [.72, .68]), line([.52, .15], [.52, 1])]],
    ["5", [line([.12, 0], [.06, .45]).concat(arc(.28, .7, .3, .3, -110, 150)), line([.1, 0], [.58, 0])]],
    ["8", [line([.5, .08], [.1, .4], [.5, .65], [.32, 1], [.06, .72], [.5, .35], [.3, 0], [.1, .15])]],
    ["9", [arc(.3, .28, .27, .28, 0, 360), line([.57, .28], [.57, 1])]],
    ["9", [arc(.3, .28, .27, .28, 10, 370).concat(line([.57, .3], [.55, .62], [.4, 1]))]],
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

// ── geometry helpers ────────────────────────────────────────────────────────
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

// Clean raw pen strokes (10 ms samples: duplicates when slow, jitter, hooks): drop points closer than `eps` to the
// previous one, then smooth lightly (endpoints stay put). Strokes are arrays of {x, y}.
function cleanStrokes(strokes, eps) {
    var out = []
    for (var s = 0; s < strokes.length; s++) {
        var st = strokes[s], k = [st[0]], i
        for (i = 1; i < st.length; i++) if (dist(st[i], k[k.length - 1]) >= eps) k.push(st[i])
        if (k.length > 2 && dist(k[k.length - 1], st[st.length - 1]) > 0) k.push(st[st.length - 1])
        if (eps > 0) {                  // fill long gaps first so smoothing doesn't cut corners of sparse input
            var f = [k[0]]
            for (i = 1; i < k.length; i++) {
                var gap = dist(k[i - 1], k[i]), parts = Math.ceil(gap / (eps * 3))
                for (var u = 1; u < parts; u++) f.push({ x: k[i - 1].x + (k[i].x - k[i - 1].x) * u / parts, y: k[i - 1].y + (k[i].y - k[i - 1].y) * u / parts })
                f.push(k[i])
            }
            k = f
        }
        for (var pass = 0; pass < 2 && k.length > 3; pass++) {
            var m = [k[0]]
            for (i = 1; i < k.length - 1; i++)
                m.push({ x: (k[i - 1].x + 2 * k[i].x + k[i + 1].x) / 4, y: (k[i - 1].y + 2 * k[i].y + k[i + 1].y) / 4 })
            m.push(k[k.length - 1]); k = m
        }
        out.push(k)
    }
    return out
}

// Same preparation for queries and learned samples: drop stray ticks (digits have no dots), de-jitter.
function prepare(strokes, digits) {
    var q = strokes, diag = bboxDiag(q)
    if (digits) {
        var keep = q.filter(function (s) { return bboxDiag([s]) >= 0.12 * diag })
        if (keep.length && keep.length < q.length) q = keep
    }
    return cleanStrokes(q, 0.01 * bboxDiag(q))
}

function toCloud(strokes) {            // strokes: [[{x,y}, ...], ...] → normalised cloud
    var pts = []
    for (var s = 0; s < strokes.length; s++)
        for (var i = 0; i < strokes[s].length; i++) pts.push({ x: strokes[s][i].x, y: strokes[s][i].y, id: s })
    return normalize(resample(pts, N))
}

// ── distance-transform second opinion ───────────────────────────────────────
// Every template carries a G×G grid over [-R, R]² holding the distance to its nearest point (two-pass chamfer).
// A query is scored by looking up its points in the template's grid and the template's points in the query's grid.
var G = 40, R = 0.8, CELL = 2 * R / G

function distGrid(cloud) {
    var d = new Array(G * G), i, x, y, big = 1e3
    for (i = 0; i < G * G; i++) d[i] = big
    // seed from densified polyline so gaps between the 32 points don't read as empty
    for (i = 0; i < cloud.length; i++) {
        var a = cloud[i], b = cloud[i + 1]
        var steps = b && b.id === a.id ? Math.max(1, Math.ceil(dist(a, b) / (CELL * 0.5))) : 1
        for (var k = 0; k < steps; k++) {
            var px = a.x + (b && b.id === a.id ? (b.x - a.x) * k / steps : 0), py = a.y + (b && b.id === a.id ? (b.y - a.y) * k / steps : 0)
            var gx = Math.round((px + R) / CELL - 0.5), gy = Math.round((py + R) / CELL - 0.5)
            if (gx >= 0 && gy >= 0 && gx < G && gy < G) d[gy * G + gx] = 0
        }
    }
    for (y = 0; y < G; y++) for (x = 0; x < G; x++) {
        var v = d[y * G + x]
        if (x > 0) v = Math.min(v, d[y * G + x - 1] + 1)
        if (y > 0) { v = Math.min(v, d[(y - 1) * G + x] + 1); if (x > 0) v = Math.min(v, d[(y - 1) * G + x - 1] + 1.414); if (x < G - 1) v = Math.min(v, d[(y - 1) * G + x + 1] + 1.414) }
        d[y * G + x] = v
    }
    for (y = G - 1; y >= 0; y--) for (x = G - 1; x >= 0; x--) {
        var w = d[y * G + x]
        if (x < G - 1) w = Math.min(w, d[y * G + x + 1] + 1)
        if (y < G - 1) { w = Math.min(w, d[(y + 1) * G + x] + 1); if (x < G - 1) w = Math.min(w, d[(y + 1) * G + x + 1] + 1.414); if (x > 0) w = Math.min(w, d[(y + 1) * G + x - 1] + 1.414) }
        d[y * G + x] = w
    }
    return d
}
// mean distance (in character-size units) of `cloud` points to the shape stored in grid `g`
function gridMean(g, cloud) {
    var sum = 0
    for (var i = 0; i < cloud.length; i++) {
        var gx = Math.floor((cloud[i].x + R) / CELL), gy = Math.floor((cloud[i].y + R) / CELL)
        if (gx < 0) gx = 0; else if (gx >= G) gx = G - 1
        if (gy < 0) gy = 0; else if (gy >= G) gy = G - 1
        sum += g[gy * G + gx]
    }
    return sum * CELL / cloud.length
}
function aspect(strokes) {              // width / height of the bounding box, clamped
    var minx = 1e9, miny = 1e9, maxx = -1e9, maxy = -1e9
    for (var s = 0; s < strokes.length; s++) for (var i = 0; i < strokes[s].length; i++) {
        var p = strokes[s][i]; minx = Math.min(minx, p.x); maxx = Math.max(maxx, p.x); miny = Math.min(miny, p.y); maxy = Math.max(maxy, p.y) }
    return Math.max(0.12, Math.min(3, (maxx - minx + 1e-6) / (maxy - miny + 1e-6)))
}
function cloudAspect(c) {
    var minx = 1e9, miny = 1e9, maxx = -1e9, maxy = -1e9
    for (var i = 0; i < c.length; i++) { minx = Math.min(minx, c[i].x); maxx = Math.max(maxx, c[i].x); miny = Math.min(miny, c[i].y); maxy = Math.max(maxy, c[i].y) }
    return Math.max(0.12, Math.min(3, (maxx - minx + 1e-6) / (maxy - miny + 1e-6)))
}

function makeTemplate(ch, cloud, personal) {
    return { ch: ch, cloud: cloud, grid: distGrid(cloud), ar: cloudAspect(cloud), personal: !!personal }
}

var TEMPLATES = (function () {
    var t = []
    for (var i = 0; i < DEFS.length; i++) {
        var strokes = DEFS[i][1].map(function (st) { return st.map(function (p) { return { x: p[0], y: p[1] } }) })
        t.push(makeTemplate(DEFS[i][0], toCloud(strokes), false))
    }
    return t
})()

// ── personal templates ──────────────────────────────────────────────────────
// Samples of the user's own handwriting, kept per character (newest PERSONAL_CAP) and stored in sys data "handwriting"
// as JSON { "7": [[x0, y0, x1, y1, ...], ...] } (normalised 32-point clouds, 3 decimals; stroke breaks are not kept
// because $P and the distance grid ignore them).
var PERSONAL_CAP = 10
var PERSONAL_WEIGHT = 0.75              // personal template scores are multiplied by this: they win ties
var personal = {}                       // ch → [template]
var sysRef = null

function cloudToFlat(cloud) {
    var a = []
    for (var i = 0; i < cloud.length; i++) a.push(Math.round(cloud[i].x * 1000) / 1000, Math.round(cloud[i].y * 1000) / 1000)
    return a
}
function flatToCloud(a) {
    var c = []
    for (var i = 0; i + 1 < a.length; i += 2) c.push({ x: a[i], y: a[i + 1], id: 0 })
    return c
}
// Pure: add the strokes as a sample of `ch` to a store object, return a new store (oldest sample dropped over the cap).
function learnSample(store, ch, strokes, cap) {
    var out = {}, k
    for (k in store) out[k] = store[k].slice()
    var flat = cloudToFlat(toCloud(prepare(strokes.filter(function (s) { return s.length > 0 }), ch >= "0" && ch <= "9")))
    var list = out[ch] || []
    list.push(flat)
    while (list.length > (cap || PERSONAL_CAP)) list.shift()
    out[ch] = list
    return out
}
function forgetChars(store, chars) {      // pure: drop the given characters (all if chars is undefined)
    var out = {}
    for (var k in store) if (chars !== undefined && chars.indexOf(k) < 0) out[k] = store[k].slice()
    return out
}
function sampleCount(store, ch) { return store && store[ch] ? store[ch].length : 0 }

function setPersonal(store) {             // activate a store (object or JSON string); builds the grids
    if (typeof store === "string") { try { store = JSON.parse(store || "{}") } catch (e) { store = {} } }
    personal = {}
    for (var ch in (store || {})) {
        var list = store[ch], t = []
        if (!(list instanceof Array)) continue
        for (var i = 0; i < list.length; i++) if (list[i] instanceof Array && list[i].length >= 8) t.push(makeTemplate(ch, flatToCloud(list[i]), true))
        if (t.length) personal[ch] = t
    }
    personalStore = store || {}
}
var personalStore = {}
function getPersonal() { return personalStore }
// Hook up the sys object once (pragma library scripts can't see context properties): loads the saved samples.
function attach(sys) {
    if (sysRef || !sys) return
    sysRef = sys
    try { setPersonal(sys.readData("handwriting") || "{}") } catch (e) {}
}
function savePersonal() { if (sysRef) sysRef.writeData("handwriting", JSON.stringify(personalStore)) }
// Learn one sample and persist it. Returns true if stored.
function teach(ch, strokes) {
    if (!ch || !strokes || !strokes.length) return false
    setPersonal(learnSample(personalStore, ch, strokes))
    savePersonal()
    return true
}
function forgetAll() { setPersonal({}); savePersonal() }

// ── recognition ─────────────────────────────────────────────────────────────
// The query is tried as it is and slightly sheared / rotated (people slant their writing); each variant carries a small
// penalty so a lookalike shape doesn't win through distortion alone.
var VARIANTS = [[0, 0, 0], [-0.22, 0, 0.006], [0.22, 0, 0.006], [0, -0.2, 0.008], [0, 0.2, 0.015]]   // shear, rotation (rad), penalty
function transformStrokes(strokes, shear, rot) {
    if (!shear && !rot) return strokes
    var c = Math.cos(rot), s = Math.sin(rot)
    return strokes.map(function (st) { return st.map(function (p) {
        var x = p.x + shear * p.y, y = p.y
        return { x: x * c - y * s, y: x * s + y * c }
    }) })
}

var TAU = 0.035                          // score → probability sharpness
var REJECT = 0.22                        // best score above this: not a character
var W_P = 0.45, W_C = 0.55, W_A = 0.02   // $P, distance grid, aspect ratio weights
var TOPK = 14                            // templates that also get the (slower) $P comparison

// Score every character (best template of each). Returns [{ ch, d }] sorted, d = fused distance (0 perfect, ~0.1 good).
function scoreAll(strokes, digits, opts) {
    var q = prepare(strokes, digits)
    var ar = aspect(q), vs = [], v, i, t
    for (v = 0; v < VARIANTS.length; v++) {
        var c = toCloud(transformStrokes(q, VARIANTS[v][0], VARIANTS[v][1]))
        vs.push({ cloud: c, grid: distGrid(c), pen: VARIANTS[v][2], ar: cloudAspect(c) })
    }
    var cands = []
    function consider(t) {
        if (t.ch.length !== 1) return
        if ((t.ch >= "0" && t.ch <= "9") !== !!digits) return
        var best = 1e9, bv = 0
        for (var v2 = 0; v2 < vs.length; v2++) {
            var cham = 0.5 * (gridMean(t.grid, vs[v2].cloud) + gridMean(vs[v2].grid, t.cloud))
            var sc = cham + W_A * Math.abs(Math.log(vs[v2].ar / t.ar)) + vs[v2].pen
            if (sc < best) { best = sc; bv = v2 }
        }
        cands.push({ t: t, quick: best, v: bv })
    }
    for (i = 0; i < TEMPLATES.length; i++) consider(TEMPLATES[i])
    for (var pc in personal) { if ((pc >= "0" && pc <= "9") !== !!digits) continue; for (i = 0; i < personal[pc].length; i++) consider(personal[pc][i]) }
    cands.sort(function (a, b) { return a.quick - b.quick })
    var bestByCh = {}
    for (i = 0; i < cands.length; i++) {
        var cd = cands[i], d
        if (i < TOPK || (bestByCh[cd.t.ch] === undefined && i < 3 * TOPK)) {
            var vv = vs[cd.v]
            var dp = cloudMatch(vv.cloud, cd.t.cloud) / (N * 0.5)
            d = W_P * dp + W_C * (cd.quick - W_A * Math.abs(Math.log(vv.ar / cd.t.ar)) - vv.pen) + W_A * Math.abs(Math.log(vv.ar / cd.t.ar)) + vv.pen
        } else d = cd.quick * 1.6 + 0.05        // never fully scored: keep it below the ones that were
        if (cd.t.personal) d *= PERSONAL_WEIGHT
        if (bestByCh[cd.t.ch] === undefined || d < bestByCh[cd.t.ch]) bestByCh[cd.t.ch] = d
    }
    return Object.keys(bestByCh).map(function (c) { return { ch: c, d: bestByCh[c] } }).sort(function (a, b) { return a.d - b.d })
}
function bboxDiag(strokes) {
    var minx = 1e9, miny = 1e9, maxx = -1e9, maxy = -1e9
    strokes.forEach(function (s) { s.forEach(function (p) { minx = Math.min(minx, p.x); maxx = Math.max(maxx, p.x); miny = Math.min(miny, p.y); maxy = Math.max(maxy, p.y) }) })
    return Math.sqrt((maxx - minx) * (maxx - minx) + (maxy - miny) * (maxy - miny)) || 1
}

// Pure: choose from a ranked list [{ch, d}] given context. opts.allowed: string of characters that are possible (e.g. the
// Sudoku digits not yet in that row/column/box); opts.priors: { ch: weight } (>1 likelier). A candidate is only
// taken from `allowed` when one of the TOP raw candidates is allowed and not hopelessly worse; otherwise the raw best wins.
var CONSTRAINT_TOP = 4, CONSTRAINT_MARGIN = 0.16
function pick(ranked, opts) {
    if (!ranked.length) return { ch: "", d: 1e9 }
    var r = ranked.map(function (e) {
        var pr = opts && opts.priors && opts.priors[e.ch] !== undefined ? opts.priors[e.ch] : 1
        return { ch: e.ch, d: e.d - TAU * Math.log(Math.max(pr, 1e-6)), raw: e.d }
    }).sort(function (a, b) { return a.d - b.d })
    if (opts && opts.allowed !== undefined && opts.allowed !== null) {
        var top = r.slice(0, CONSTRAINT_TOP)
        for (var i = 0; i < r.length; i++) {
            if (opts.allowed.indexOf(r[i].ch) < 0) continue
            if (i < CONSTRAINT_TOP && r[i].d <= r[0].d + CONSTRAINT_MARGIN) return r[i]
            break
        }
    }
    return r[0]
}

// Recognise one character. strokes: [[{x,y}...]...] in pad pixels; digits: true = only 0-9, false = only a-z
// (the pad has a letters/digits switch, which removes the o/0, z/2, l/1 style ambiguities).
// opts (optional): { allowed: "1357", priors: { "1": 1.5 } } narrows / biases the choice; see pick().
// Returns { ch, score, ranked, probs }; ranked = top 3 [{ch, d}] by raw distance, probs = { ch: probability } (before constraints).
// Special results: " " (long swipe right), "\b" (long swipe left), "." (a tap), "" (nothing / unsure).
function recognize(strokes, padW, digits, opts) {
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
    var ranked = scoreAll(strokes, digits, opts)
    if (!ranked.length) return { ch: "", score: 1e9, ranked: [] }
    var pk = pick(ranked, opts), probs = {}, z = 0, i
    for (i = 0; i < ranked.length; i++) { probs[ranked[i].ch] = Math.exp(-(ranked[i].d - ranked[0].d) / TAU); z += probs[ranked[i].ch] }
    for (var k in probs) probs[k] /= z
    return { ch: pk.raw < REJECT ? pk.ch : "", score: pk.raw, ranked: ranked.slice(0, 3), probs: probs }
}

if (typeof module !== "undefined") module.exports = {
    recognize: recognize, DEFS: DEFS, TEMPLATES: TEMPLATES, resample: resample, normalize: normalize,
    pick: pick, scoreAll: scoreAll, learnSample: learnSample, forgetChars: forgetChars, sampleCount: sampleCount,
    setPersonal: setPersonal, getPersonal: getPersonal, toCloud: toCloud, PERSONAL_CAP: PERSONAL_CAP }
