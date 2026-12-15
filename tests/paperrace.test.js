const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const P = load("PaperRace")
const G = load("GameSave")

const opts = (n, extra) => Object.assign({ laps: 1, humans: Array(n).fill(true), crash: "restart", penalty: 2 }, extra)
const ids = P.TRACKS.map(t => t.id)

// Drives every car with the computer until the race is over (or `cap` moves). Returns { S, moves, crashes }.
function drive(tr, S, level, rnd, cap) {
    let moves = 0, crashes = 0
    while (!S.over && moves < cap) {
        const cs = P.cands(tr, S), m = P.search(tr, S, level, 0, rnd)
        let r
        if (m) {
            const hit = cs.find(c => c.x === m.x && c.y === m.y)
            assert.ok(hit && hit.st === "ok", "the computer must pick a safe dot")
            r = P.play(tr, S, m.x, m.y)
        } else {
            assert.ok(cs.every(c => c.st !== "ok"), "no move only when every dot crashes or is taken")
            const c = P.crashMove(tr, S)
            r = P.play(tr, S, c.x, c.y)
        }
        assert.ok(r, "the chosen move must be playable")
        if (r.ev.crash) crashes++
        S = r.S; moves++
    }
    return { S, moves, crashes }
}

// A car set down on a dot with a given speed (state edited by hand).
function place(S, i, x, y, vx, vy) { const c = S.cars[i]; c.x = x; c.y = y; c.vx = vx; c.vy = vy; c.trail = [[x, y]]; return S }

test("hand-made tracks are valid, fit the grid and have a straight start", () => {
    assert.ok(ids.length >= 8)
    for (const t of P.TRACKS) {
        assert.ok(t.v.every(c => c[2] >= t.w / 2 + 0.5), t.id + ": corners are rounded enough for the width")
        const tr = P.buildTrack(t.id, 0)
        assert.ok(tr, t.id)
        assert.ok(P.geomOk(tr.cl, tr.hw), t.id + " fits and keeps clear of itself")
        // the finish line: the centre line crosses it once and the track is straight there
        let cross = 0
        for (let i = 0; i < tr.cl.length; i++) {
            const a = tr.cl[i], b = tr.cl[(i + 1) % tr.cl.length]
            if (Math.abs(a[1] - tr.Y0) < tr.hw && a[0] < tr.X0 && b[0] >= tr.X0) cross++
        }
        assert.equal(cross, 1, t.id + " crosses the finish line once")
        for (let x = tr.X0 - 2; x <= tr.X0 + 3; x++) assert.ok(Math.abs(tr.cl.find(p => Math.abs(p[0] - x) < 0.13)[1] - tr.Y0) < 1e-9, t.id + " straight start")
        for (const s of P.startSlots(tr, 4)) assert.ok(P.onTrack(tr, s[0], s[1]), t.id + " start slot on the track")
    }
})

test("the on-track test: dots inside, dots outside, corner cutting", () => {
    const tr = P.buildTrack("slot", 0)
    assert.ok(P.onTrack(tr, tr.X0, tr.Y0))
    assert.ok(!P.onTrack(tr, 0, 0))
    assert.ok(!P.onTrack(tr, tr.X0, tr.Y0 + 5))              // below the road
    assert.ok(!P.onTrack(tr, -1, tr.Y0) && !P.onTrack(tr, 40, tr.Y0))
    // two dots on the road with grass between them: the straight line must be refused
    let cut = null
    for (let y = 8; y < 30 && !cut; y++) for (let x = 3; x < 28 && !cut; x++)
        if (P.onTrack(tr, x, y) && P.onTrack(tr, x + 8, y + 8) && !P.segOk(tr, x, y, x + 8, y + 8)) cut = [x, y]
    assert.ok(cut, "the slot has a stretch of grass to cut across")
    assert.ok(P.segOk(tr, tr.X0, tr.Y0, tr.X0 + 4, tr.Y0))
})

