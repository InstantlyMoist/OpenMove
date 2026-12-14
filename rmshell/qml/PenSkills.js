.pragma library
// Pen Skills: generated pen targets and the scoring of strokes (0-100). No Qt in here.
// Everything lives in a W x H field (pixels). A stroke is a list of points { x, y, t } (t in ms, optional);
// a drawing is a list of strokes. A target path is a plain list of points { x, y }.

var W = 800, H = 760
var MODES = ["trace", "mirror", "shape", "steady", "memory"]
var SHAPES = ["circle", "square", "triangle", "star"]
var SHOW_MS = 3000                                  // how long the Memory Copy shape stays visible

function rng(seed) {                                // mulberry32: the same seed always gives the same targets
    var a = seed >>> 0
    return function () {
        a = (a + 0x6D2B79F5) >>> 0
        var t = Math.imul(a ^ (a >>> 15), a | 1)
        t ^= t + Math.imul(t ^ (t >>> 7), t | 61)
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296
    }
}
function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }
function between(r, lo, hi) { return lo + (hi - lo) * r() }
function gauss(d, s) { return Math.exp(-(d / s) * (d / s)) }      // 1 at d = 0, falling smoothly as d grows past s

// ── geometry ──
function strokeLen(s) { var d = 0; for (var i = 1; i < s.length; i++) d += Math.hypot(s[i].x - s[i - 1].x, s[i].y - s[i - 1].y); return d }
function inkLen(strokes) { var d = 0; strokes.forEach(function (s) { d += strokeLen(s) }); return d }

// Points every `step` px along each stroke (never across the jump between two strokes), plus each stroke's ends.
function densify(strokes, step) {
    var out = []
    strokes.forEach(function (s) {
        if (!s.length) return
        out.push({ x: s[0].x, y: s[0].y })
        var carry = 0                               // distance since the last point put out
        for (var i = 1; i < s.length; i++) {
            var a = s[i - 1], b = s[i], d = Math.hypot(b.x - a.x, b.y - a.y), pos = step - carry
            while (pos <= d) { var t = pos / d; out.push({ x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t }); pos += step }
            carry = d - (pos - step)
        }
        if (s.length > 1) out.push({ x: s[s.length - 1].x, y: s[s.length - 1].y })
    })
    return out
}
function segsOf(strokes) {
    var out = []
    strokes.forEach(function (s) { for (var i = 1; i < s.length; i++) out.push([s[i - 1].x, s[i - 1].y, s[i].x, s[i].y]) })
    return out
}
function closedSegs(poly) {
    var out = []
    for (var i = 0; i < poly.length; i++) { var a = poly[i], b = poly[(i + 1) % poly.length]; out.push([a.x, a.y, b.x, b.y]) }
    return out
}
function distToSegs(px, py, segs) {
    var best = 1e18
    for (var i = 0; i < segs.length; i++) {
        var s = segs[i], dx = s[2] - s[0], dy = s[3] - s[1], l2 = dx * dx + dy * dy
        var t = l2 > 0 ? clamp(((px - s[0]) * dx + (py - s[1]) * dy) / l2, 0, 1) : 0
        var d = Math.hypot(px - (s[0] + t * dx), py - (s[1] + t * dy))
        if (d < best) best = d
    }
    return best
}
function meanDist(pts, segs) {
    if (!pts.length || !segs.length) return 1e9
    var d = 0
    pts.forEach(function (p) { d += distToSegs(p.x, p.y, segs) })
    return d / pts.length
}
function centroid(pts) {
    var x = 0, y = 0
    pts.forEach(function (p) { x += p.x; y += p.y })
    return { x: x / pts.length, y: y / pts.length }
}
function meanRadius(pts, c) {
    var r = 0
    pts.forEach(function (p) { r += Math.hypot(p.x - c.x, p.y - c.y) })
    return r / pts.length
}
function mirrorX(path) { return path.map(function (p) { return { x: W - p.x, y: p.y } }) }

// Smooth curve through the control points (Catmull-Rom), `per` points per piece.
function smooth(c, per) {
    var out = []
    for (var i = 0; i < c.length - 1; i++) {
        var p0 = c[Math.max(0, i - 1)], p1 = c[i], p2 = c[i + 1], p3 = c[Math.min(c.length - 1, i + 2)]
        for (var k = 0; k < per; k++) {
            var t = k / per, t2 = t * t, t3 = t2 * t
            out.push({ x: 0.5 * (2 * p1.x + (p2.x - p0.x) * t + (2 * p0.x - 5 * p1.x + 4 * p2.x - p3.x) * t2 + (3 * p1.x - p0.x - 3 * p2.x + p3.x) * t3),
                       y: 0.5 * (2 * p1.y + (p2.y - p0.y) * t + (2 * p0.y - 5 * p1.y + 4 * p2.y - p3.y) * t2 + (3 * p1.y - p0.y - 3 * p2.y + p3.y) * t3) })
        }
    }
    out.push({ x: c[c.length - 1].x, y: c[c.length - 1].y })
    return out
}

