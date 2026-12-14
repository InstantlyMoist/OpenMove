const test = require("node:test")
const assert = require("node:assert")
const P = require("./run.js").load("PenSkills")

// a stroke along a list of points, with a little deterministic hand wobble of `amp` px
function stroke(path, amp, seed) {
    const r = P.rng(seed || 1)
    const dense = P.densify([path], 5)
    return dense.map((p, i) => ({ x: p.x + (r() - 0.5) * 2 * amp, y: p.y + (r() - 0.5) * 2 * amp, t: i * 10 }))
}
const circle = (cx, cy, r, n = 120) => Array.from({ length: n + 1 }, (_, i) => ({ x: cx + r * Math.cos(2 * Math.PI * i / n), y: cy + r * Math.sin(2 * Math.PI * i / n) }))
function shapePts(kind, cx, cy, r, deg = 0) {
    const a = deg * Math.PI / 180
    const v = P.shapeVertices(kind).map(p => ({ x: cx + r * (p.x * Math.cos(a) - p.y * Math.sin(a)), y: cy + r * (p.x * Math.sin(a) + p.y * Math.cos(a)) }))
    return v.concat([v[0]])
}

test("targets are generated from the seed and differ between seeds", () => {
    for (const m of P.MODES) {
        const a = P.makeTask(m, 5, 2), b = P.makeTask(m, 5, 2), c = P.makeTask(m, 6, 2)
        assert.deepStrictEqual(a, b)
        if (m !== "shape") assert.notDeepStrictEqual(a, c)
    }
    const seen = new Set()
    for (let s = 0; s < 60; s++) seen.add(P.makeTask("shape", s, 2).shape)
    assert.strictEqual(seen.size, 4)
    for (let s = 0; s < 60; s++) assert.notStrictEqual(P.makeTask("shape", s, 1).shape, "star")
})

test("targets stay inside the field, mirror targets in the left half", () => {
    for (let s = 0; s < 40; s++) for (const lv of [1, 2, 3]) {
        for (const m of ["trace", "mirror", "memory"]) for (const p of P.makeTask(m, s, lv).path) {
            assert.ok(p.x >= 0 && p.x <= P.W && p.y >= 0 && p.y <= P.H, m)
            if (m === "mirror") assert.ok(p.x < P.W / 2)
        }
        const t = P.makeTask("steady", s, lv)
        assert.ok(t.a.y > 100 && t.b.y < P.H - 100)
    }
})

test("plans deal every mode before repeating and never the same mode twice in a row", () => {
    for (let s = 0; s < 50; s++) {
        const plan = P.makePlan(P.MODES, 10, s)
        assert.strictEqual(plan.length, 10)
        assert.deepStrictEqual(new Set(plan.slice(0, 5).map(p => p.m)).size, 5)
        assert.deepStrictEqual(new Set(plan.slice(5).map(p => p.m)).size, 5)
        for (let i = 1; i < 10; i++) assert.notStrictEqual(plan[i].m, plan[i - 1].m)
    }
    assert.ok(P.makePlan(["shape"], 3, 1).every(p => p.m === "shape"))
    assert.strictEqual(P.makePlan([], 2, 1)[0].m, "trace")
})

test("trace: a perfect stroke scores about 100, sloppier ones clearly less", () => {
    for (let s = 1; s < 8; s++) {
        const t = P.makeTask("trace", s, 2), at = (amp) => P.score(t, [stroke(t.path, amp, s)], 2)
        const perfect = at(0), steady = at(6), sloppy = at(30), way = at(80)
        assert.ok(perfect >= 98, "perfect " + perfect)
        assert.ok(steady >= 70 && steady < perfect, "steady " + steady)
        assert.ok(sloppy < steady - 15, "sloppy " + sloppy)
        assert.ok(way < 25, "way off " + way)
    }
})