test("the nine dots: safe, crashing and taken", () => {
    const tr = P.buildTrack("oval", 0)
    const S = P.newRace(tr, opts(2))
    place(S, 0, 16, 36, 0, 2)                                // heading for the bottom edge
    let cs = P.cands(tr, S)
    assert.equal(cs.length, 9)
    assert.deepEqual(cs.filter(c => c.y === 37).map(c => c.st), ["ok", "ok", "ok"])
    assert.deepEqual(cs.filter(c => c.y === 39).map(c => c.st), ["crash", "crash", "crash"])
    assert.ok(cs.every(c => c.y >= 37 && c.y <= 39) && cs.every(c => c.x >= 15 && c.x <= 17))
    place(S, 1, 16, 38, 0, 0)                                // another car on one of the dots
    cs = P.cands(tr, S)
    assert.equal(cs.find(c => c.x === 16 && c.y === 38).st, "taken")
    assert.equal(P.play(tr, S, 16, 38), null, "can't end on the same dot as another car")
    assert.equal(P.play(tr, S, 5, 5), null, "only the nine dots can be played")
    // a car that is out or has finished does not block
    S.cars[1].out = true
    assert.equal(P.cands(tr, S).find(c => c.x === 16 && c.y === 38).st, "ok")
})

test("a move changes the speed by at most one in each direction", () => {
    const tr = P.buildTrack("oval", 0)
    let S = P.newRace(tr, opts(2))
    place(S, 0, 16, 33, 2, 0)
    const r = P.play(tr, S, 19, 32)                          // momentum point (18,33), one up and one right
    assert.deepEqual([r.S.cars[0].x, r.S.cars[0].y, r.S.cars[0].vx, r.S.cars[0].vy], [19, 32, 3, -1])
    assert.deepEqual(r.S.cars[0].trail, [[16, 33], [19, 32]])
    assert.equal(r.S.cars[0].turns, 1)
    assert.equal(r.S.cur, 1)
    assert.equal(S.cars[0].x, 16, "the old state is left alone")
})

test("crash: restart loses turns, out leaves the race", () => {
    const tr = P.buildTrack("oval", 0)
    let S = P.newRace(tr, opts(2))
    place(S, 0, 16, 36, 0, 2); place(S, 1, 12, 33, 0, 0)
    let r = P.play(tr, S, 16, 39)
    assert.ok(r.ev.crash && !r.ev.out)
    let c = r.S.cars[0]
    assert.deepEqual([c.x, c.y, c.vx, c.vy, c.skip, c.turns], [16, 36, 0, 0, 2, 1])
    assert.deepEqual(c.crashes, [[16, 39]])
    // the lost turns are spent in the next two rounds: car 0 is passed over twice
    const seq = []
    S = r.S
    for (let i = 0; i < 3; i++) {
        seq.push(S.cur)
        const m = S.cars[S.cur]
        S = P.play(tr, S, m.x + m.vx + 1, m.y + m.vy).S
        seq.push(S.cur)
    }
    assert.deepEqual(seq, [1, 1, 1, 1, 1, 0], "car 0 skips two rounds")
    assert.equal(S.cars[0].turns, 3, "the crash and the two lost turns")
    // out
    S = P.newRace(tr, opts(2, { crash: "out" }))
    place(S, 0, 16, 36, 0, 2)
    r = P.play(tr, S, 16, 39)
    assert.ok(r.ev.out && r.S.cars[0].out)
    assert.equal(r.S.cur, 1)
    S = r.S
    for (let i = 0; i < 3; i++) S = P.play(tr, S, S.cars[1].x + S.cars[1].vx + 1, S.cars[1].y + S.cars[1].vy).S
    assert.equal(S.cur, 1, "an out car never gets a turn again")
})

test("crossing the finish line counts only in the right direction, on the road", () => {
    const tr = P.buildTrack("oval", 0), X = tr.X0, Y = tr.Y0
    assert.deepEqual(P.crossing(tr, X - 2, Y, X + 1, Y), { dir: 1, t: 2 / 3 })
    assert.equal(P.crossing(tr, X - 1, Y, X, Y).dir, 1, "arriving on the line counts")
    assert.equal(P.crossing(tr, X, Y, X + 3, Y).dir, 0, "leaving from the line does not")
    assert.equal(P.crossing(tr, X + 1, Y, X - 1, Y).dir, -1)
    assert.equal(P.crossing(tr, X, Y, X - 1, Y).dir, -1, "leaving backwards undoes the start")
    assert.equal(P.crossing(tr, X - 2, Y - 12, X + 1, Y - 12).dir, 0, "the same x far from the road is not the line")
    assert.equal(P.crossing(tr, X - 3, Y, X - 1, Y).dir, 0)
})

