.pragma library
// Paper Racing: the graph-paper vector race. Dots are the grid crossings x 0..GW, y 0..GH.
// A car has a position and a velocity; a turn moves it to position + velocity + (-1/0/+1, -1/0/+1).
// The track is a closed centre line (a few corners rounded off) and a width: a point is on the track when it is
// within half the width of the line. Cars start on the finish line (x = X0) and drive towards +x.
var GW = 32, GH = 40
var RES = 4                 // raster points per cell (the on-track test is a lookup)
var STEP = 0.25             // distance between centre line samples
var MAXV = 12               // largest velocity component the search will consider
var COLS = GW + 1

// A track is a width w and the corners of its centre line, each with the radius it is rounded to: [x, y, r].
// The first two corners are the bottom of the page and the straight between them is where the cars start (going right).
var TRACKS = [
    { id: "oval", w: 7.6, v: [[5, 35, 7], [27, 35, 7], [27, 6, 7], [5, 6, 7]] },
    { id: "bean", w: 7, v: [[5, 35, 4.5], [27, 35, 6], [27, 5, 6], [5, 5, 5], [5, 13, 4.5], [10, 18, 4.5], [10, 23, 4.5], [5, 28, 4.5]] },
    { id: "wedge", w: 7, v: [[4, 35, 5.5], [28, 35, 5.5], [16, -5, 5.5]] },
    { id: "slot", w: 7, v: [[5, 35, 4.5], [27, 35, 6], [27, 4.5, 6], [5, 4.5, 4.5], [5, 14.5, 4.5], [18, 14.5, 4.5], [18, 25, 4.5], [5, 25, 4.5]] },
    { id: "waist", w: 7, v: [[5, 35, 5], [27, 35, 5], [27, 27, 5], [21, 20.5, 5], [27, 14, 5], [27, 5, 5], [5, 5, 5], [5, 14, 5], [11, 20.5, 5], [5, 27, 5]] },
    { id: "kite", w: 7, v: [[5, 35, 5], [24, 35, 5], [28, 17, 5], [14, 3, 5], [4, 15, 5]] },
    { id: "drop", w: 7.6, v: [[9, 35, 5], [27, 35, 7], [27, 5, 7], [5, 18, 5]] },
    { id: "elbow", w: 7, v: [[5, 35, 5], [27, 35, 5], [27, 22, 5], [16, 22, 5], [16, 5, 5], [5, 5, 5]] }
]
var RANDOM = "r"
var START_STRAIGHT = 6      // least length of the straight the cars start on

function mulberry(seed) {
    var a = seed >>> 0
    return function () {
        a = (a + 0x6D2B79F5) >>> 0
        var t = a
        t = Math.imul(t ^ (t >>> 15), t | 1)
        t ^= t + Math.imul(t ^ (t >>> 7), t | 61)
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296
    }
}

function dist(a, b) { return Math.sqrt((a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1])) }

