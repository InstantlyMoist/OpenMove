.pragma library
// Mini Golf: shot physics, a distance map for hints, and the round (players, strokes, scorecard).
// Coordinates are course pixels (858 x 1000, y down). The holes themselves are in MiniGolfHoles.js.
var W = 858, H = 1000
var BALL = 11                     // ball radius
var CUP = 20                      // cup radius
var V_MAX = 1000                  // ball speed at full power (px/s)
var PULL_MIN = 24, PULL_MAX = 220 // a drag shorter than PULL_MIN cancels the shot; PULL_MAX is full power
var DT = 1 / 240                  // simulation step (s): at most 5.8 px, less than the ball radius, so a wall never gets skipped
var GRASS = 300, SAND = 1800      // deceleration on grass and in sand (px/s^2)
var BOUNCE = 0.6                  // share of the speed kept after a wall
var CAP_V = 520                   // the cup keeps a ball slower than this (px/s); a faster one rolls over it
var REST_V = 12                   // slower than this and not pushed by a slope: the ball stops
var MAX_STEPS = 240 * 20          // 20 s of rolling at most
var DOT = 14                      // distance between the dots of a path

// ---- geometry ----
function inPoly(p, x, y) {
    var c = false, n = p.length
    for (var i = 0, j = n - 2; i < n; j = i, i += 2)
        if ((p[i + 1] > y) !== (p[j + 1] > y) && x < (p[j] - p[i]) * (y - p[i + 1]) / (p[j + 1] - p[i + 1]) + p[i]) c = !c
    return c
}
function inAny(list, x, y) {
    if (!list) return false
    for (var i = 0; i < list.length; i++) if (inPoly(list[i], x, y)) return true
    return false
}
// The wall edges of a hole as flat [ax, ay, dx, dy, dx*dx + dy*dy, ...]; kept on the hole object after the first call.
function edges(h) {
    if (h.edgeList) return h.edgeList
    var s = []
    for (var i = 0; i < h.wall.length; i++) {
        var p = h.wall[i], n = p.length
        for (var k = 0; k < n; k += 2) {
            var dx = p[(k + 2) % n] - p[k], dy = p[(k + 3) % n] - p[k + 1]
            s.push(p[k], p[k + 1], dx, dy, dx * dx + dy * dy)
        }
    }
    h.edgeList = s
    return s
}

// ---- the shot ----
// Rolls the ball from `from` (an [x, y]) at angle `ang` (radians) with `power` (0..1) and returns
//   pts      dots along the path (every DOT px, plus the first and last)
//   end      where the ball stops; the spot it started from after water or out of bounds; the cup when sunk
//   sunk, water (water or out of bounds: a stroke is added), bounces, near (closest approach to the cup)
// maxBounce stops the roll right after that many wall hits, maxLen after that many px of path (both used for the aim preview).
function simulate(h, from, ang, power, maxBounce, maxLen) {
    var sg = edges(h), ns = sg.length, bump = h.bump || [], nb = bump.length
    var x = from[0], y = from[1], v0 = V_MAX * power, vx = Math.cos(ang) * v0, vy = Math.sin(ang) * v0
    var cx = h.cup[0], cy = h.cup[1], cup2 = CUP * CUP, near2 = 1e12
    var pts = [[x, y]], px = x, py = y, bounces = 0, lastHit = -10, mb = maxBounce || 1e9, ml = maxLen || 1e9, len = 0
    var sunk = false, water = false, i, k
    for (i = 0; i < MAX_STEPS; i++) {
        x += vx * DT; y += vy * DT
        len += Math.sqrt(vx * vx + vy * vy) * DT
        if (len >= ml) { pts.push([x, y]); break }
        var hit = false
        for (k = 0; k < ns; k += 5) {
            var ax = sg[k], ay = sg[k + 1], dx = sg[k + 2], dy = sg[k + 3]
            var t = ((x - ax) * dx + (y - ay) * dy) / sg[k + 4]
            t = t < 0 ? 0 : t > 1 ? 1 : t
            var qx = x - ax - t * dx, qy = y - ay - t * dy, d2 = qx * qx + qy * qy
            if (d2 < BALL * BALL && d2 > 0) {
                var d = Math.sqrt(d2), nx = qx / d, ny = qy / d, vn = vx * nx + vy * ny
                x += nx * (BALL - d); y += ny * (BALL - d)
                if (vn < 0) { vx -= (1 + BOUNCE) * vn * nx; vy -= (1 + BOUNCE) * vn * ny; hit = true }
            }
        }
        for (k = 0; k < nb; k++) {
            var bx = x - bump[k][0], by = y - bump[k][1], r = bump[k][2] + BALL, e2 = bx * bx + by * by
            if (e2 < r * r && e2 > 0) {
                var e = Math.sqrt(e2), mx = bx / e, my = by / e, vm = vx * mx + vy * my
                x += mx * (r - e); y += my * (r - e)
                if (vm < 0) { vx -= (1 + BOUNCE) * vm * mx; vy -= (1 + BOUNCE) * vm * my; hit = true }
            }
        }
        if (hit) {
            if (i - lastHit > 3) bounces++
            lastHit = i
            if (bounces >= mb) { pts.push([x, y]); break }
        }
        if (inAny(h.water, x, y)) { water = true; pts.push([x, y]); break }
        var ex = x - cx, ey = y - cy, c2 = ex * ex + ey * ey
        if (c2 < near2) near2 = c2
        var s = Math.sqrt(vx * vx + vy * vy)
        if (c2 < cup2 && s < CAP_V) { sunk = true; x = cx; y = cy; pts.push([x, y]); break }
        var sx = 0, sy = 0
        if (h.slope) for (k = 0; k < h.slope.length; k++) if (inPoly(h.slope[k][0], x, y)) { sx += h.slope[k][1]; sy += h.slope[k][2] }
        vx += sx * DT; vy += sy * DT
        s = Math.sqrt(vx * vx + vy * vy)
        var f = inAny(h.sand, x, y) ? SAND : GRASS
        if (s < REST_V && Math.sqrt(sx * sx + sy * sy) <= f) { pts.push([x, y]); break }
        var keep = Math.max(0, s - f * DT) / s
        vx *= keep; vy *= keep
        if ((x - px) * (x - px) + (y - py) * (y - py) >= DOT * DOT) { pts.push([x, y]); px = x; py = y }
    }
    if (!sunk && !water && !inPoly(h.wall[0], x, y)) water = true      // out of bounds counts like water
    return { pts: pts, end: water ? [from[0], from[1]] : [x, y], sunk: sunk, water: water, bounces: bounces, near: Math.sqrt(near2) }
}