test("trace: a stroke far from the path, a short stroke and an empty drawing score low", () => {
    const t = P.makeTask("trace", 3, 2)
    const far = t.path.map(p => ({ x: p.x, y: p.y + 200 > P.H ? p.y - 200 : p.y + 200 }))
    assert.ok(P.score(t, [stroke(far, 0)], 2) < 10)
    assert.ok(P.score(t, [stroke(t.path.slice(0, 20), 0)], 2) < 20)
    assert.strictEqual(P.score(t, [], 2), 0)
    assert.strictEqual(P.score(t, [[]], 2), 0)
})

test("trace: strokes in several pieces score the same as one", () => {
    const t = P.makeTask("trace", 4, 2), s = stroke(t.path, 0)
    const parts = [s.slice(0, 40), s.slice(40, 90), s.slice(90)]
    assert.ok(Math.abs(P.score(t, parts, 2) - P.score(t, [s], 2)) <= 3)
})

test("trace: easy forgives more, hard less", () => {
    const t = P.makeTask("trace", 9, 2), s = [stroke(t.path, 14, 3)]
    const e = P.score(t, s, 1), n = P.score(t, s, 2), h = P.score(t, s, 3)
    assert.ok(e > n && n > h, [e, n, h].join())
    assert.ok(P.score(t, [stroke(t.path, 0)], 3) >= 98)
})

test("mirror: the mirrored squiggle scores high, the squiggle itself does not", () => {
    for (let s = 1; s < 6; s++) {
        const t = P.makeTask("mirror", s, 2), m = P.mirrorX(t.path)
        assert.ok(P.score(t, [stroke(m, 0)], 2) >= 98)
        assert.ok(P.score(t, [stroke(m, 8)], 2) >= 65)
        assert.ok(P.score(t, [stroke(t.path, 0)], 2) < 15, "copy instead of mirror")
        assert.ok(P.score(t, [stroke(t.path, 0)], 2, true) >= 98, "left-handed layout expects the squiggle side swapped")
        assert.ok(P.score(t, [stroke(m, 0)], 2, true) < 15)
    }
})

test("circle fit finds the centre and radius", () => {
    const c = P.fitCircle(circle(300, 400, 150))
    assert.ok(Math.abs(c.x - 300) < 0.5 && Math.abs(c.y - 400) < 0.5 && Math.abs(c.r - 150) < 0.5)
    assert.strictEqual(P.fitCircle([{ x: 0, y: 0 }, { x: 1, y: 1 }, { x: 2, y: 2 }, { x: 3, y: 3 }]), null)
})

test("shapes: a clean shape scores about 100 at any position, size and (for polygons) turn", () => {
    for (const k of P.SHAPES) {
        const pts = k === "circle" ? circle(400, 380, 200) : shapePts(k, 400, 380, 200)
        assert.ok(P.score({ kind: "shape", shape: k }, [stroke(pts, 0)], 2) >= 95, k)
        const small = k === "circle" ? circle(200, 250, 90) : shapePts(k, 200, 250, 90, 37)
        assert.ok(P.score({ kind: "shape", shape: k }, [stroke(small, 0)], 2) >= 90, k + " small")
    }
})

test("shapes: a wobbly shape scores less, the wrong shape scores clearly less", () => {
    for (const k of P.SHAPES) {
        const pts = k === "circle" ? circle(400, 380, 200) : shapePts(k, 400, 380, 200)
        const task = { kind: "shape", shape: k }
        const clean = P.score(task, [stroke(pts, 0)], 2), hand = P.score(task, [stroke(pts, 7, 4)], 2), rough = P.score(task, [stroke(pts, 25, 4)], 2)
        assert.ok(hand >= 55 && hand < clean, k + " hand " + hand)
        assert.ok(rough < hand, k + " rough " + rough)
        for (const o of P.SHAPES) if (o !== k) {
            const other = o === "circle" ? circle(400, 380, 200) : shapePts(o, 400, 380, 200)
            assert.ok(P.score(task, [stroke(other, 0)], 2) < 60, "asked " + k + " drew " + o + " " + P.score(task, [stroke(other, 0)], 2))
        }
    }
})