// The closed centre line through the corners (each rounded to its radius) as evenly spaced samples, STEP apart,
// and x0, the middle of the start straight. null when two rounded corners overlap or the start straight is too short.
function centreLine(v) {
    var n = v.length, arcs = [], raw = [], i, s
    for (i = 0; i < n; i++) {
        var a = v[(i + n - 1) % n], b = v[i], c = v[(i + 1) % n], l1 = dist(a, b), l2 = dist(b, c)
        var d1 = [(b[0] - a[0]) / l1, (b[1] - a[1]) / l1], d2 = [(c[0] - b[0]) / l2, (c[1] - b[1]) / l2]
        var turn = Math.acos(Math.max(-1, Math.min(1, d1[0] * d2[0] + d1[1] * d2[1]))), t = b[2] * Math.tan(turn / 2)
        var sg = d1[0] * d2[1] - d1[1] * d2[0] > 0 ? 1 : -1, p1 = [b[0] - d1[0] * t, b[1] - d1[1] * t]
        arcs.push({ t: t, turn: turn, r: b[2], sg: sg, p1: p1, p2: [b[0] + d2[0] * t, b[1] + d2[1] * t],
                    c: [p1[0] - d1[1] * sg * b[2], p1[1] + d1[0] * sg * b[2]] })
    }
    for (i = 0; i < n; i++) if (!(arcs[i].t + arcs[(i + 1) % n].t + (i === 0 ? START_STRAIGHT : 0.5) <= dist(v[i], v[(i + 1) % n]))) return null
    for (i = 0; i < n; i++) {
        var A = arcs[i], B = arcs[(i + 1) % n], a0 = Math.atan2(A.p1[1] - A.c[1], A.p1[0] - A.c[0]), k = Math.ceil(A.r * A.turn / STEP), m = Math.ceil(dist(A.p2, B.p1) / STEP)
        for (s = 0; s < k; s++) raw.push([A.c[0] + A.r * Math.cos(a0 + A.sg * A.turn * s / k), A.c[1] + A.r * Math.sin(a0 + A.sg * A.turn * s / k)])
        for (s = 0; s < m; s++) raw.push([A.p2[0] + (B.p1[0] - A.p2[0]) * s / m, A.p2[1] + (B.p1[1] - A.p2[1]) * s / m])
    }
    var cum = [0]
    for (i = 1; i <= raw.length; i++) {
        var a = raw[i - 1], b = raw[i % raw.length]
        cum.push(cum[i - 1] + Math.sqrt(Math.pow(b[0] - a[0], 2) + Math.pow(b[1] - a[1], 2)))
    }
    var total = cum[raw.length], N = Math.round(total / STEP), out = [], j = 0
    for (i = 0; i < N; i++) {
        var d = i * total / N
        while (cum[j + 1] < d) j++
        var f = (d - cum[j]) / (cum[j + 1] - cum[j]), q = raw[j], r = raw[(j + 1) % raw.length]
        out.push([q[0] + (r[0] - q[0]) * f, q[1] + (r[1] - q[1]) * f])
    }
    return { cl: out, x0: Math.round((arcs[0].p2[0] + arcs[1].p1[0]) / 2) }
}

// Does the centre line (with the track's half width) fit the grid and keep clear of itself? Sharp corners are
// ruled out by the corner radii, which are at least hw + 0.5.
function geomOk(cl, hw) {
    var N = cl.length, i, j, k
    for (i = 0; i < N; i++) if (cl[i][0] < hw + 0.3 || cl[i][0] > GW - hw - 0.3 || cl[i][1] < hw + 0.3 || cl[i][1] > GH - hw - 0.3) return false
    var far = Math.PI * (hw + 0.5) / STEP            // samples apart along the line that count as a different stretch
    for (i = 0; i < N; i += 4) for (j = i + 4; j < N; j += 4) {
        k = Math.min(j - i, N - (j - i))
        if (k > far && dist(cl[i], cl[j]) < 2 * hw + 1.5) return false
    }
    return true
}

// A random closed circuit: a start straight on the bottom, then 3 to 6 corners round the page, in a random width.
function randomTrack(seed) {
    var rnd = mulberry(seed), w = rnd() < 0.5 ? 7 : 7.6, hw = w / 2, Y = 35, cx = 16, cy = 19
    function rad() { return hw + 0.8 + rnd() * 1.8 }
    var x0 = 4 + Math.floor(rnd() * 6), x1 = 28 - Math.floor(rnd() * 6), v = [[x0, Y, rad()], [x1, Y, rad()]], m = 4 + Math.floor(rnd() * 4)
    var a1 = Math.atan2(Y - cy, x1 - cx), sweep = Math.atan2(Y - cy, x0 - cx) - 2 * Math.PI - a1
    for (var k = 0; k < m; k++) {
        var an = a1 + sweep * (k + 0.5 + (rnd() - 0.5) * 0.7) / m, rho = 0.4 + 0.6 * rnd()
        v.push([Math.round((cx + 12.5 * rho * Math.cos(an)) * 2) / 2, Math.round((cy + 16.5 * rho * Math.sin(an)) * 2) / 2, rad()])
    }
    return { w: w, v: v }
}