// The aim line: the first PREVIEW_LEN px of the roll or up to the first bounce, whichever ends first, and never its end in the cup.
var PREVIEW_LEN = 250
function preview(h, from, ang, power) {
    var r = simulate(h, from, ang, power, 1, PREVIEW_LEN), out = []
    for (var i = 0; i < r.pts.length; i++) {
        var dx = r.pts[i][0] - h.cup[0], dy = r.pts[i][1] - h.cup[1]
        if (dx * dx + dy * dy < CUP * CUP * 2.25) break
        out.push(r.pts[i])
    }
    return out
}

// The shot a drag makes: the ball is pulled back from `ball` to the pointer `ptr`. null when too short.
function pullShot(ball, ptr) {
    var dx = ball[0] - ptr[0], dy = ball[1] - ptr[1], len = Math.sqrt(dx * dx + dy * dy)
    if (len < PULL_MIN) return null
    return { ang: Math.atan2(dy, dx), power: Math.min(1, Math.max(0.06, len / PULL_MAX)) }
}

// ---- distance to the cup (steps of 20 px around walls and water), for hints ----
var CELL = 20, GX = Math.ceil(W / CELL), GY = Math.ceil(H / CELL)
function distMap(h) {
    if (h.dmap) return h.dmap
    var sg = edges(h), free = [], g = [], i, k, q = [], gx, gy
    for (gy = 0; gy < GY; gy++) for (gx = 0; gx < GX; gx++) {
        var x = gx * CELL + CELL / 2, y = gy * CELL + CELL / 2, ok = inPoly(h.wall[0], x, y) && !inAny(h.water, x, y)
        for (i = 1; ok && i < h.wall.length; i++) if (inPoly(h.wall[i], x, y)) ok = false
        for (k = 0; ok && k < sg.length; k += 5) {
            var t = Math.max(0, Math.min(1, ((x - sg[k]) * sg[k + 2] + (y - sg[k + 1]) * sg[k + 3]) / sg[k + 4]))
            var qx = x - sg[k] - t * sg[k + 2], qy = y - sg[k + 1] - t * sg[k + 3]
            if (qx * qx + qy * qy < 13 * 13) ok = false
        }
        free.push(ok); g.push(-1)
    }
    var start = Math.floor(h.cup[1] / CELL) * GX + Math.floor(h.cup[0] / CELL)
    g[start] = 0; q.push(start)
    for (i = 0; i < q.length; i++) {
        var c = q[i], cx = c % GX, cy = Math.floor(c / GX), nb = [cx > 0 ? c - 1 : -1, cx < GX - 1 ? c + 1 : -1, cy > 0 ? c - GX : -1, cy < GY - 1 ? c + GX : -1]
        for (k = 0; k < 4; k++) if (nb[k] >= 0 && free[nb[k]] && g[nb[k]] < 0) { g[nb[k]] = g[c] + 1; q.push(nb[k]) }
    }
    h.dmap = g
    return g
}
// Steps from (x, y) to the cup, 999 if the spot is walled in.
function walk(h, x, y) {
    var g = distMap(h), gx = Math.floor(x / CELL), gy = Math.floor(y / CELL), best = 999
    for (var dy = -1; dy <= 1; dy++) for (var dx = -1; dx <= 1; dx++) {
        var ax = gx + dx, ay = gy + dy
        if (ax >= 0 && ay >= 0 && ax < GX && ay < GY && g[ay * GX + ax] >= 0) best = Math.min(best, g[ay * GX + ax])
    }
    return best
}

