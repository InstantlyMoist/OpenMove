const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const M = load("MiniGolf")
const HOLES = load("MiniGolfHoles").HOLES
const GS = load("GameSave")

const deg = Math.PI / 180
const POWERS = []
for (let p = 0.15; p < 1.001; p += 0.05) POWERS.push(Math.round(p * 100) / 100)

// Searches for a way to sink a hole: every angle (1 degree) and power from a spot, refining the near misses;
// when nothing sinks, the best-placed stops become the next spots. Returns the shots, or null within maxStrokes.
function solve(h, maxStrokes) {
    let frontier = [{ pos: h.tee, shots: [] }]
    for (let stroke = 1; stroke <= maxStrokes; stroke++) {
        const next = [], seen = new Set()
        for (const st of frontier) {
            const near = []
            const stops = []
            for (let a = 0; a < 360; a++) for (const p of POWERS) {
                const r = M.simulate(h, st.pos, a * deg, p)
                if (r.sunk) return st.shots.concat([{ ang: a * deg, power: p, res: r }])
                if (!r.water) { near.push({ a: a, p: p, near: r.near }); stops.push({ end: r.end, ang: a * deg, power: p }) }
            }
            near.sort((u, w) => u.near - w.near)
            for (const c of near.slice(0, 8)) for (let da = -15; da <= 15; da++) for (let dp = -6; dp <= 6; dp++) {
                const ang = c.a * deg + da * 0.1 * deg, pw = Math.min(1, Math.max(0.05, c.p + dp * 0.005))
                const r = M.simulate(h, st.pos, ang, pw)
                if (r.sunk) return st.shots.concat([{ ang: ang, power: pw, res: r }])
            }
            stops.sort((u, w) => M.walk(h, u.end[0], u.end[1]) - M.walk(h, w.end[0], w.end[1]))
            for (const s of stops) {
                const key = Math.floor(s.end[0] / 40) + "," + Math.floor(s.end[1] / 40)
                if (seen.has(key)) continue
                seen.add(key)
                next.push({ pos: s.end, shots: st.shots.concat([{ ang: s.ang, power: s.power }]) })
                if (next.length >= 10) break
            }
        }
        frontier = next
    }
    return null
}

// Plays the shots again from the tee, the way the game does, and returns the strokes used (water adds one) or -1.
function replay(h, shots) {
    let pos = h.tee, strokes = 0
    for (const s of shots) {
        const r = M.simulate(h, pos, s.ang, s.power)
        strokes += r.water ? 2 : 1
        if (r.sunk) return strokes
        if (!r.water) pos = r.end
    }
    return -1
}

test("18 holes with sane data", () => {
    assert.equal(HOLES.length, 18)
    for (const [i, h] of HOLES.entries()) {
        assert.ok(h.par >= 2 && h.par <= 5, "par " + i)
        for (const pt of [h.tee, h.cup]) {
            assert.ok(M.inPoly(h.wall[0], pt[0], pt[1]), "tee and cup inside the fairway " + i)
            for (const o of h.wall.slice(1)) assert.ok(!M.inPoly(o, pt[0], pt[1]), "tee and cup outside obstacles " + i)
            assert.ok(!M.inAny(h.water, pt[0], pt[1]), "tee and cup dry " + i)
        }
        assert.ok(M.walk(h, h.tee[0], h.tee[1]) < 999, "a way from the tee to the cup " + i)
    }
})

test("every hole can be sunk within par + 2", { timeout: 600000 }, () => {
    for (const [i, h] of HOLES.entries()) {
        const shots = solve(h, h.par + 2)
        assert.ok(shots, "hole " + (i + 1) + " not solved")
        const used = replay(h, shots)
        assert.ok(used > 0 && used <= h.par + 2, "hole " + (i + 1) + " replay " + used)
        if (process.env.GOLF_PAR) console.log("hole", i + 1, "par", h.par, "found", used, shots.map(s => [Math.round(s.ang / deg), s.power]))
    }
})

// ---- the physics, on small made-up holes ----
const box = (extra) => Object.assign({ par: 2, tee: [100, 500], cup: [800, 900], wall: [[20, 20, 840, 20, 840, 980, 20, 980]] }, extra)

test("a ball rolls v^2 / 2a on grass and stops", () => {
    const h = box({})
    const r = M.simulate(h, [100, 500], 0, 0.5)         // 500 px/s
    assert.ok(!r.sunk && !r.water)
    assert.ok(Math.abs(r.end[0] - 100 - 500 * 500 / 600) < 8, "rolled " + (r.end[0] - 100))
    assert.ok(Math.abs(r.end[1] - 500) < 0.001)
})