// Builds a track (centre line, on-track raster, progress of every dot). For the random track the seed is moved
// on to the next one that makes a valid circuit; tr.seed is the seed that worked. null for an unknown id.
function buildTrack(id, seed) {
    var def = null, line = null, tries = 0, i, j, k
    if (id === RANDOM) {
        for (; tries < 500 && !line; tries++) { def = randomTrack(seed + tries); line = centreLine(def.v); if (line && !geomOk(line.cl, def.w / 2)) line = null }
        if (!line) return buildTrack(TRACKS[0].id, 0)
        seed += tries - 1
    } else {
        for (i = 0; i < TRACKS.length; i++) if (TRACKS[i].id === id) def = TRACKS[i]
        if (!def) return null
        line = centreLine(def.v)
    }
    var cl = line.cl, hw = def.w / 2, N = cl.length, RW = GW * RES + 1, RH = GH * RES + 1, ok = []
    for (i = 0; i < RW * RH; i++) ok.push(0)
    var rr = Math.ceil(hw * RES)
    for (k = 0; k < N; k++) {
        var cx = Math.round(cl[k][0] * RES), cy = Math.round(cl[k][1] * RES)
        for (j = Math.max(0, cy - rr); j <= Math.min(RH - 1, cy + rr); j++) for (i = Math.max(0, cx - rr); i <= Math.min(RW - 1, cx + rr); i++) {
            var dx = i / RES - cl[k][0], dy = j / RES - cl[k][1]
            if (dx * dx + dy * dy <= (hw + 0.01) * (hw + 0.01)) ok[j * RW + i] = 1
        }
    }
    var L = N * STEP, prog = []
    for (j = 0; j <= GH; j++) for (i = 0; i <= GW; i++) {
        var p = -1
        if (ok[j * RES * RW + i * RES]) {
            var bd = 1e9
            for (k = 0; k < N; k++) { var d2 = (cl[k][0] - i) * (cl[k][0] - i) + (cl[k][1] - j) * (cl[k][1] - j); if (d2 < bd) { bd = d2; p = k } }
            p *= STEP
        }
        prog.push(p)
    }
    var X0 = line.x0, Y0 = def.v[0][1]
    return { id: id, seed: seed, w: def.w, hw: hw, v: def.v, cl: cl, N: N, L: L, ok: ok, RW: RW, RH: RH, prog: prog,
             X0: X0, Y0: Y0, p0: prog[Y0 * COLS + X0] }
}

function onTrack(tr, x, y) {
    var i = Math.round(x * RES), j = Math.round(y * RES)
    return i >= 0 && j >= 0 && i < tr.RW && j < tr.RH && tr.ok[j * tr.RW + i] === 1
}

// Does the straight move stay on the track the whole way?
function segOk(tr, x0, y0, x1, y1) {
    var n = Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)) * 3), k
    if (n === 0) return onTrack(tr, x0, y0)
    for (k = 0; k <= n; k++) if (!onTrack(tr, x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n)) return false
    return true
}

// +1 when the move arrives on or past the finish line (x = X0) from behind it, -1 when it goes back over it, else 0.
// Only the stretch of line across the track counts. t is how far along the move the line is.
function crossing(tr, x0, y0, x1, y1) {
    var fwd = x0 < tr.X0 && x1 >= tr.X0, back = x0 >= tr.X0 && x1 < tr.X0
    if (!fwd && !back) return { dir: 0, t: 0 }
    var t = (tr.X0 - x0) / (x1 - x0), y = y0 + t * (y1 - y0)
    if (Math.abs(y - tr.Y0) > tr.hw + 1) return { dir: 0, t: 0 }
    return { dir: fwd ? 1 : -1, t: t }
}

// The start dots on the finish line for n cars, two cells apart and centred on the track.
function startSlots(tr, n) {
    var out = []
    for (var k = 0; k < n; k++) out.push([tr.X0, tr.Y0 + Math.round((k - (n - 1) / 2) * 2)])
    return out
}

function wrap(d, L) { return d > L / 2 ? d - L : d < -L / 2 ? d + L : d }