test("shapes: an open shape loses points, a tiny one or a dot scores 0", () => {
    const pts = shapePts("square", 400, 380, 200), full = P.score({ kind: "shape", shape: "square" }, [stroke(pts, 0)], 2)
    const open = P.score({ kind: "shape", shape: "square" }, [stroke(pts.slice(0, 4), 0)], 2)
    assert.ok(open < full - 20, open + " vs " + full)
    const arc = circle(400, 380, 200).slice(0, 80)
    assert.ok(P.score({ kind: "shape", shape: "circle" }, [stroke(arc, 0)], 2) < 70)
    assert.strictEqual(P.score({ kind: "shape", shape: "circle" }, [stroke(circle(400, 380, 20), 0)], 2), 0)
    assert.strictEqual(P.score({ kind: "shape", shape: "square" }, [[{ x: 5, y: 5 }]], 2), 0)
})

test("shapes: a square drawn as four separate strokes counts", () => {
    const v = shapePts("square", 400, 380, 200, 45)
    const sides = [0, 1, 2, 3].map(i => stroke([v[i], v[i + 1]], 0))
    assert.ok(P.score({ kind: "shape", shape: "square" }, sides, 2) >= 90)
})

test("memory: the same outline at another place and size scores about 100, a different one low", () => {
    for (let s = 1; s < 8; s++) {
        const t = P.makeTask("memory", s, 2), closed = t.path.concat([t.path[0]])
        const moved = closed.map(p => ({ x: 0.6 * p.x + 150, y: 0.6 * p.y + 200 }))
        assert.ok(P.score(t, [stroke(closed, 0)], 2) >= 97)
        assert.ok(P.score(t, [stroke(moved, 0)], 2) >= 95, "moved " + P.score(t, [stroke(moved, 0)], 2))
        assert.ok(P.score(t, [stroke(closed, 8, 2)], 2) >= 55)
        assert.ok(P.score(t, [stroke(circle(400, 380, 150), 0)], 2) < 85)
    }
})

test("memory: a different outline scores clearly less than the right one", () => {
    let lower = 0
    for (let s = 1; s <= 20; s++) {
        const t = P.makeTask("memory", s, 3), o = P.makeTask("memory", s + 50, 3)
        const right = P.score(t, [stroke(t.path.concat([t.path[0]]), 0)], 3), wrong = P.score(t, [stroke(o.path.concat([o.path[0]]), 0)], 3)
        if (wrong < right - 15) lower++
    }
    assert.ok(lower >= 17, "lower in " + lower + " of 20")
})

test("steady: a straight line at an even pace scores about 100", () => {
    const t = P.makeTask("steady", 2, 2)
    const line = (amp, pace) => {
        const r = P.rng(7), out = []
        for (let i = 0; i <= 40; i++) {
            const f = i / 40
            out.push({ x: t.a.x + (t.b.x - t.a.x) * f, y: t.a.y + (t.b.y - t.a.y) * f + (r() - 0.5) * amp, t: pace(f) * 4000 })
        }
        return out
    }
    const even = P.score(t, [line(0, f => f)], 2)
    assert.ok(even >= 98, "even " + even)
    assert.ok(P.score(t, [line(0, f => f * f * f)], 2) < even - 8, "uneven pace")
    assert.ok(P.score(t, [line(80, f => f)], 2) < even - 50, "shaky")
    assert.ok(P.score(t, [line(0, f => 0)], 2) >= 90, "no timing counts as even")
})