// ── targets ──
// level 1 easy .. 3 hard. Every task: { kind, ... }.
function shapeVertices(kind) {                      // unit circumradius, closed (the last edge goes back to the first point)
    var v = [], n = kind === "square" ? 4 : kind === "triangle" ? 3 : 5, i
    if (kind === "star") for (i = 0; i < 10; i++) { var r = i % 2 ? 0.382 : 1, a = -Math.PI / 2 + i * Math.PI / 5; v.push({ x: r * Math.cos(a), y: r * Math.sin(a) }) }
    else for (i = 0; i < n; i++) { var b = (kind === "square" ? -Math.PI / 4 : -Math.PI / 2) + i * 2 * Math.PI / n; v.push({ x: Math.cos(b), y: Math.sin(b) }) }
    return v
}
function makeTask(mode, seed, level) {
    var r = rng(seed), k = 4 + level, c = [], i
    if (mode === "trace") {                         // a wobbly line from left to right
        var mid = H / 2, amp = 90 + 50 * level
        for (i = 0; i < k + 1; i++) c.push({ x: 70 + i * 660 / k, y: clamp(mid + (i % 2 ? 1 : -1) * between(r, 0.4, 1) * amp, 90, H - 90) })
        return { kind: "trace", path: smooth(c, 12) }
    }
    if (mode === "mirror") {                        // a squiggle down the left half; its mirror image is the answer
        for (i = 0; i < k + 1; i++) c.push({ x: between(r, 70, 330), y: 80 + i * (H - 160) / k })
        return { kind: "mirror", path: smooth(c, 12) }
    }
    if (mode === "shape") {
        var pool = level === 1 ? SHAPES.slice(0, 3) : SHAPES
        return { kind: "shape", shape: pool[Math.floor(r() * pool.length)] }
    }
    if (mode === "steady") {                        // a straight guide line, a little tilted
        var y0 = H / 2 + between(r, -150, 150), y1 = H / 2 + between(r, -150, 150)
        return { kind: "steady", a: { x: 90, y: y0 }, b: { x: 710, y: y1 }, mid: [0.5, 0.35, 0.2][level - 1] }
    }
    var n = 3 + level + Math.floor(r() * 2), R = 260, ang = []   // memory: a lopsided polygon, angles spread round the centre
    for (i = 0; i < n; i++) ang.push((i + between(r, -0.3, 0.3)) * 2 * Math.PI / n)
    for (i = 0; i < n; i++) c.push({ x: W / 2 + R * between(r, 0.5, 1) * Math.cos(ang[i]), y: H / 2 + R * between(r, 0.5, 1) * Math.sin(ang[i]) })
    return { kind: "memory", path: c }
}

// The rounds of a game: modes dealt like cards (every mode once before any repeats, never the same twice in a row).
function makePlan(modes, rounds, seed) {
    var r = rng(seed), plan = [], deck = [], last = ""
    if (!modes.length) modes = ["trace"]
    for (var i = 0; i < rounds; i++) {
        if (!deck.length) {
            deck = modes.slice()
            for (var j = deck.length - 1; j > 0; j--) { var q = Math.floor(r() * (j + 1)), t = deck[j]; deck[j] = deck[q]; deck[q] = t }
            if (deck.length > 1 && deck[deck.length - 1] === last) deck.unshift(deck.pop())
        }
        last = deck.pop()
        plan.push({ m: last, s: Math.floor(r() * 1e9) })
    }
    return plan
}

// ── scoring ──
// The tolerance (px) grows on Easy and shrinks on Hard; a perfect drawing scores 100 on every level.
function tolerance(level) { return [1.3, 1, 0.75][clamp(level, 1, 3) - 1] }

// Trace / Mirror: how close the ink stays to the path (mean distance) and how much of the path it reaches (coverage).
function scorePath(strokes, path, level) {
    var f = tolerance(level), sigma = 20 * f, ref = densify([path], 8), ink = densify(strokes, 6), ss = segsOf(strokes)
    if (ink.length < 3 || inkLen(strokes) < 0.25 * inkLen([path])) return 0
    var d = meanDist(ink, segsOf([path])), got = 0
    ref.forEach(function (p) { if (distToSegs(p.x, p.y, ss) <= sigma) got++ })
    return Math.round(100 * gauss(d, sigma) * clamp((got / ref.length - 0.3) / 0.6, 0, 1))
}