test("laps: lap times, no farming by going back and forth, finishing", () => {
    const tr = P.buildTrack("oval", 0), X = tr.X0, Y = tr.Y0
    // back over the line and forward again is no lap
    let S = P.newRace(tr, opts(2, { laps: 2 }))
    place(S, 0, X, Y, -1, 0)
    let r = P.play(tr, S, X - 1, Y)
    assert.equal(r.S.cars[0].laps, -1)
    S = r.S; S.cur = 0
    place(S, 0, X - 1, Y, 1, 0)
    r = P.play(tr, S, X + 1, Y)
    assert.equal(r.S.cars[0].laps, 0)
    assert.equal(r.S.cars[0].maxLaps, 0)
    assert.equal(r.ev.lap, 0)
    // the first lap of two, then the second lap finishes the race
    S = P.newRace(tr, opts(2, { laps: 2 }))
    place(S, 0, X - 2, Y, 2, 0)
    S.cars[0].turns = 11
    r = P.play(tr, S, X + 1, Y)
    assert.equal(r.ev.lap, 12, "the lap took 12 turns")
    assert.equal(r.S.cars[0].bestLap, 12)
    assert.equal(r.S.cars[0].fin, -1)
    S = r.S; S.cur = 0
    place(S, 0, X - 2, Y, 2, 0)
    S.cars[0].turns = 30
    r = P.play(tr, S, X + 1, Y)
    assert.ok(r.ev.fin)
    assert.equal(r.ev.lap, 31 - 12)
    assert.equal(r.S.cars[0].bestLap, 12, "the faster lap stays the best")
    assert.ok(Math.abs(r.S.cars[0].fin - (30 + 2 / 3)) < 1e-9, "turns used minus one plus how far along the move the line is")
})

test("the race ends at the end of the round; the earliest crossing wins; ranking", () => {
    const tr = P.buildTrack("oval", 0), X = tr.X0, Y = tr.Y0
    let S = P.newRace(tr, opts(3))
    place(S, 0, X - 1, Y, 1, 0); place(S, 1, X - 1, Y + 2, 3, 0); place(S, 2, X + 4, Y - 2, 0, 0)
    S.cars[0].turns = S.cars[1].turns = 9
    let r = P.play(tr, S, X + 1, Y)                          // car 0: crosses at t = 1/2, time 9.5
    assert.ok(r.ev.fin && !r.S.over, "the other cars still move this round")
    r = P.play(tr, r.S, X + 2, Y + 2)                        // car 1 (v 3,0 -> 2 or 3...) from X-1 to X+2: t = 1/3, time 9.33
    assert.ok(r.ev.fin)
    assert.ok(!r.S.over)
    r = P.play(tr, r.S, r.S.cars[2].x + 1, r.S.cars[2].y)
    assert.ok(r.S.over, "round complete")
    assert.deepEqual(P.ranking(tr, r.S), [1, 0, 2], "car 1 crossed earlier in its move")
    // out cars rank last, however far they got
    S = P.newRace(tr, opts(3))
    place(S, 0, X + 5, Y - 3, 1, 0); place(S, 1, X + 1, Y, 0, 0)
    S.cars[0].out = true
    assert.deepEqual(P.ranking(tr, S), [1, 2, 0])
    // the race stops when the last person is out
    S = P.newRace(tr, { laps: 1, humans: [true, false], crash: "out", penalty: 1 })
    place(S, 0, 16, 36, 0, 2)
    r = P.play(tr, S, 16, 39)
    assert.ok(!r.S.over)
    r = P.play(tr, r.S, r.S.cars[1].x + 1, r.S.cars[1].y)
    assert.ok(r.S.over)
})