test("steady: a short line or one far from the guide scores low", () => {
    const t = P.makeTask("steady", 2, 2), half = []
    for (let i = 0; i <= 20; i++) half.push({ x: t.a.x + (t.b.x - t.a.x) * i / 40, y: t.a.y + (t.b.y - t.a.y) * i / 40 })
    assert.ok(P.score(t, [half], 2) < 20)
    const off = []
    for (let i = 0; i <= 40; i++) off.push({ x: t.a.x + (t.b.x - t.a.x) * i / 40, y: t.a.y + 120 + (t.b.y - t.a.y) * i / 40 })
    assert.ok(P.score(t, [off], 2) < 10)
})

test("totals and winners", () => {
    const sc = [[80, 60], [70, 90], [50, 50]]
    assert.deepStrictEqual(P.totals(sc, 2), [200, 200])
    assert.deepStrictEqual(P.winners([200, 200]), [0, 1])
    assert.deepStrictEqual(P.winners([10, 30, 20]), [1])
    assert.deepStrictEqual(P.totals([[5]], 1), [5])
})

test("records keep best score per mode and the best average", () => {
    const plan = [{ m: "trace", s: 1 }, { m: "shape", s: 2 }, { m: "trace", s: 3 }]
    let r = P.addGame(P.emptyRec(), plan, [[80], [60], [90]])
    assert.deepStrictEqual(r.rec.best, { trace: 90, shape: 60 })
    assert.deepStrictEqual(r.bests.sort(), ["shape", "trace"])
    assert.ok(r.newAvg && r.avg === 77 && r.rec.games === 1)
    r = P.addGame(r.rec, plan, [[70], [65], [50]])
    assert.deepStrictEqual(r.rec.best, { trace: 90, shape: 65 })
    assert.deepStrictEqual(r.bests, ["shape"])
    assert.ok(!r.newAvg && r.rec.avg === 77 && r.rec.games === 2)
})

test("record loading drops junk", () => {
    assert.deepStrictEqual(P.cleanRec(null), P.emptyRec())
    assert.deepStrictEqual(P.cleanRec({ best: { trace: 500, nope: 3, shape: 40 }, games: -4, avg: "x" }), { best: { shape: 40 }, games: 0, avg: 0 })
    assert.deepStrictEqual(P.cleanRec({ best: { trace: 61.4 }, games: 3.9, avg: 55 }), { best: { trace: 61 }, games: 3, avg: 55 })
})

test("saved game validation", () => {
    const ok = () => ({ plan: P.makePlan(P.MODES, 3, 1), players: 2, level: 2, round: 1, player: 1, scores: [[80, 70], [55], []] })
    assert.ok(P.validSave(ok()))
    const bad = (f) => { const o = ok(); f(o); assert.ok(!P.validSave(o)) }
    bad(o => o.plan = [])
    bad(o => o.plan[0].m = "chess")
    bad(o => o.players = 5)
    bad(o => o.level = 0)
    bad(o => o.round = 3)
    bad(o => o.player = 2)
    bad(o => o.scores = [[80, 70], [55]])
    bad(o => o.scores[0] = [80])
    bad(o => o.scores[1] = [])
    bad(o => o.scores[0][0] = 101)
    bad(o => o.scores[2] = [3])
    bad(o => o.plan[1].s = -1)
    assert.ok(!P.validSave({}))
})

test("the outline shown after a shape round sits on the drawing", () => {
    for (const k of P.SHAPES) {
        const pts = k === "circle" ? circle(300, 350, 180) : shapePts(k, 300, 350, 180, 20)
        const o = P.shapeOutline([stroke(pts, 0)], k), segs = o.slice(1).map((p, i) => [o[i].x, o[i].y, p.x, p.y])
        const ink = P.densify([pts], 20)
        const far = Math.max(...ink.map(p => Math.min(...segs.map(s => {
            const dx = s[2] - s[0], dy = s[3] - s[1], t = Math.max(0, Math.min(1, ((p.x - s[0]) * dx + (p.y - s[1]) * dy) / (dx * dx + dy * dy)))
            return Math.hypot(p.x - s[0] - t * dx, p.y - s[1] - t * dy)
        }))))
        assert.ok(far < 6, k + " " + far)
    }
    assert.deepStrictEqual(P.shapeOutline([[{ x: 1, y: 1 }]], "square"), [])
})