// Distance along the circuit from the start line, counting laps (a little behind the line is slightly negative).
function distance(tr, car) {
    var rel = (tr.prog[car.y * COLS + car.x] - tr.p0 + 0.5 + tr.L) % tr.L - 0.5
    return car.laps * tr.L + rel
}

// o: { laps, humans: [bool per car], crash: "restart" | "out", penalty }
function newRace(tr, o) {
    var slots = startSlots(tr, o.humans.length), cars = []
    for (var i = 0; i < o.humans.length; i++)
        cars.push({ x: slots[i][0], y: slots[i][1], vx: 0, vy: 0, human: o.humans[i], trail: [[slots[i][0], slots[i][1]]], crashes: [],
                    laps: 0, maxLaps: 0, turns: 0, lapStart: 0, bestLap: 0, skip: 0, out: false, fin: -1 })
    return { track: tr.id, seed: tr.seed, laps: o.laps, crash: o.crash, penalty: o.penalty, cars: cars, cur: 0, round: 0, over: false }
}

function active(c) { return !c.out && c.fin < 0 }

function occupied(S, x, y, except) {
    for (var i = 0; i < S.cars.length; i++) if (i !== except && active(S.cars[i]) && S.cars[i].x === x && S.cars[i].y === y) return true
    return false
}

// The nine dots around the momentum point for the car to move: st is "ok", "crash" or "taken" (another car is there).
function cands(tr, S) {
    var c = S.cars[S.cur], out = []
    for (var ay = -1; ay <= 1; ay++) for (var ax = -1; ax <= 1; ax++) {
        var x = c.x + c.vx + ax, y = c.y + c.vy + ay, st = "ok"
        if (occupied(S, x, y, S.cur)) st = "taken"
        else if (x < 0 || y < 0 || x > GW || y > GH || !segOk(tr, c.x, c.y, x, y)) st = "crash"
        out.push({ x: x, y: y, st: st })
    }
    return out
}

function clone(S) { return JSON.parse(JSON.stringify(S)) }

function roundOver(S) {
    var any = false, human = false
    for (var i = 0; i < S.cars.length; i++) {
        var c = S.cars[i]
        if (c.fin >= 0) return true
        if (active(c)) { any = true; if (c.human) human = true }
    }
    return !any || !human
}

// Hands the turn to the next car that can move; cars with lost turns spend one and are passed over.
function advance(S) {
    for (;;) {
        S.cur++
        if (S.cur >= S.cars.length) {
            S.cur = 0; S.round++
            if (roundOver(S)) { S.over = true; return }
        }
        var c = S.cars[S.cur]
        if (!active(c)) continue
        if (c.skip > 0) { c.skip--; c.turns++; continue }
        return
    }
}

// Moves the current car to the dot (x, y). Returns { S, crash, out, lap (turns of a new lap, else 0), fin } or null when
// that move is not allowed (not one of the nine dots, or another car is there).
function play(tr, S, x, y) {
    var cs = cands(tr, S), pick = null
    for (var i = 0; i < cs.length; i++) if (cs[i].x === x && cs[i].y === y) pick = cs[i]
    if (!pick || pick.st === "taken") return null
    var N = clone(S), c = N.cars[N.cur], ev = { crash: false, out: false, lap: 0, fin: false, who: N.cur }
    c.turns++
    if (pick.st === "crash") {
        ev.crash = true
        c.crashes.push([x, y]); c.vx = 0; c.vy = 0
        if (N.crash === "out") { c.out = true; ev.out = true } else c.skip = N.penalty
    } else {
        var cr = crossing(tr, c.x, c.y, x, y)
        c.vx = x - c.x; c.vy = y - c.y; c.x = x; c.y = y; c.trail.push([x, y])
        c.laps += cr.dir
        if (c.laps > c.maxLaps) {
            c.maxLaps = c.laps
            var lt = c.turns - c.lapStart
            c.lapStart = c.turns
            ev.lap = lt
            if (!c.bestLap || lt < c.bestLap) c.bestLap = lt
            if (c.laps >= N.laps) { c.fin = c.turns - 1 + cr.t; ev.fin = true }
        }
    }
    advance(N)
    return { S: N, ev: ev }
}

