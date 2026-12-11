.pragma library
// Pure logic for Handwriting Practice: builds the model strokes for each mode, scores a freehand attempt against
// the model, and keeps the per-character progress. Everything is in "box units": the writing box is a unit square
// (x 0 to 1 left to right, y 0 to 1 top to bottom, baseline at y 1), so the page can scale it to any size.
// Model data lives in HandwritingPracticeData.js.

var D = null                         // the model data, handed in by the page with useData()

// The page imports HandwritingPracticeData.js and passes its exports here once.
function useData(data) { D = data }

var STAR_MIN = [40, 65, 85]          // score needed for 1, 2 and 3 stars
var WEAK_BELOW = 65                  // a character whose best score is below this is "weak" and is repeated
var NPTS = 48                        // points per attempt when comparing shapes

// ── modes ───────────────────────────────────────────────────────────────────
// lines: "lower" (x-height band and a descender line) or "caps" (top to baseline only)
// set names, short names and tips are shown via root.t() in HandwritingPractice.qml:
// t: "Print letters a-z"  // t: "Print capitals A-Z"  // t: "Digits 0-9"  // t: "Cursive joins"  // t: "Hiragana"  // t: "Katakana"  // t: "Calligraphy (slanted)"
// t: "Print a-z"  // t: "Print A-Z"  // t: "Digits"  // t: "Cursive"  // t: "Calligraphy"
var MODES = [
    { id: "lower", name: "Print letters a-z", short: "Print a-z", lines: "lower", slant: 0 },
    { id: "upper", name: "Print capitals A-Z", short: "Print A-Z", lines: "caps", slant: 0 },
    { id: "digits", name: "Digits 0-9", short: "Digits", lines: "caps", slant: 0 },
    { id: "cursive", name: "Cursive joins", short: "Cursive", lines: "lower", slant: 0 },
    { id: "hiragana", name: "Hiragana", short: "Hiragana", lines: "caps", slant: 0 },
    { id: "katakana", name: "Katakana", short: "Katakana", lines: "caps", slant: 0 },
    { id: "calligraphy", name: "Calligraphy (slanted)", short: "Calligraphy", lines: "lower", slant: 15 }
]

function modeById(id) {
    for (var i = 0; i < MODES.length; i++) if (MODES[i].id === id) return MODES[i]
    return MODES[0]
}

function copyStrokes(strokes) {
    return strokes.map(function (st) { return st.map(function (p) { return [p[0], p[1]] }) })
}

// Shear a model so its strokes lean right (top moves right) by deg degrees.
function shear(strokes, deg) {
    var t = Math.tan(deg * Math.PI / 180)
    return strokes.map(function (st) { return st.map(function (p) { return [p[0] - (p[1] - 0.5) * t, p[1]] }) })
}

// Join two lowercase letters into one cursive pair: each letter takes half the box and the last stroke of the
// first letter runs straight on into the first stroke of the second.
function joinPair(a, b) {
    var A = copyStrokes(D.LOWER[a]).map(function (st) { return st.map(function (p) { return [p[0] * 0.5, p[1]] }) })
    var B = copyStrokes(D.LOWER[b]).map(function (st) { return st.map(function (p) { return [0.5 + p[0] * 0.5, p[1]] }) })
    var last = A[A.length - 1].concat(B[0])
    return A.slice(0, -1).concat([last], B.slice(1))
}

// The items (characters) of a mode, each with its model strokes in box units.
// Returns [{ id, label, strokes, maxY }]; maxY is the lowest line the ink may reach.
function items(modeId) {
    var m = modeById(modeId), out = [], i, ch, maxY = m.lines === "lower" ? 1.3 : 1.04
    function add(id, label, strokes) { out.push({ id: id, label: label, strokes: m.slant ? shear(strokes, m.slant) : strokes, maxY: maxY }) }
    if (!D) return out
    if (modeId === "lower" || modeId === "calligraphy") {
        for (i = 0; i < D.LOWER_ORDER.length; i++) { ch = D.LOWER_ORDER.charAt(i); add(ch, ch, copyStrokes(D.LOWER[ch])) }
    } else if (modeId === "upper") {
        for (i = 0; i < D.UPPER_ORDER.length; i++) { ch = D.UPPER_ORDER.charAt(i); add(ch, ch, copyStrokes(D.UPPER[ch])) }
    } else if (modeId === "digits") {
        for (i = 0; i < D.DIGIT_ORDER.length; i++) { ch = D.DIGIT_ORDER.charAt(i); add(ch, ch, copyStrokes(D.DIGITS[ch])) }
    } else if (modeId === "cursive") {
        D.CURSIVE_PAIRS.forEach(function (pair) { add(pair, pair, joinPair(pair.charAt(0), pair.charAt(1))) })
    } else if (modeId === "hiragana") {
        D.HIRAGANA_ORDER.forEach(function (ch) { add(ch, ch, copyStrokes(D.HIRAGANA[ch])) })
    } else if (modeId === "katakana") {
        D.KATAKANA_ORDER.forEach(function (ch) { add(ch, ch, copyStrokes(D.KATAKANA[ch])) })
    }
    return out
}