test("walls bounce the ball at the mirrored angle, angled ones too", () => {
    // the slanted side of this wedge lies on x + y = 1000 and faces south-west
    const h = box({ wall: [[20, 20, 840, 20, 840, 980, 20, 980], [300, 700, 600, 400, 600, 700]] })
    const r = M.simulate(h, [100, 550], 0, 0.6, 1)       // east into the slanted wall
    assert.equal(r.bounces, 1)
    const [x, y] = r.pts[r.pts.length - 1]
    assert.ok(Math.abs(1000 - x - y - M.BALL * Math.SQRT2) < 2, "stops a ball radius from the wall: " + [x, y])
    const after = M.simulate(h, [100, 550], 0, 0.6)
    // along the wall the speed stays, across it only 60% is kept: (1, 0) becomes (0.2, -0.8)
    const dx = after.end[0] - x, dy = after.end[1] - y
    assert.ok(dy < -100 && Math.abs(dx / -dy - 0.25) < 0.03, "leaves at the mirrored angle: " + [dx, dy])
    // a straight wall sends the ball back along its path, with less speed
    const back = M.simulate(box({}), [400, 500], Math.PI, 0.6)
    assert.ok(back.bounces === 1 && back.end[0] > 60 && back.end[0] < 300 && Math.abs(back.end[1] - 500) < 1)
})

test("sand slows the ball, water costs a stroke and sends it back, a slope pushes", () => {
    const grass = M.simulate(box({}), [100, 500], 0, 0.8)
    const sand = M.simulate(box({ sand: [[200, 400, 400, 400, 400, 600, 200, 600]] }), [100, 500], 0, 0.8)
    assert.ok(sand.end[0] < grass.end[0] - 100, "sand " + sand.end + " grass " + grass.end)
    const wet = M.simulate(box({ water: [[300, 400, 400, 400, 400, 600, 300, 600]] }), [100, 500], 0, 0.8)
    assert.ok(wet.water && !wet.sunk)
    assert.deepEqual(wet.end, [100, 500])
    const flat = M.simulate(box({}), [100, 500], 0, 0.4)
    const pushed = M.simulate(box({ slope: [[[20, 20, 840, 20, 840, 980, 20, 980], 0, 400]] }), [100, 500], 0, 0.4)
    assert.ok(pushed.end[1] > 600 && Math.abs(flat.end[1] - 500) < 1, "pushed to " + pushed.end)
})

test("the cup keeps a slow ball and lets a fast one roll over", () => {
    const h = box({ cup: [400, 500] })
    const slow = M.simulate(h, [100, 500], 0, 0.8)       // 800 px/s: 300 px of grass later 640... still too fast? find out below
    const fits = []
    for (let p = 0.3; p <= 1; p += 0.02) fits.push(M.simulate(h, [100, 500], 0, p).sunk)
    assert.ok(fits.some(x => x) && fits.some(x => !x), "some powers sink, others do not")
    const first = fits.indexOf(true), last = fits.lastIndexOf(true)
    assert.ok(fits.slice(first, last + 1).every(x => x), "one block of powers sinks")
    assert.ok(!slow.sunk || slow.end[0] === 400)
    const fast = M.simulate(h, [100, 500], 0, 1)
    assert.ok(!fast.sunk && fast.end[0] > 420, "a fast ball passes the cup")
    assert.deepEqual(M.simulate(h, [100, 500], 0, 0.1).end.map(Math.round), [100 + 100 * 100 / 600, 500].map(Math.round), "a ball too slow stops short")
})

test("bumpers bounce the ball away", () => {
    const h = box({ bump: [[400, 500, 40]] })
    const r = M.simulate(h, [100, 500], 0, 0.6, 1)
    assert.equal(r.bounces, 1)
    assert.ok(Math.abs(r.pts[r.pts.length - 1][0] - (400 - 40 - M.BALL)) < 8)
    assert.ok(M.simulate(h, [100, 500], 0, 0.6).end[0] < 400)
})