// Car numbers best first: finishers by time, then the others by distance driven, cars that crashed out last.
function ranking(tr, S) {
    var idx = S.cars.map(function (c, i) { return i })
    function key(i) { var c = S.cars[i]; return c.fin >= 0 ? [0, c.fin] : c.out ? [2, -distance(tr, c)] : [1, -distance(tr, c)] }
    idx.sort(function (a, b) { var ka = key(a), kb = key(b); return ka[0] - kb[0] || ka[1] - kb[1] })
    return idx
}

// Can the car stop by braking straight (one less in each direction every turn) without leaving the track?
function canStop(tr, x, y, vx, vy) {
    for (var k = 0; k < 16; k++) {
        if (vx === 0 && vy === 0) return true
        vx -= vx > 0 ? 1 : vx < 0 ? -1 : 0; vy -= vy > 0 ? 1 : vy < 0 ? -1 : 0
        if (!segOk(tr, x, y, x + vx, y + vy)) return false
        x += vx; y += vy
    }
    return false
}

// Computer levels: search depth (turns ahead), cars kept per turn, time budget (ms), check that it can still stop,
// and how often the easy one just plays any safe move.
var LEVELS = [{ depth: 2, width: 12, ms: 150, brake: false, slip: 0.4 },
              { depth: 6, width: 40, ms: 450, brake: true, slip: 0 },
              { depth: 30, width: 300, ms: 1000, brake: true, slip: 0 }]

// Breadth-first search over (position, velocity) states, keeping the best `width` states of every turn ahead, ranked by
// distance gained along the track plus the speed of the last move. Goes deeper turn by turn until the budget is spent
// (or a state crosses the finish for good). Returns { x, y, plan: [[x, y], ...] } for the current car, or null when
// every move crashes. plan is the line it expects to drive after the first dot.
function search(tr, S, level, ms, rnd) {
    var P = LEVELS[level], c = S.cars[S.cur], t0 = Date.now(), budget = ms || P.ms, r = rnd || Math.random
    if (P.slip > 0 && r() < P.slip) {
        var safe = cands(tr, S).filter(function (m) { return m.st === "ok" })
        if (safe.length) { var pk = safe[Math.floor(r() * safe.length)]; return { x: pk.x, y: pk.y, plan: [] } }
    }
    var taken = {}, i, ax, ay
    for (i = 0; i < S.cars.length; i++) if (i !== S.cur && active(S.cars[i])) taken[S.cars[i].x * 64 + S.cars[i].y] = true
    var beam = [{ x: c.x, y: c.y, vx: c.vx, vy: c.vy, g: 0, d: 0, net: c.laps, par: null }], deepest = null
    for (var depth = 1; depth <= P.depth; depth++) {
        var next = [], seen = {}, late = false, done = null
        for (i = 0; i < beam.length && !late; i++) {
            var n = beam[i]
            for (ay = -1; ay <= 1; ay++) for (ax = -1; ax <= 1; ax++) {
                var vx = n.vx + ax, vy = n.vy + ay
                if (Math.abs(vx) > MAXV || Math.abs(vy) > MAXV) continue
                var x = n.x + vx, y = n.y + vy
                if (depth === 1 && taken[x * 64 + y]) continue
                if (x < 0 || y < 0 || x > GW || y > GH || !segOk(tr, n.x, n.y, x, y)) continue
                var key = ((x * 64 + y) * 64 + vx + 32) * 64 + vy + 32
                var dp = wrap(tr.prog[y * COLS + x] - tr.prog[n.y * COLS + n.x], tr.L), cr = crossing(tr, n.x, n.y, x, y)
                var ch = { x: x, y: y, vx: vx, vy: vy, g: n.g + dp, d: dp, net: n.net + cr.dir, par: n, t: cr.t }
                if (ch.net >= S.laps && cr.dir > 0) { if (!done || cr.t < done.t) done = ch; continue }
                if (seen[key] && seen[key].g >= ch.g) continue
                if (P.brake && (Math.abs(vx) > 2 || Math.abs(vy) > 2) && !canStop(tr, x, y, vx, vy)) continue
                seen[key] = ch
            }
            if (depth > 1 && Date.now() - t0 > budget) late = true
        }
        if (done) { deepest = done; break }
        if (late) break
        for (var k in seen) next.push(seen[k])
        if (!next.length) break
        next.sort(function (a, b) { return (b.g + 0.8 * b.d) - (a.g + 0.8 * a.d) })
        beam = next.slice(0, P.width); deepest = beam[0]
    }
    if (!deepest) return null
    var path = []
    for (var q = deepest; q.par; q = q.par) path.push(q)
    path.reverse()
    return { x: path[0].x, y: path[0].y, plan: path.slice(1).map(function (p) { return [p.x, p.y] }) }
}