test("distance driven counts laps and starts at zero", () => {
    const tr = P.buildTrack("oval", 0)
    const S = P.newRace(tr, opts(2))
    assert.ok(Math.abs(P.distance(tr, S.cars[0])) < 0.5)
    S.cars[0].x = tr.X0 + 6
    const d6 = P.distance(tr, S.cars[0])
    assert.ok(d6 > 5 && d6 < 7)
    S.cars[0].laps = 1
    assert.ok(Math.abs(P.distance(tr, S.cars[0]) - (d6 + tr.L)) < 1e-9)
    S.cars[0].x = tr.X0 - 3; S.cars[0].laps = -1
    assert.ok(P.distance(tr, S.cars[0]) < 0 && P.distance(tr, S.cars[0]) > -4)
})

test("braking check", () => {
    const tr = P.buildTrack("oval", 0)
    assert.ok(P.canStop(tr, 16, 35, 0, 0))
    assert.ok(P.canStop(tr, 14, 35, 3, 0))
    assert.ok(!P.canStop(tr, 16, 37, 0, 6), "too fast towards the bottom edge")
})

test("the computer never makes an illegal move and finishes the race on every track", () => {
    for (const id of ids) {
        const tr = P.buildTrack(id, 0)
        for (const level of [1, 2]) {
            const res = drive(tr, P.newRace(tr, opts(3)), level, Math.random, 400)
            assert.ok(res.S.over, id + " level " + level + " finished")
            assert.ok(P.ranking(tr, res.S).length === 3)
            assert.ok(res.S.cars.some(c => c.fin > 0))
        }
    }
})

test("Easy plays safe dots, makes mistakes and is the weakest; Hard does not crash", () => {
    const rnd = P.mulberry(5)
    let turns = [0, 0, 0], crashes = [0, 0, 0]
    for (const id of ["oval", "bean", "elbow"]) {
        const tr = P.buildTrack(id, 0)
        for (let level = 0; level < 3; level++) for (let k = 0; k < 3; k++) {
            const res = drive(tr, P.newRace(tr, opts(2, { laps: 2 })), level, rnd, 600)
            assert.ok(res.S.over)
            turns[level] += Math.min(...res.S.cars.filter(c => c.fin >= 0).map(c => c.fin))
            crashes[level] += res.crashes
        }
    }
    assert.equal(crashes[2], 0)
    assert.ok(crashes[0] > 0, "easy crashes sometimes")
    assert.ok(turns[2] < turns[0] * 0.8, "hard is much faster than easy: " + turns)
    assert.ok(turns[2] <= turns[1] * 1.05, "hard is no slower than normal: " + turns)
})

test("the search answers within its time budget and plans a line", () => {
    const tr = P.buildTrack("slot", 0)
    const S = P.newRace(tr, opts(4))
    const t0 = Date.now()
    const m = P.search(tr, S, 2, 0, Math.random)
    assert.ok(Date.now() - t0 < 1500)
    assert.ok(m.plan.length > 5, "looks several turns ahead")
    const c = S.cars[0]
    let x = m.x, y = m.y, vx = m.x - c.x, vy = m.y - c.y
    for (const p of m.plan) {                                // every step of the plan is a legal change of speed
        assert.ok(Math.abs(p[0] - x - vx) <= 1 && Math.abs(p[1] - y - vy) <= 1)
        assert.ok(P.segOk(tr, x, y, p[0], p[1]))
        vx = p[0] - x; vy = p[1] - y; x = p[0]; y = p[1]
    }
    const quick = P.search(tr, S, 2, 1, Math.random)         // a spent budget still gives a move
    assert.ok(quick && P.cands(tr, S).some(d => d.x === quick.x && d.y === quick.y && d.st === "ok"))
})

test("the search gives null when every dot crashes", () => {
    const tr = P.buildTrack("oval", 0)
    const S = P.newRace(tr, opts(2))
    place(S, 0, 16, 37, 0, 4)                                // momentum point far below the road
    assert.ok(P.cands(tr, S).every(c => c.st === "crash"))
    assert.equal(P.search(tr, S, 2, 0, Math.random), null)
    assert.equal(P.search(tr, S, 0, 0, () => 0), null)
    const m = P.crashMove(tr, S)
    assert.deepEqual([m.x, m.y], [16, 41])
})