function itemFor(modeId, id) {
    var list = items(modeId)
    for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i]
    return list[0] || null
}

// Progress key for storage: "mode:id".
function keyOf(modeId, id) { return modeId + ":" + id }

// ── geometry ────────────────────────────────────────────────────────────────
function dist(a, b) { return Math.hypot(a[0] - b[0], a[1] - b[1]) }

function strokeLen(st) {
    var n = 0
    for (var i = 1; i < st.length; i++) n += dist(st[i - 1], st[i])
    return n
}

// Resample one stroke to k points spaced evenly along its length.
function resampleStroke(st, k) {
    if (st.length === 0) return []
    if (st.length === 1 || k <= 1) return [st[0], st[st.length - 1]].slice(0, Math.max(1, k))
    var total = strokeLen(st), out = [st[0]]
    if (total === 0) { while (out.length < k) out.push(st[0]); return out }
    var step = total / (k - 1), acc = 0, need = step, i = 1
    var prev = st[0]
    while (i < st.length && out.length < k - 1) {
        var seg = dist(prev, st[i])
        if (acc + seg >= need && seg > 0) {
            var t = (need - acc) / seg
            var q = [prev[0] + (st[i][0] - prev[0]) * t, prev[1] + (st[i][1] - prev[1]) * t]
            out.push(q); prev = q; acc = 0; need += step
        } else {
            acc += seg; prev = st[i]; i++
        }
    }
    while (out.length < k) out.push(st[st.length - 1])
    return out
}

// All the strokes as one evenly sampled point cloud of about n points, each stroke weighted by its length.
function cloud(strokes, n) {
    var nonEmpty = strokes.filter(function (s) { return s.length > 0 })
    var total = nonEmpty.reduce(function (a, s) { return a + strokeLen(s) }, 0)
    var pts = []
    nonEmpty.forEach(function (s) {
        var k = total > 0 ? Math.max(2, Math.round(n * strokeLen(s) / total)) : Math.max(1, Math.round(n / nonEmpty.length))
        pts = pts.concat(resampleStroke(s, k))
    })
    return pts
}

// Centre a point cloud and scale its longer side to 1 (shape only; size is scored separately).
function normalize(pts) {
    var x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity
    pts.forEach(function (p) { x0 = Math.min(x0, p[0]); y0 = Math.min(y0, p[1]); x1 = Math.max(x1, p[0]); y1 = Math.max(y1, p[1]) })
    var s = Math.max(x1 - x0, y1 - y0) || 1, cx = (x0 + x1) / 2, cy = (y0 + y1) / 2
    return pts.map(function (p) { return [(p[0] - cx) / s, (p[1] - cy) / s] })
}

// Symmetric average nearest-point distance between two clouds.
function chamfer(a, b) {
    function one(p, q) {
        var sum = 0
        for (var i = 0; i < p.length; i++) {
            var best = Infinity
            for (var j = 0; j < q.length; j++) { var d = dist(p[i], q[j]); if (d < best) best = d }
            sum += best
        }
        return sum / p.length
    }
    return (one(a, b) + one(b, a)) / 2
}

function bbox(strokes) {
    var x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity, n = 0
    strokes.forEach(function (st) { st.forEach(function (p) { n++; x0 = Math.min(x0, p[0]); y0 = Math.min(y0, p[1]); x1 = Math.max(x1, p[0]); y1 = Math.max(y1, p[1]) }) })
    return n ? { x0: x0, y0: y0, x1: x1, y1: y1, w: x1 - x0, h: y1 - y0 } : null
}

function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }

// ── the scores, each 0 to 1 ─────────────────────────────────────────────────
function shapeScore(user, model) {
    var a = normalize(cloud(user, NPTS)), b = normalize(cloud(model, NPTS))
    if (!a.length || !b.length) return 0
    return clamp(1 - chamfer(a, b) / 0.18, 0, 1)
}