// The nine-dot choice the computer makes when every dot crashes: keep the car as it is.
function crashMove(tr, S) {
    var c = S.cars[S.cur], cs = cands(tr, S).filter(function (m) { return m.st !== "taken" })
    for (var i = 0; i < cs.length; i++) if (cs[i].x === c.x + c.vx && cs[i].y === c.y + c.vy) return cs[i]
    return cs[0]
}

function isInt(v, lo, hi) { return typeof v === "number" && Math.floor(v) === v && v >= lo && v <= hi }

// Is a saved race sane (so loading it can't break the game)?
function validRace(S) {
    if (!S || typeof S !== "object" || S.over) return false
    if (!(S.track === RANDOM || TRACKS.some(function (t) { return t.id === S.track })) || !isInt(S.seed, 0, 1e9)) return false
    if (!isInt(S.laps, 1, 3) || (S.crash !== "restart" && S.crash !== "out") || !isInt(S.penalty, 1, 3) || !isInt(S.round, 0, 5000)) return false
    if (!Array.isArray(S.cars) || S.cars.length < 2 || S.cars.length > 4 || !isInt(S.cur, 0, S.cars.length - 1)) return false
    var tr = buildTrack(S.track, S.seed)
    if (!tr || tr.seed !== S.seed) return false
    return S.cars.every(function (c) {
        return c && isInt(c.x, 0, GW) && isInt(c.y, 0, GH) && isInt(c.vx, -30, 30) && isInt(c.vy, -30, 30) && typeof c.human === "boolean" && onTrack(tr, c.x, c.y) &&
            isInt(c.laps, -3, 3) && isInt(c.maxLaps, 0, 3) && isInt(c.turns, 0, 5000) && isInt(c.lapStart, 0, 5000) && isInt(c.bestLap, 0, 5000) && isInt(c.skip, 0, 3) &&
            typeof c.out === "boolean" && typeof c.fin === "number" && Array.isArray(c.trail) && c.trail.length >= 1 && c.trail.length < 5000 &&
            c.trail.every(function (p) { return Array.isArray(p) && isInt(p[0], 0, GW) && isInt(p[1], 0, GH) }) &&
            Array.isArray(c.crashes) && c.crashes.every(function (p) { return Array.isArray(p) && isInt(p[0], -30, GW + 30) && isInt(p[1], -30, GH + 30) })
    })
}

// Is the saved record sane? { w, l, best: { trackId: fewest turns for a lap } }
function validRec(r) {
    return !!r && typeof r === "object" && isInt(r.w, 0, 1e6) && isInt(r.l, 0, 1e6) && !!r.best && typeof r.best === "object" &&
        Object.keys(r.best).every(function (k) { return isInt(r.best[k], 1, 5000) })
}

if (typeof module !== "undefined") module.exports = { GW: GW, GH: GH, TRACKS: TRACKS, RANDOM: RANDOM, LEVELS: LEVELS, centreLine: centreLine, geomOk: geomOk, buildTrack: buildTrack,
    onTrack: onTrack, segOk: segOk, crossing: crossing, startSlots: startSlots, distance: distance, newRace: newRace, cands: cands, play: play,
    ranking: ranking, search: search, crashMove: crashMove, canStop: canStop, validRace: validRace, validRec: validRec, mulberry: mulberry }