test("random tracks are always valid closed circuits, the same for the same seed", () => {
    for (let s = 0; s < 40; s++) {
        const tr = P.buildTrack(P.RANDOM, s * 977)
        assert.equal(tr.id, P.RANDOM)
        assert.ok(P.geomOk(tr.cl, tr.hw), "seed " + s)
        assert.ok(tr.L > 55 && tr.L < 200)
        const again = P.buildTrack(P.RANDOM, tr.seed)
        assert.equal(again.seed, tr.seed)
        assert.deepEqual(again.cl, tr.cl)
        if (s < 12) {
            const res = drive(tr, P.newRace(tr, opts(2)), 2, Math.random, 300)
            assert.ok(res.S.cars.some(c => c.fin > 0), "a lap can be driven on random track " + s)
        }
    }
    assert.notDeepEqual(P.buildTrack(P.RANDOM, 1).cl, P.buildTrack(P.RANDOM, 2000).cl)
    assert.equal(P.buildTrack("nope", 0), null)
})

test("saved races are checked before they are loaded", () => {
    const tr = P.buildTrack("bean", 0)
    const fresh = () => JSON.parse(JSON.stringify(P.newRace(tr, opts(3, { laps: 3 }))))
    assert.ok(P.validRace(fresh()))
    const mid = drive(tr, P.newRace(tr, opts(2)), 2, Math.random, 6).S
    assert.ok(P.validRace(JSON.parse(JSON.stringify(mid))))
    let unlucky = 0
    while (P.buildTrack(P.RANDOM, unlucky).seed === unlucky) unlucky++
    const bad = [
        s => null, s => "x", s => { s.track = "nope" }, s => { s.laps = 4 }, s => { s.laps = 0 }, s => { s.crash = "boom" }, s => { s.penalty = 9 },
        s => { s.cars = [s.cars[0]] }, s => { s.cars = s.cars.concat(s.cars) }, s => { s.cur = 7 }, s => { s.over = true }, s => { s.seed = 1.5 },
        s => { s.cars[0].x = 0; s.cars[0].y = 0 }, s => { s.cars[1].x = "3" }, s => { s.cars[0].vx = 99 }, s => { s.cars[0].trail = [] },
        s => { s.cars[0].trail = [["a", 1]] }, s => { s.cars[0].human = 1 }, s => { s.cars[0].skip = 5 }, s => { s.cars[2].crashes = "no" },
        s => { s.seed = unlucky; s.track = P.RANDOM }       // a seed that is not the one that built the circuit
    ]
    bad.forEach((f, i) => { const s = fresh(); const r = f(s); assert.ok(!P.validRace(r === undefined ? s : r), "bad save " + i) })
    const rnd = P.buildTrack(P.RANDOM, 123)
    const rs = JSON.parse(JSON.stringify(P.newRace(rnd, opts(2))))
    assert.ok(P.validRace(rs))
})

test("the record and saved game go through GameSave", () => {
    const tr = P.buildTrack("kite", 0)
    const game = P.newRace(tr, opts(2))
    const text = JSON.stringify({ rec: { w: 2, l: 1, best: { kite: 19 } }, game })
    const check = o => P.validRec(o.rec) && (o.game === null || P.validRace(o.game))
    assert.ok(G.parse(text, check))
    assert.ok(G.parse(JSON.stringify({ rec: { w: 0, l: 0, best: {} }, game: null }), check))
    assert.equal(G.parse(JSON.stringify({ rec: { w: -1, l: 0, best: {} }, game: null }), check), null)
    assert.equal(G.parse(JSON.stringify({ rec: { w: 0, l: 0, best: { kite: "x" } }, game: null }), check), null)
    assert.equal(G.parse(JSON.stringify({ rec: { w: 0, l: 0, best: { kite: 0 } }, game: null }), check), null)
    assert.equal(G.parse(JSON.stringify({ rec: { w: 0, l: 0 }, game: null }), check), null)
    assert.equal(G.parse(JSON.stringify({ rec: { w: 0, l: 0, best: {} } }), check), null)
    assert.equal(G.parse("{not json", check), null)
})