// How good a shot's result is for the hint: lower is better.
function shotScore(h, res) {
    if (res.sunk) return -1000
    if (res.water) return 1000
    return walk(h, res.end[0], res.end[1]) + (inAny(h.sand, res.end[0], res.end[1]) ? 6 : 0)
}

// A suggested shot from `from`: a coarse sweep of angles and powers, then a finer one around the best few.
// Returns { ang, power, res } (res is the simulated result).
function bestShot(h, from) {
    var powers = [0.25, 0.4, 0.55, 0.7, 0.85, 1], cand = [], a, p, i, res
    for (a = 0; a < 120; a++) for (p = 0; p < powers.length; p++) {
        var ang = a * Math.PI / 60
        res = simulate(h, from, ang, powers[p])
        cand.push({ ang: ang, power: powers[p], res: res, sc: shotScore(h, res) })
    }
    cand.sort(function (u, w) { return u.sc - w.sc })
    var top = [], best = null
    for (i = 0; i < cand.length && top.length < 4; i++) {
        var dup = false
        for (var k = 0; k < top.length; k++) if (Math.abs(Math.atan2(Math.sin(cand[i].ang - top[k].ang), Math.cos(cand[i].ang - top[k].ang))) < 0.15) dup = true
        if (!dup) top.push(cand[i])
    }
    for (i = 0; i < top.length; i++) {
        if (!best || top[i].sc < best.sc) best = top[i]
        for (var da = -6; da <= 6; da++) for (var dp = -5; dp <= 5; dp++) {
            var ang2 = top[i].ang + da * Math.PI / 360, pw = Math.min(1, Math.max(0.1, top[i].power + dp * 0.02))
            res = simulate(h, from, ang2, pw)
            var sc = shotScore(h, res)
            if (sc < best.sc) best = { ang: ang2, power: pw, res: res, sc: sc }
        }
    }
    return { ang: best.ang, power: best.power, res: best.res }
}

// ---- the round ----
var MAX_PLAYERS = 4
// Hole numbers (0-based) of a round: "front" 1-9, "back" 10-18, anything else all 18.
function holeList(mode) {
    var a = [], from = mode === "back" ? 9 : 0, to = mode === "front" ? 9 : 18
    for (var i = from; i < to; i++) a.push(i)
    return a
}
function copy(g) { return JSON.parse(JSON.stringify(g)) }
// A new round of the given holes for np players, everyone playing each hole in turn.
// sc[player][k] is the strokes on the k-th hole of the list, -1 until played; n strokes so far this turn.
function newRound(holes, list, np) {
    var sc = []
    for (var p = 0; p < np; p++) { sc.push([]); for (var i = 0; i < list.length; i++) sc[p].push(-1) }
    return { list: list, np: np, hi: 0, cur: 0, sc: sc, ball: holes[list[0]].tee.slice(), n: 0, fin: false, over: false, hinted: false, hints: 0, last: "" }
}
// Applies a simulated shot: returns { g: new round, ev: "rest" | "water" | "sunk" | "pickup" }.
// Water adds a stroke and leaves the ball where it was. A hole ends when it is sunk, or after maxS strokes (picked up, scores maxS).
function takeShot(g, res, maxS) {
    var o = copy(g), ev = "rest"
    o.n++
    if (res.water) { o.n++; ev = "water" } else o.ball = res.end.slice()
    if (res.sunk) ev = "sunk"
    else if (o.n >= maxS) ev = "pickup"
    if (ev === "sunk" || ev === "pickup") { o.n = Math.min(o.n, maxS); o.sc[o.cur][o.hi] = o.n; o.fin = true }
    o.last = ev
    return { g: o, ev: ev }
}
// After a finished hole: the next player's turn at it, or the first player's turn at the next hole, or the end of the round.
function advance(g, holes) {
    var o = copy(g)
    if (!o.fin) return o
    o.fin = false; o.n = 0; o.hinted = false; o.last = ""
    if (o.cur + 1 < o.np) o.cur++
    else if (o.hi + 1 < o.list.length) { o.cur = 0; o.hi++ }
    else { o.over = true; return o }
    o.ball = holes[o.list[o.hi]].tee.slice()
    return o
}
function lastPlayerDone(g) { return g.fin && g.cur === g.np - 1 }
// Strokes of one player over the holes played so far.
function total(g, p) {
    var s = 0
    for (var i = 0; i < g.list.length; i++) if (g.sc[p][i] > 0) s += g.sc[p][i]
    return s
}
// Par of the holes that player has played so far.
function parSoFar(g, p, holes) {
    var s = 0
    for (var i = 0; i < g.list.length; i++) if (g.sc[p][i] > 0) s += holes[g.list[i]].par
    return s
}
// "E", "+3" or "-2" for strokes against par.
function vsPar(strokes, par) { var d = strokes - par; return d === 0 ? "E" : d > 0 ? "+" + d : String(d) }