test("no shot leaves the course or ends in a wall, on any hole", () => {
    let seed = 7
    const rnd = () => (seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648
    for (const h of HOLES) for (let i = 0; i < 120; i++) {
        const r = M.simulate(h, h.tee, rnd() * 2 * Math.PI, 0.1 + 0.9 * rnd())
        if (r.water) { assert.deepEqual(r.end, h.tee); continue }
        assert.ok(M.inPoly(h.wall[0], r.end[0], r.end[1]), "end inside the fairway " + r.end)
        for (const o of h.wall.slice(1)) assert.ok(!M.inPoly(o, r.end[0], r.end[1]), "end outside obstacles")
    }
})

test("the preview stops at the requested bounce", () => {
    const h = HOLES[13]
    const one = M.simulate(h, h.tee, -Math.PI / 4, 1, 1), two = M.simulate(h, h.tee, -Math.PI / 4, 1, 2)
    assert.equal(one.bounces, 1)
    assert.equal(two.bounces, 2)
    assert.ok(two.pts.length > one.pts.length)
})

test("pulling back shoots the other way, short pulls cancel", () => {
    const s = M.pullShot([400, 500], [400, 600])         // pulled down: the ball goes up
    assert.ok(Math.abs(s.ang + Math.PI / 2) < 1e-9)
    assert.ok(Math.abs(s.power - 100 / M.PULL_MAX) < 1e-9)
    assert.equal(M.pullShot([400, 500], [410, 510]), null)
    assert.equal(M.pullShot([400, 500], [400, 500 + 5 * M.PULL_MAX]).power, 1)
})

test("the suggested shot sinks a simple hole and beats a blind one on a hard hole", () => {
    const open = box({ tee: [430, 880], cup: [430, 160] })
    assert.ok(M.bestShot(open, open.tee).res.sunk)
    const h = HOLES[5], b = M.bestShot(h, h.tee)
    assert.ok(M.shotScore(h, b.res) < M.walk(h, h.tee[0], h.tee[1]), "gets closer to the cup")
})

// ---- the round ----
const hit = (end) => ({ pts: [], end: end, sunk: false, water: false })
const sink = { pts: [], end: [430, 160], sunk: true, water: false }
const splash = { pts: [], end: [430, 880], sunk: false, water: true }

test("hole lists", () => {
    assert.deepEqual(M.holeList("front"), [0, 1, 2, 3, 4, 5, 6, 7, 8])
    assert.deepEqual(M.holeList("back"), [9, 10, 11, 12, 13, 14, 15, 16, 17])
    assert.equal(M.holeList("all").length, 18)
    assert.equal(M.modeOf(M.holeList("back")), "back")
    assert.equal(M.modeOf(M.holeList("front")), "front")
    assert.equal(M.modeOf(M.holeList("all")), "all")
})

test("strokes, water, pick-up and the order of play", () => {
    let g = M.newRound(HOLES, M.holeList("front"), 2)
    assert.deepEqual(g.ball, HOLES[0].tee)
    let t = M.takeShot(g, hit([430, 500]), 6)
    assert.equal(t.ev, "rest"); assert.equal(t.g.n, 1); assert.deepEqual(t.g.ball, [430, 500])
    t = M.takeShot(t.g, splash, 6)
    assert.equal(t.ev, "water"); assert.equal(t.g.n, 3, "a splash adds a stroke"); assert.deepEqual(t.g.ball, [430, 500])
    t = M.takeShot(t.g, sink, 6)
    assert.equal(t.ev, "sunk"); assert.ok(t.g.fin); assert.equal(t.g.sc[0][0], 4)
    assert.equal(M.lastPlayerDone(t.g), false)
    g = M.advance(t.g, HOLES)                            // player 2, same hole, from the tee
    assert.equal(g.cur, 1); assert.equal(g.hi, 0); assert.equal(g.n, 0); assert.deepEqual(g.ball, HOLES[0].tee); assert.ok(!g.fin)
    for (let i = 0; i < 5; i++) g = M.takeShot(g, hit([430, 600]), 6).g
    t = M.takeShot(g, hit([430, 600]), 6)
    assert.equal(t.ev, "pickup"); assert.equal(t.g.sc[1][0], 6); assert.ok(M.lastPlayerDone(t.g))
    g = M.advance(t.g, HOLES)                            // first player, next hole
    assert.equal(g.cur, 0); assert.equal(g.hi, 1); assert.deepEqual(g.ball, HOLES[1].tee)
    // a splash on the last allowed stroke still scores the maximum
    let w = M.advance(M.takeShot(M.newRound(HOLES, [0, 1, 2, 3, 4, 5, 6, 7, 8], 1), sink, 8).g, HOLES)
    for (let i = 0; i < 6; i++) w = M.takeShot(w, hit([300, 600]), 8).g
    assert.equal(M.takeShot(w, splash, 8).g.sc[0][1], 8)
    // an unfinished hole is not advanced
    assert.equal(M.advance(M.newRound(HOLES, M.holeList("front"), 1), HOLES).hi, 0)
})

test("a whole round: scorecard, totals against par, the record", () => {
    let g = M.newRound(HOLES, M.holeList("front"), 2)
    for (let k = 0; k < 9; k++) for (let p = 0; p < 2; p++) {
        g = M.takeShot(g, hit([430, 600]), 8).g
        g = M.takeShot(g, sink, 8).g                     // two strokes on every hole
        g = M.advance(g, HOLES)
    }
    assert.ok(g.over)
    assert.equal(M.total(g, 0), 18)
    const par = HOLES.slice(0, 9).reduce((a, h) => a + h.par, 0)
    assert.equal(M.parSoFar(g, 1, HOLES), par)
    assert.equal(M.vsPar(18, par), String(18 - par).replace(/^(\d)/, "+$1"))
    assert.equal(M.vsPar(5, 5), "E")
    let rec = M.recordRound(null, g)
    assert.deepEqual(rec, { best: { front: 18 }, rounds: 1 })
    assert.ok(M.validRecord(rec))
    rec = M.recordRound(rec, Object.assign({}, g, { sc: [g.sc[0].map(() => 3), g.sc[1].map(() => 5)] }))   // 27 beats nothing, 45 neither
    assert.deepEqual(rec, { best: { front: 18 }, rounds: 2 })
    rec = M.recordRound(rec, Object.assign({}, g, { sc: [g.sc[0].map(() => 1)], np: 1 }))
    assert.equal(rec.best.front, 9)
})

test("saved rounds are checked", () => {
    const g = M.newRound(HOLES, M.holeList("all"), 3)
    const ok = (o) => M.validRound(JSON.parse(JSON.stringify(o)), HOLES)
    assert.ok(ok(g))
    const bad = [{}, null, [], Object.assign({}, g, { np: 5 }), Object.assign({}, g, { np: 2 }), Object.assign({}, g, { hi: 18 }),
        Object.assign({}, g, { cur: 3 }), Object.assign({}, g, { list: [0, 1, 2] }), Object.assign({}, g, { list: g.list.map(() => 99) }),
        Object.assign({}, g, { ball: [9999, 5] }), Object.assign({}, g, { ball: [1] }), Object.assign({}, g, { n: -1 }), Object.assign({}, g, { over: true }),
        Object.assign({}, g, { sc: g.sc.map(r => r.map(() => 50)) }), Object.assign({}, g, { sc: [[], [], []] })]
    for (const b of bad) assert.ok(!ok(b), JSON.stringify(b).slice(0, 60))
    assert.equal(GS.parse("{broken", (o) => M.validRound(o, HOLES)), null)
    assert.equal(M.validRecord({ best: { all: -3 }, rounds: 1 }), false)
    assert.equal(M.validRecord({ rounds: 1 }), false)
})

// ---- hints, pars and the aim line ----
// What taking the Hint button's shot on every stroke scores (water adds a stroke; 10 at most).
function hintBot(h) {
    let pos = h.tee, n = 0
    while (n < 10) {
        const b = M.bestShot(h, pos), r = M.simulate(h, pos, b.ang, b.power)
        n += r.water ? 2 : 1
        if (r.sunk) return n
        if (!r.water) pos = r.end
    }
    return 10
}

test("the hint bot needs at least par - 1 strokes on every hole and never aces a par 3 or more", { timeout: 300000 }, () => {
    let total = 0, par = 0
    for (const [i, h] of HOLES.entries()) {
        const n = hintBot(h)
        total += n; par += h.par
        assert.ok(n >= h.par - 1, "hole " + (i + 1) + ": hint bot " + n + " vs par " + h.par)
        assert.ok(n >= 2, "hole " + (i + 1) + " is an ace for the hint bot")
    }
    assert.ok(total >= par - 18, "total " + total + " vs par " + par)
})

test("the aim line is short and never ends in the cup", () => {
    const h = HOLES[0], c = h.cup
    // straight at the cup from a few px away: the whole roll would sink
    const full = M.simulate(h, [c[0], c[1] + 120], -Math.PI / 2, 0.45)
    assert.ok(full.sunk, "the setup sinks")
    const pts = M.preview(h, [c[0], c[1] + 120], -Math.PI / 2, 0.45)
    for (const p of pts) assert.ok(Math.hypot(p[0] - c[0], p[1] - c[1]) > M.CUP, "no dot in the cup")
    // a long roll is cut at the preview length
    const open = box({ cup: [800, 960] })
    const long = M.preview(open, [100, 500], 0, 1)
    const last = long[long.length - 1]
    assert.ok(last[0] - 100 <= M.PREVIEW_LEN + 6 && last[0] - 100 >= M.PREVIEW_LEN - 20, "cut at " + (last[0] - 100))
})

test("a round played with hints never sets the best", () => {
    let g = M.newRound(HOLES, M.holeList("front"), 1)
    g.sc[0] = g.sc[0].map(() => 2)
    let rec = M.recordRound(null, g)
    assert.equal(rec.best.front, 18)
    g = Object.assign({}, g, { hints: 1, sc: [g.sc[0].map(() => 1)] })
    rec = M.recordRound(rec, g)
    assert.equal(rec.best.front, 18); assert.equal(rec.rounds, 2)
    assert.ok(M.validRound(JSON.parse(JSON.stringify(Object.assign(M.newRound(HOLES, M.holeList("all"), 1), { hints: 3 }))), HOLES))
    assert.ok(!M.validRound(Object.assign(M.newRound(HOLES, M.holeList("all"), 1), { hints: -2 }), HOLES))
})