function countScore(nu, nm) {
    return clamp(1 - 0.3 * Math.abs(nu - nm), 0, 1)
}

function signedArea(st) {
    var s = 0
    for (var i = 0; i < st.length; i++) { var p = st[i], q = st[(i + 1) % st.length]; s += p[0] * q[1] - q[0] * p[1] }
    return s
}

// Stroke by stroke, in the order written: the direction from start to end (or the turn direction for a loop) must
// match the model's. Strokes too short to have a direction are skipped.
function directionScore(user, model) {
    var n = Math.min(user.length, model.length), total = 0, count = 0
    for (var i = 0; i < n; i++) {
        var m = model[i], u = user[i]
        if (!m.length || !u.length || strokeLen(m) < 0.02) continue
        var mb = bbox([m]), mdiag = Math.hypot(mb.w, mb.h)
        if (dist(m[0], m[m.length - 1]) < 0.35 * mdiag && m.length > 3) {          // a loop: compare the turn direction
            if (strokeLen(u) < 0.02) continue
            total += (signedArea(u) * signedArea(m) >= 0) ? 1 : 0
        } else {
            var ax = u[u.length - 1][0] - u[0][0], ay = u[u.length - 1][1] - u[0][1]
            var bx = m[m.length - 1][0] - m[0][0], by = m[m.length - 1][1] - m[0][1]
            var na = Math.hypot(ax, ay), nb = Math.hypot(bx, by)
            if (na < 0.05) { total += 0.5; count++; continue }                    // a dot or tap where a line was meant
            total += clamp((ax * bx + ay * by) / (na * nb), 0, 1)
        }
        count++
    }
    return count ? total / count : 1
}

// Size: the ink's tallest side in box units against the model's.
function sizeScore(user, model) {
    var ub = bbox(user), mb = bbox(model)
    if (!ub || !mb) return 0
    var uh = Math.max(ub.w, ub.h), mh = Math.max(mb.w, mb.h)
    if (uh <= 0 || mh <= 0) return 0
    var dev = Math.abs(Math.log(uh / mh)), lo = Math.log(1.3), hi = Math.log(2.5)
    return dev <= lo ? 1 : clamp(1 - (dev - lo) / (hi - lo), 0, 1)
}

// Slant: the average lean of the steep strokes (positive = top leans right), or null when there are none.
function slantOf(strokes) {
    var leans = []
    strokes.forEach(function (st) {
        for (var i = 1; i < st.length; i++) {
            var dx = st[i][0] - st[i - 1][0], dy = st[i][1] - st[i - 1][1]
            if (Math.abs(dy) > 0.05 && Math.abs(dy) > 2 * Math.abs(dx)) leans.push(-dx / dy)
        }
    })
    if (!leans.length) return null
    leans.sort(function (a, b) { return a - b })
    var med = leans[Math.floor(leans.length / 2)]
    return Math.atan(med) * 180 / Math.PI
}

function slantScore(user, model) {
    var s = slantOf(user), t = slantOf(model)
    if (s === null) return t === null ? 1 : 0.5
    var target = t === null ? 0 : t
    var diff = Math.abs(s - target)
    return diff <= 6 ? 1 : clamp(1 - (diff - 6) / 12, 0, 1)
}

// Lines: the share of the ink that goes above the top line, below the lowest line, or far off to the sides.
function linesScore(user, maxY) {
    var n = 0, off = 0
    user.forEach(function (st) { st.forEach(function (p) {
        n++
        if (p[1] < -0.05 || p[1] > maxY + 0.05 || p[0] < -0.25 || p[0] > 1.25) off++
    }) })
    if (!n) return 0
    return clamp(1 - 2.5 * off / n, 0, 1)
}

function starsOf(score) {
    var s = 0
    for (var i = 0; i < STAR_MIN.length; i++) if (score >= STAR_MIN[i]) s = i + 1
    return s
}

// Score one attempt. user and model are lists of strokes in box units. Returns the total, the stars, the parts
// (each 0 to 1) and up to three short tips for the child.
function score(user, model, maxY) {
    var nu = user.filter(function (s) { return s.length > 0 }).length
    var nm = model.length
    var parts = {
        shape: shapeScore(user, model),
        count: countScore(nu, nm),
        direction: directionScore(user, model),
        size: sizeScore(user, model),
        slant: slantScore(user, model),
        lines: linesScore(user, maxY === undefined ? 1.04 : maxY)
    }
    var total = 0.5 * parts.shape + 0.15 * parts.count + 0.15 * parts.direction + 0.1 * parts.size + 0.05 * parts.slant + 0.05 * parts.lines
    var pct = nu ? Math.round(total * 100) : 0
    return { score: pct, stars: starsOf(pct), parts: parts, tips: tips(parts, user, model, nu, nm), userStrokes: nu, modelStrokes: nm }
}