// Which holes mode a list of holes is: "front", "back" or "all".
function modeOf(list) { return list.length === 18 ? "all" : list[0] === 0 ? "front" : "back" }

// Adds a finished round to the record { best: {front, back, all}, rounds }: the lowest total of any player per holes mode.
// A round that used the Hint button counts as played but never as a best.
function recordRound(rec, g) {
    var mode = modeOf(g.list)
    var r = { best: {}, rounds: ((rec && rec.rounds) || 0) + 1 }, b = (rec && rec.best) || {}
    for (var k in b) r.best[k] = b[k]
    if (g.hints > 0) return r
    for (var p = 0; p < g.np; p++) { var t = total(g, p); if (!(r.best[mode] > 0) || t < r.best[mode]) r.best[mode] = t }
    return r
}
function validRecord(o) {
    if (!o || typeof o !== "object" || Array.isArray(o)) return false
    if (typeof o.rounds !== "number" || !o.best || typeof o.best !== "object") return false
    for (var k in o.best) if (!(o.best[k] > 0)) return false
    return true
}

// Is a saved round usable?
function validRound(g, holes) {
    if (!g || typeof g !== "object" || !Array.isArray(g.list) || !Array.isArray(g.sc) || !Array.isArray(g.ball)) return false
    if (g.list.length !== 9 && g.list.length !== 18) return false
    for (var i = 0; i < g.list.length; i++) if (!(g.list[i] >= 0 && g.list[i] < holes.length && Math.floor(g.list[i]) === g.list[i])) return false
    if (!(g.np >= 1 && g.np <= MAX_PLAYERS && Math.floor(g.np) === g.np) || g.sc.length !== g.np) return false
    for (var p = 0; p < g.np; p++) {
        if (!Array.isArray(g.sc[p]) || g.sc[p].length !== g.list.length) return false
        for (var k = 0; k < g.list.length; k++) if (!(g.sc[p][k] >= -1 && g.sc[p][k] <= 10 && Math.floor(g.sc[p][k]) === g.sc[p][k])) return false
    }
    if (!(g.hi >= 0 && g.hi < g.list.length && Math.floor(g.hi) === g.hi) || !(g.cur >= 0 && g.cur < g.np && Math.floor(g.cur) === g.cur)) return false
    if (!(g.n >= 0 && g.n <= 10 && Math.floor(g.n) === g.n) || g.over === true) return false
    if (g.hints !== undefined && !(g.hints >= 0 && g.hints <= 999 && Math.floor(g.hints) === g.hints)) return false
    return g.ball.length === 2 && g.ball[0] >= 0 && g.ball[0] <= W && g.ball[1] >= 0 && g.ball[1] <= H
}

if (typeof module !== "undefined") module.exports = { W: W, H: H, MAX_PLAYERS: MAX_PLAYERS, BALL: BALL, CUP: CUP, PULL_MIN: PULL_MIN, PULL_MAX: PULL_MAX, V_MAX: V_MAX, CAP_V: CAP_V,
    inPoly: inPoly, inAny: inAny, simulate: simulate, preview: preview, PREVIEW_LEN: PREVIEW_LEN, pullShot: pullShot, walk: walk, shotScore: shotScore, bestShot: bestShot,
    holeList: holeList, modeOf: modeOf, newRound: newRound, takeShot: takeShot, advance: advance, lastPlayerDone: lastPlayerDone, total: total, parSoFar: parSoFar,
    vsPar: vsPar, recordRound: recordRound, validRecord: validRecord, validRound: validRound }