// How well the ink matches a closed outline, ignoring position and size (and the turn too when `turn` is set):
// the best symmetric mean distance over a few rotations and sizes, as a fraction of the ink's mean radius.
// Returns { err, fit } where fit is the outline placed where it matched best.
function fitOutlineTo(strokes, poly, turn) {
    var step = Math.max(10, inkLen(strokes) / 150)          // about 150 ink points however long the stroke is: the fit is the slow part
    var ink = densify(strokes, step), ci = centroid(ink), ri = meanRadius(ink, ci), ss = segsOf(densifyEach(strokes, step))
    var tpl = densify([poly.concat([poly[0]])], strokeLen(poly.concat([poly[0]])) / 90), ct = centroid(tpl), rt = meanRadius(tpl, ct)
    var best = 1e9, fit = null
    function trial(deg, size) {
        var cs = Math.cos(deg * Math.PI / 180), sn = Math.sin(deg * Math.PI / 180), k = size * ri / rt
        function put(p) { var x = p.x - ct.x, y = p.y - ct.y; return { x: ci.x + k * (x * cs - y * sn), y: ci.y + k * (x * sn + y * cs) } }
        var placed = poly.map(put), e = (meanDist(ink, closedSegs(placed)) + meanDist(tpl.map(put), ss)) / 2
        if (e < best) { best = e; fit = placed }
        return e
    }
    var sizes = [0.9, 0.95, 1, 1.05, 1.1], i, j
    if (!turn) sizes.forEach(function (s) { trial(0, s) })
    else {
        var bd = 0, be = 1e9
        for (i = 0; i < 360; i += 6) { var e = trial(i, 1); if (e < be) { be = e; bd = i } }        // coarse turn, then refine around the best
        for (j = -6; j <= 6; j += 2) { var e2 = trial(bd + j, 1); if (e2 < be) { be = e2; bd = bd + j } }
        for (j = -1; j <= 1; j++) sizes.forEach(function (s) { trial(bd + j, s) })
    }
    return { err: best / ri, fit: fit }
}
function densifyEach(strokes, step) {                  // like densify, but keeps the strokes apart (so segments never cross a jump)
    return strokes.map(function (s) { return densify([s], step) })
}

// Distance from the first point drawn to the last, as a share of `unit`: 0 closed .. 1 wide open.
function gapOf(strokes, unit) {
    var f = strokes[0][0], s = strokes[strokes.length - 1], l = s[s.length - 1]
    return clamp(Math.hypot(f.x - l.x, f.y - l.y) / unit, 0, 1)
}

// Least-squares circle through the points (Kasa fit): { x, y, r } or null when they sit on a line.
function fitCircle(pts) {
    var c = centroid(pts), sxx = 0, sxy = 0, syy = 0, sxz = 0, syz = 0, n = pts.length
    pts.forEach(function (p) {
        var x = p.x - c.x, y = p.y - c.y, z = x * x + y * y
        sxx += x * x; sxy += x * y; syy += y * y; sxz += x * z; syz += y * z
    })
    var det = sxx * syy - sxy * sxy
    if (Math.abs(det) < 1e-9) return null
    var a = (sxz * syy - syz * sxy) / (2 * det), b = (syz * sxx - sxz * sxy) / (2 * det), r2 = a * a + b * b
    var z2 = 0
    pts.forEach(function (p) { var x = p.x - c.x, y = p.y - c.y; z2 += x * x + y * y })
    r2 += z2 / n
    return { x: c.x + a, y: c.y + b, r: Math.sqrt(r2) }
}

function scoreShape(strokes, shape, level) {
    var f = tolerance(level), ink = densify(strokes, 8)
    if (ink.length < 8) return 0
    var q, size
    if (shape === "circle") {
        var c = fitCircle(ink)
        if (!c || c.r < 50) return 0
        var rms = 0, bins = {}
        ink.forEach(function (p) {
            var d = Math.hypot(p.x - c.x, p.y - c.y) - c.r
            rms += d * d
            bins[Math.floor((Math.atan2(p.y - c.y, p.x - c.x) + Math.PI) / (Math.PI / 12))] = 1
        })
        rms = Math.sqrt(rms / ink.length)
        q = gauss(rms / c.r, 0.08 * f) * clamp((Object.keys(bins).length / 24 - 0.6) / 0.3, 0, 1)
        size = c.r
    } else {
        size = meanRadius(ink, centroid(ink))
        if (size < 50) return 0
        q = gauss(fitOutlineTo(strokes, shapeVertices(shape), true).err, 0.08 * f)
    }
    return Math.round(100 * q * (1 - 0.25 * gapOf(strokes, 0.6 * size)))
}