// t: "Write the character in the box first."
// t: "Try to copy the shape. Trace the grey model first."
// t: "You wrote 1 stroke. The model has %1. Follow the numbers."
// t: "You wrote %1 strokes. The model has %2. Follow the numbers."
// t: "Some strokes go the wrong way. Follow the arrows."
// t: "Write a bit bigger, close to the model."  // t: "Write a little smaller."
// t: "Lean a little more to the right."  // t: "Lean a little less to the right."
// t: "Keep your letters between the top and bottom lines."
// t: "Lovely. That is close to the model."
function tips(p, user, model, nu, nm) {
    var out = []
    if (!nu) return ["Write the character in the box first."]
    if (p.shape < 0.6) out.push("Try to copy the shape. Trace the grey model first.")
    if (nu !== nm) out.push("You wrote " + nu + " stroke" + (nu === 1 ? "" : "s") + ". The model has " + nm + ". Follow the numbers.")
    if (p.direction < 0.75) out.push("Some strokes go the wrong way. Follow the arrows.")
    if (p.size < 0.6) {
        var ub = bbox(user), mb = bbox(model)
        out.push(ub && mb && Math.max(ub.w, ub.h) < Math.max(mb.w, mb.h) ? "Write a bit bigger, close to the model." : "Write a little smaller.")
    }
    if (p.slant < 0.6) {
        var s = slantOf(user), t = slantOf(model)
        out.push(s !== null && t !== null && s < t ? "Lean a little more to the right." : "Lean a little less to the right.")
    }
    if (p.lines < 0.7) out.push("Keep your letters between the top and bottom lines.")
    if (!out.length) out.push("Lovely. That is close to the model.")
    return out.slice(0, 3)
}

// ── progress ────────────────────────────────────────────────────────────────
// Stored as { chars: { "mode:id": { best, last, tries } } }.
function emptyProgress() { return { chars: {} } }

function parseProgress(text) {
    try {
        var o = JSON.parse(text || "null")
        if (o && typeof o === "object" && o.chars && typeof o.chars === "object") return o
    } catch (e) { }
    return emptyProgress()
}

function recordAttempt(prog, key, sc) {
    var chars = {}, k
    for (k in prog.chars) chars[k] = prog.chars[k]
    var old = chars[key] || { best: 0, last: 0, tries: 0 }
    chars[key] = { best: Math.max(old.best, sc), last: sc, tries: old.tries + 1 }
    return { chars: chars }
}

function bestOf(prog, key) {
    var r = prog.chars[key]
    return r ? r.best : 0
}

function isWeak(prog, key) {
    var r = prog.chars[key]
    return !!r && r.tries > 0 && r.best < WEAK_BELOW
}

// The next weak key after `current` in the list (wraps round); null when none is weak.
function nextWeak(prog, keys, current) {
    var weak = keys.filter(function (k) { return isWeak(prog, k) })
    if (!weak.length) return null
    var at = weak.indexOf(current)
    return weak[(at + 1) % weak.length]
}

function summary(prog, keys) {
    var done = 0, weak = 0, tried = 0
    keys.forEach(function (k) {
        var r = prog.chars[k]
        if (r && r.tries > 0) tried++
        if (r && r.best >= WEAK_BELOW) done++
        if (isWeak(prog, k)) weak++
    })
    return { total: keys.length, tried: tried, done: done, weak: weak }
}

if (typeof module !== "undefined") module.exports = {
    MODES: MODES, useData: useData, modeById: modeById, items: items, itemFor: itemFor, keyOf: keyOf, joinPair: joinPair, shear: shear,
    resampleStroke: resampleStroke, cloud: cloud, normalize: normalize, chamfer: chamfer, bbox: bbox,
    shapeScore: shapeScore, countScore: countScore, directionScore: directionScore, sizeScore: sizeScore,
    slantOf: slantOf, slantScore: slantScore, linesScore: linesScore, starsOf: starsOf, score: score, tips: tips,
    emptyProgress: emptyProgress, parseProgress: parseProgress, recordAttempt: recordAttempt, bestOf: bestOf,
    isWeak: isWeak, nextWeak: nextWeak, summary: summary, WEAK_BELOW: WEAK_BELOW }