test("steady with pressure: following the heavy-light-heavy curve scores about 100, constant pressure clearly lower", () => {
    for (const lv of [1, 2, 3]) {
        const t = P.makeTask("steady", 3, lv)
        const line = (press) => Array.from({ length: 41 }, (_, i) => {
            const f = i / 40
            return { x: t.a.x + (t.b.x - t.a.x) * f, y: t.a.y + (t.b.y - t.a.y) * f, t: i * 100, p: press(f) }
        })
        const follow = P.score(t, [line(f => 0.15 + 0.6 * P.pressureAt(t, f))], lv)   // a lighter pen follows the same shape
        const flat = P.score(t, [line(() => 0.5)], lv)
        const inverted = P.score(t, [line(f => 0.15 + 0.6 * (1.15 - P.pressureAt(t, f)))], lv)
        assert.ok(follow >= 97, "follow " + follow)
        assert.ok(flat < follow - 40, "flat " + flat)
        assert.ok(inverted < follow - 40, "inverted " + inverted)
    }
    assert.ok(P.pressureAt({ mid: 0.3 }, 0) === 1 && Math.abs(P.pressureAt({ mid: 0.3 }, 0.5) - 0.3) < 1e-9)
})

test("steady: points without pressure (-1) fall back to the speed score", () => {
    const t = P.makeTask("steady", 3, 2)
    const line = (p) => Array.from({ length: 41 }, (_, i) => ({ x: t.a.x + (t.b.x - t.a.x) * i / 40, y: t.a.y + (t.b.y - t.a.y) * i / 40, t: i * 100, p }))
    assert.ok(P.score(t, [line(-1)], 2) >= 98)
    assert.ok(P.score(t, [line(undefined)], 2) >= 98)
})

test("steady with pressure: a light-handed copy of the curve still scores high, flat or noisy-flat pressure low", () => {
    for (const lv of [1, 2, 3]) {
        const t = P.makeTask("steady", 3, lv)
        const line = (press) => Array.from({ length: 41 }, (_, i) => {
            const f = i / 40
            return { x: t.a.x + (t.b.x - t.a.x) * f, y: t.a.y + (t.b.y - t.a.y) * f, t: i * 100, p: press(f, i) }
        })
        const light = P.score(t, [line(f => 0.2 * P.pressureAt(t, f))], lv)       // a 0.2x scaled curve
        const flat = P.score(t, [line(() => 0.5)], lv)
        const flatNoisy = P.score(t, [line((f, i) => 0.5 + 0.01 * (i % 3))], lv)
        assert.ok(light >= 95, "light " + light)
        assert.ok(flat <= 40, "flat " + flat)
        assert.ok(flatNoisy <= 40, "flatNoisy " + flatNoisy)
    }
})

test("shape fit stays fast on a long stroke and still finds the shape", () => {
    const dense = shapePts("star", 400, 380, 250, 20)
    const ink = P.densify([dense], 0.5).map((p, i) => ({ x: p.x, y: p.y, t: i }))      // ~ 3600 points
    const s = P.scoreShape([ink], "star", 2), q = P.scoreShape([ink], "square", 2)
    assert.ok(s >= 90, "star " + s)
    assert.ok(q < 60, "square " + q)
    // the fastest of five runs: a busy machine (the whole suite at once) can't fail it, a slow fit still does
    let best = Infinity
    for (let i = 0; i < 5; i++) {
        const t0 = process.hrtime.bigint()
        P.scoreShape([ink], "star", 2); P.scoreShape([ink], "square", 2)
        best = Math.min(best, Number(process.hrtime.bigint() - t0) / 1e6)
    }
    assert.ok(best < 30, "took " + best.toFixed(1) + " ms")
})