// Memory Copy: the outline compared at any position and size (same way up).
function scoreMemory(strokes, path, level) {
    var ink = densify(strokes, 10)
    if (ink.length < 5 || meanRadius(ink, centroid(ink)) < 40) return 0
    return Math.round(100 * gauss(fitOutlineTo(strokes, path, false).err, 0.12 * tolerance(level)))
}

// The shape asked for, placed over the ink the way it fits best (a closed list of points), to show beside the drawing.
function shapeOutline(strokes, shape) {
    var ink = densify(strokes, 8), pts = [], i
    if (ink.length < 3) return pts
    if (shape === "circle") {
        var c = fitCircle(ink)
        if (!c) return pts
        for (i = 0; i <= 72; i++) pts.push({ x: c.x + c.r * Math.cos(i * Math.PI / 36), y: c.y + c.r * Math.sin(i * Math.PI / 36) })
        return pts
    }
    pts = fitOutlineTo(strokes, shapeVertices(shape), true).fit.slice()
    pts.push(pts[0])
    return pts
}

// The pressure the Steady Hand curve asks for at fraction f along the line: heavy (1) at both ends, light (mid) in the middle.
function pressureAt(task, f) { return task.mid + (1 - task.mid) * (0.5 + 0.5 * Math.cos(2 * Math.PI * f)) }

// Steady Hand: a straight line along the guide. Straightness is the mean distance from the guide and the line has
// to reach most of the way along it. With pen pressure on the points (p, 0..1) the rest of the score is how well the
// pressure follows the heavy-light-heavy curve (compared in shape, since pens differ in strength). Without it, the rest
// is the pace: the spread of the speed over 8 equal parts.
function scoreSteady(strokes, task, level) {
    var a = task.a, b = task.b
    var best = null, i
    strokes.forEach(function (s) { if (!best || strokeLen(s) > strokeLen(best)) best = s })
    if (!best) return 0
    var L = Math.hypot(b.x - a.x, b.y - a.y), ux = (b.x - a.x) / L, uy = (b.y - a.y) / L
    var dev = 0, lo = 1e9, hi = -1e9, ink = densify([best], 6)
    if (ink.length < 3) return 0
    ink.forEach(function (p) {
        var x = p.x - a.x, y = p.y - a.y, s = x * ux + y * uy
        dev += Math.abs(x * uy - y * ux); lo = Math.min(lo, s); hi = Math.max(hi, s)
    })
    dev /= ink.length
    var reach = clamp(((hi - lo) / L - 0.5) / 0.4, 0, 1)
    // time at each eighth of the stroke's length
    var cum = [0]
    for (i = 1; i < best.length; i++) cum.push(cum[i - 1] + Math.hypot(best[i].x - best[i - 1].x, best[i].y - best[i - 1].y))
    var total = cum[cum.length - 1], at = [], j = 1
    for (i = 0; i <= 8; i++) {
        var want = total * i / 8
        while (j < best.length - 1 && cum[j] < want) j++
        var span = cum[j] - cum[j - 1], u = span > 0 ? (want - cum[j - 1]) / span : 0
        at.push((best[j - 1].t || 0) + ((best[j].t || 0) - (best[j - 1].t || 0)) * u)
    }
    var withP = best.filter(function (q) { return q.p >= 0 })
    if (withP.length >= 5 && withP.length >= 0.6 * best.length) {
        var bins = [], n = 12
        for (i = 0; i < n; i++) bins.push([])
        best.forEach(function (q, k) { if (q.p >= 0) bins[Math.min(n - 1, Math.floor(n * cum[k] / total))].push(q.p) })
        var pm = bins.map(function (g) { var t = 0; g.forEach(function (x) { t += x }); return g.length ? t / g.length : -1 }).filter(function (x) { return x >= 0 })
        var pl = Math.min.apply(null, pm), ph = Math.max.apply(null, pm), pe = 0
        pm.forEach(function (x, k) { pe += Math.abs((x - pl) / Math.max(ph - pl, 0.08) - (pressureAt(task, (k + 0.5) / pm.length) - task.mid) / (1 - task.mid)) })
        return Math.round(100 * gauss(dev, 14 * tolerance(level)) * reach * (0.15 + 0.85 * gauss(pe / pm.length, 0.3 * tolerance(level))))
    }
    var v = []
    for (i = 1; i <= 8; i++) if (at[i] - at[i - 1] > 0) v.push(1 / (at[i] - at[i - 1]))
    var pace = 1
    if (v.length >= 4) {
        var m = 0, sd = 0
        v.forEach(function (x) { m += x }); m /= v.length
        v.forEach(function (x) { sd += (x - m) * (x - m) })
        pace = gauss(Math.sqrt(sd / v.length) / m, 0.8)
    }
    return Math.round(100 * gauss(dev, 14 * tolerance(level)) * reach * (0.7 + 0.3 * pace))
}

// strokes -> score for a generated task
function score(task, strokes, level, flipped) {
    strokes = strokes.filter(function (s) { return s.length > 0 })
    if (!strokes.length) return 0
    if (task.kind === "trace") return scorePath(strokes, task.path, level)
    if (task.kind === "mirror") return scorePath(strokes, flipped ? task.path : mirrorX(task.path), level)
    if (task.kind === "shape") return scoreShape(strokes, task.shape, level)
    if (task.kind === "steady") return scoreSteady(strokes, task, level)
    return scoreMemory(strokes, task.path, level)
}

// ── games, records, saving ──
function totals(scores, players) {                  // scores[round][player] -> one sum per player
    var t = []
    for (var p = 0; p < players; p++) { var s = 0; scores.forEach(function (r) { s += r[p] || 0 }); t.push(s) }
    return t
}
function winners(t) { var m = Math.max.apply(null, t); return t.map(function (v, i) { return v === m ? i : -1 }).filter(function (i) { return i >= 0 }) }

// Kept record: best score per mode, games played, best game average.
function emptyRec() { return { best: {}, games: 0, avg: 0 } }
function cleanRec(o) {
    var r = emptyRec()
    if (!o || typeof o !== "object") return r
    MODES.forEach(function (m) { if (typeof o.best === "object" && o.best && o.best[m] >= 0 && o.best[m] <= 100) r.best[m] = Math.round(o.best[m]) })
    if (o.games >= 0) r.games = Math.floor(o.games)
    if (o.avg >= 0 && o.avg <= 100) r.avg = Math.round(o.avg)
    return r
}
// A finished solo game: plan[i].m with scores[i][0]. Returns { rec, bests: [modes that got a new best], avg, newAvg }.
function addGame(rec, plan, scores) {
    var r = cleanRec(rec), bests = [], sum = 0
    plan.forEach(function (p, i) {
        var s = scores[i][0]
        sum += s
        if (!(r.best[p.m] >= s)) { if (bests.indexOf(p.m) < 0) bests.push(p.m); r.best[p.m] = s }
    })
    var avg = Math.round(sum / plan.length), newAvg = avg > r.avg
    r.games++
    if (newAvg) r.avg = avg
    return { rec: r, bests: bests, avg: avg, newAvg: newAvg }
}
function validSave(o) {
    var ok = Array.isArray(o.plan) && o.plan.length >= 1 && o.plan.length <= 10 && o.plan.every(function (p) {
        return p && MODES.indexOf(p.m) >= 0 && p.s >= 0 && Math.floor(p.s) === p.s })
    ok = ok && o.players >= 1 && o.players <= 4 && o.level >= 1 && o.level <= 3 && Math.floor(o.level) === o.level
    ok = ok && Math.floor(o.players) === o.players
    if (!ok || !Array.isArray(o.scores) || o.scores.length !== o.plan.length) return false
    if (!(o.round >= 0 && o.round < o.plan.length && o.player >= 0 && o.player < o.players)) return false
    return o.scores.every(function (r, i) {
        return Array.isArray(r) && r.length === (i < o.round ? o.players : i === o.round ? o.player : 0)
            && r.every(function (s) { return s >= 0 && s <= 100 && Math.floor(s) === s }) })
}

if (typeof module !== "undefined") module.exports = { W: W, H: H, MODES: MODES, SHAPES: SHAPES, SHOW_MS: SHOW_MS, rng: rng, makeTask: makeTask, makePlan: makePlan,
    score: score, scorePath: scorePath, scoreShape: scoreShape, scoreMemory: scoreMemory, scoreSteady: scoreSteady, pressureAt: pressureAt, shapeOutline: shapeOutline, mirrorX: mirrorX, densify: densify,
    fitCircle: fitCircle, shapeVertices: shapeVertices, totals: totals, winners: winners, emptyRec: emptyRec, cleanRec: cleanRec, addGame: addGame, validSave: validSave }
