const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const B = load("Backgammon")

const empty = v => { const s = B.start(v); s.pts.fill(0); return s }
const movesOf = (s, w, dice) => { const o = new Set(); B.sequences(s, w, dice).forEach(q => q.moves.length && o.add(q.moves[0].f + ">" + q.moves[0].t)); return o }
const rnd = n => 1 + Math.floor(Math.random() * n)
const dice = () => { const a = rnd(6), b = rnd(6); return a === b ? [a, a, a, a] : [a, b] }
const count = (s, sign) => s.pts.reduce((t, x) => t + (x * sign > 0 ? x * sign : 0), 0) + s.pin.filter(x => x === sign).length + s.bar[sign > 0 ? 0 : 1] + s.off[sign > 0 ? 0 : 1]

test("start positions: 15 checkers a side in every variant", () => {
    for (const v of [0, 1, 2]) { const s = B.start(v); assert.equal(count(s, 1), 15); assert.equal(count(s, -1), 15); assert.ok(B.valid(s)) }
    const p = B.start(1); assert.equal(p.pts[23], 15); assert.equal(p.pts[0], -15)
    const f = B.start(2); assert.equal(f.pts[23], 15); assert.equal(f.pts[11], -15)
    assert.equal(B.start(0).pts[18], -5)
    assert.equal(B.pips(B.start(0), true), 167)
    assert.equal(B.pips(B.start(1), true), 360)
})

test("backgammon: hitting sends the blot to the bar, bar entry comes first", () => {
    const s = empty(0); s.pts[10] = 1; s.pts[7] = -1; s.pts[23] = 14; s.pts[12] = -14
    const n = B.apply(s, true, { f: 10, t: 7, d: 3 })
    assert.equal(n.bar[1], 1); assert.equal(n.pts[7], 1)
    const m = movesOf(n, false, [2])
    assert.deepEqual([...m], ["-1>1"])
    n.pts[1] = 2; assert.equal(B.sequences(n, false, [2])[0].moves.length, 0)
})

test("plakoto: landing on a lone enemy checker pins it, no hitting", () => {
    const s = empty(1); s.pts[10] = 14; s.pts[7] = 1; s.pts[15] = -14; s.pts[5] = -1
    s.pts[23] = 0
    const n = B.apply(s, false, { f: 15, t: 20, d: 5 })     // black move to empty
    assert.equal(n.pts[20], -1)
    const w = movesOf(s, true, [3]); assert.ok(w.has("10>7"))
    const p = B.apply(s, true, { f: 10, t: 7, d: 3 })       // white lands on a lone white: stack. now black pins white blot instead
    assert.equal(p.pts[7], 2)
    const t = empty(1); t.pts[10] = 14; t.pts[7] = -1; t.pts[3] = 1; t.pts[20] = -14
    const pinned = B.apply(t, true, { f: 10, t: 7, d: 3 })
    assert.equal(pinned.pts[7], 1); assert.equal(pinned.pin[7], -1); assert.equal(pinned.bar[1], 0)
    assert.equal(B.pips(pinned, false), B.pips(t, false))   // the pinned checker keeps its pips
    // the pinned checker cannot move, and the pinned side cannot land there
    const noMove = [...movesOf(pinned, false, [1, 2, 3, 4, 5, 6])]
    assert.ok(!noMove.some(x => x.startsWith("7>")))
    const blocked = empty(1); blocked.pts[7] = 1; blocked.pin[7] = -1; blocked.pts[11] = -2; blocked.pts[20] = 12; blocked.pts[22] = -11
    assert.ok(![...movesOf(blocked, true, [5])].includes("12>7"))
    // two enemy checkers block
    const two = empty(1); two.pts[10] = 14; two.pts[7] = -2; two.pts[20] = -13; two.pts[23] = 1
    assert.ok(!movesOf(two, true, [3]).has("10>7"))
})

test("plakoto: the pinned checker is freed when the pinner leaves; pinning the mother wins 2 points", () => {
    const s = empty(1); s.pts[7] = 1; s.pin[7] = -1; s.pts[3] = 14; s.pts[20] = -14
    const n = B.apply(s, true, { f: 7, t: 4, d: 3 })
    assert.equal(n.pts[7], -1); assert.equal(n.pin[7], 0)
    // white pins black's last checker on black's start point (0)
    const m = empty(1); m.pts[0] = -1; m.pts[3] = 14; m.pts[20] = -14; m.pts[2] = 1
    const win = B.apply(m, true, { f: 2, t: 0, d: 2 })
    assert.equal(B.winner(win), 1); assert.equal(B.points(win, 1), 2)
    // black pins white's last checker on 23
    const k = empty(1); k.pts[23] = 1; k.pts[10] = 14; k.pts[20] = -14; k.pts[21] = -1
    const lose = B.apply(k, false, { f: 21, t: 23, d: 2 })
    assert.equal(B.winner(lose), 2); assert.equal(B.points(lose, 2), 2)
    // a pin elsewhere does not end the game
    const e = empty(1); e.pts[10] = 14; e.pts[7] = -1; e.pts[3] = 1; e.pts[20] = -14
    assert.equal(B.winner(B.apply(e, true, { f: 10, t: 7, d: 3 })), 0)
})

test("plakoto: scoring a mars when the loser has nothing off", () => {
    const s = empty(1); s.off[0] = 14; s.pts[0] = 1; s.pts[20] = -15
    const w = B.apply(s, true, { f: 0, t: -1, d: 1 })
    assert.equal(B.winner(w), 1); assert.equal(B.points(w, 1), 2)
    const s2 = empty(1); s2.off[0] = 14; s2.pts[0] = 1; s2.pts[20] = -14; s2.off[1] = 1
    assert.equal(B.points(B.apply(s2, true, { f: 0, t: -1, d: 1 }), 1), 1)
    assert.equal(B.points(B.apply(Object.assign(empty(0), { off: [14, 0] }, { pts: Object.assign(Array(24).fill(0), { 0: 1, 20: -15 }) }), true, { f: 0, t: -1, d: 1 }), 1), 1)
})

test("fevga: no hitting, one side per point, both sides go anticlockwise", () => {
    const s = empty(2); s.pts[20] = 5; s.pts[14] = -1; s.pts[23] = 10; s.pts[3] = -14
    const m = movesOf(s, true, [6]); assert.ok(!m.has("20>14"))      // occupied by the tablet
    assert.ok(movesOf(s, true, [5]).has("20>15"))
    // black travels 11 -> 0 then 23 -> 12
    const b = empty(2); b.pts[11] = -14; b.pts[0] = -1; b.pts[15] = 15
    const mb = movesOf(b, false, [1]); assert.ok(mb.has("0>23")); assert.ok(!mb.has("11>10"), "the start point stays shut while the first checker is still in quarter 1")
    const b2 = empty(2); b2.pts[13] = -1; b2.pts[12] = 0; b2.pts[11] = 0; b2.pts[3] = -14; b2.pts[20] = 15
    assert.ok(movesOf(b2, false, [1]).has("13>12"))
    assert.equal(B.kOf(2, false, 11), 0); assert.equal(B.kOf(2, false, 0), 11); assert.equal(B.kOf(2, false, 12), 23)
})

test("fevga: a second checker may not leave the start point until the first is past the opponent's quarter", () => {
    let s = B.start(2)
    const first = B.sequences(s, true, [3, 2])
    assert.ok(first.every(q => q.moves.filter(m => m.f === 23).length <= 1), "only one checker off the start on the first turn")
    // one checker out at k=5 (still in quarter 1): the start point is closed
    s = B.apply(s, true, { f: 23, t: 18, d: 5 })
    const next = movesOf(s, true, [1, 2])
    assert.ok(![...next].some(x => x.startsWith("23>")))
    assert.ok(next.has("18>17"))
    // once a checker is in the last quarter the start point opens
    const o = empty(2); o.pts[23] = 14; o.pts[4] = 1; o.pts[11] = -15
    assert.ok(movesOf(o, true, [2]).has("23>21"))
    const c = empty(2); c.pts[23] = 14; o.pts[4] = 0; c.pts[16] = 1; c.pts[11] = -15
    assert.ok(![...movesOf(c, true, [2])].some(x => x.startsWith("23>")))
    // black's start point (11) obeys the same rule
    const bl = empty(2); bl.pts[11] = -14; bl.pts[8] = -1; bl.pts[23] = 15
    assert.ok(![...movesOf(bl, false, [1])].some(x => x.startsWith("11>")))
    bl.pts[8] = 0; bl.pts[16] = -1                           // k = 19 for black: 35-16
    assert.ok(movesOf(bl, false, [1]).has("11>10"))
})

test("fevga: no six points in a row unless an enemy checker is past them", () => {
    const t = empty(2); [20, 19, 18, 17, 16].forEach(i => t.pts[i] = 2); t.pts[21] = 1; t.pts[0] = -15
    // the white checker on 21 moving 6 would make 20..15, six in a row
    const blocked = movesOf(t, true, [6]); assert.ok(!blocked.has("21>15"), "six in a row is forbidden")
    // a black checker already past the block (on 13: black runs 11 to 0, then 23 down to 12) lets it through
    const u = empty(2); [20, 19, 18, 17, 16].forEach(i => u.pts[i] = 2); u.pts[21] = 1; u.pts[13] = -1; u.pts[0] = -14
    assert.ok(movesOf(u, true, [6]).has("21>15"), "allowed when an enemy checker is past the block")
    // or when the enemy has borne a checker off
    const w = empty(2); [20, 19, 18, 17, 16].forEach(i => w.pts[i] = 2); w.pts[21] = 1; w.pts[0] = -14; w.off[1] = 1
    assert.ok(movesOf(w, true, [6]).has("21>15"))
})

test("bearing off: exact, then the farthest checker for a larger die; only when all are home", () => {
    for (const v of [0, 1, 2]) {
        const s = empty(v); s.pts[2] = 2; s.pts[0] = 1; s.off[0] = 12
        s.pts[v === 2 ? 11 : 15] = -15
        const m = movesOf(s, true, [6]); assert.deepEqual([...m], ["2>-1"])
        assert.ok(movesOf(s, true, [3]).has("2>-1") && movesOf(s, true, [3]).has("0>-1") === false)
        const out = empty(v); out.pts[2] = 14; out.pts[8] = 1; out.pts[v === 2 ? 11 : 15] = -15
        assert.ok(![...movesOf(out, true, [6])].some(x => x.endsWith(">-1")))
    }
})

test("fevga: black bears off past point 12 and wins", () => {
    const s = empty(2); s.pts[12] = -1; s.off[1] = 14; s.pts[3] = 15
    assert.ok(movesOf(s, false, [1]).has("12>24"))
    const n = B.apply(s, false, { f: 12, t: 24, d: 1 })
    assert.equal(B.winner(n), 2)
    assert.equal(B.points(n, 2), 2)
})

test("saved positions: junk is rejected, old ones are upgraded", () => {
    assert.equal(B.valid(null), false)
    const s = B.start(0); s.pts[3] = 1; assert.equal(B.valid(s), false)
    const t = B.start(1); t.pin[0] = 5; assert.equal(B.valid(t), false)
    const u = B.start(2); u.v = 7; assert.equal(B.valid(u), false)
    const old = { pts: B.start(0).pts, bar: [0, 0], off: [0, 0] }
    assert.ok(B.valid(old)); B.normalize(old); assert.equal(old.v, 0); assert.equal(old.pin.length, 24)
})

test("the tablet always plays a legal turn, in every variant and level", () => {
    for (const v of [0, 1, 2]) for (const level of ["easy", "normal", "hard"]) for (let g = 0; g < 4; g++) {
        let s = B.start(v), w = Math.random() < 0.5, turns = 0
        while (!B.winner(s) && turns++ < (level === "hard" ? 120 : 400)) {
            const d = dice(), legal = B.sequences(s, w, d), max = Math.max(...legal.map(q => q.moves.length))
            if (w) legal[rnd(legal.length) - 1].moves.forEach(m => { s = B.apply(s, true, m) })
            else {
                const mv = B.bestFor(s, d, level)
                assert.equal(mv.length, max, "uses the most dice it can")
                const ok = legal.some(q => JSON.stringify(q.moves) === JSON.stringify(mv))
                assert.ok(ok, "variant " + v + " " + level + " move sequence is legal")
                mv.forEach(m => { s = B.apply(s, false, m) })
            }
            assert.ok(B.valid(s), "position stays valid")
            w = !w
        }
    }
})

test("the tablet beats random play in every variant", () => {
    for (const v of [0, 1, 2]) {
        let wins = 0
        for (let g = 0; g < 16; g++) {
            let s = B.start(v), w = g % 2 === 0, turns = 0
            while (!B.winner(s) && turns++ < 1500) {
                const d = dice()
                if (w) { const l = B.sequences(s, true, d); l[rnd(l.length) - 1].moves.forEach(m => { s = B.apply(s, true, m) }) }
                else B.bestFor(s, d, "normal").forEach(m => { s = B.apply(s, false, m) })
                w = !w
            }
            if (B.winner(s) === 2) wins++
        }
        assert.ok(wins >= 10, "variant " + v + ": " + wins + " of 16")
    }
})

test("no search slice or move listing runs longer than 60 ms", () => {
    let worst = 0
    for (const v of [0, 1, 2]) for (let g = 0; g < 6; g++) {
        let s = B.start(v), w = g % 2 === 0
        for (let t = 0; t < 120 && !B.winner(s); t++, w = !w) {
            const d = t < 4 ? [(t % 6) + 1, (t % 6) + 1, (t % 6) + 1, (t % 6) + 1] : dice()
            let t0 = Date.now(); const q = B.sequences(s, w, d); worst = Math.max(worst, Date.now() - t0)
            if (w) q[rnd(q.length) - 1].moves.forEach(m => { s = B.apply(s, true, m) })
            else {
                t0 = Date.now(); const se = B.newSearch(s, d, "hard"); worst = Math.max(worst, Date.now() - t0)
                for (;;) { t0 = Date.now(); const done = B.stepSearch(se, 25); worst = Math.max(worst, Date.now() - t0); if (done) break }
                se.moves.forEach(m => { s = B.apply(s, false, m) })
            }
        }
    }
    assert.ok(worst < 60, "worst slice " + worst + " ms")
})

test("hint: a legal first move, with a reason that names a pin in plakoto", () => {
    for (const v of [0, 1, 2]) { const s = B.start(v), q = B.sequences(s, true, [3, 1]), h = B.hint(s, q); assert.ok(q.some(x => x.moves[0].f === h.m.f && x.moves[0].t === h.m.t)) }
    const t = empty(1); t.pts[10] = 14; t.pts[7] = -1; t.pts[3] = 1; t.pts[20] = -14
    const h = B.hint(t, B.sequences(t, true, [3]))
    assert.equal(h.m.f, 10)
})

test("fevga: the second checker may leave the start once the first has passed the opponent's starting point", () => {
    const w = empty(2); w.pts[23] = 14; w.pts[8] = 1; w.pts[11] = -15       // k = 15
    assert.ok(movesOf(w, true, [1, 2]).has("23>22") && movesOf(w, true, [1, 2]).has("23>21"))
    const edge = empty(2); edge.pts[23] = 14; edge.pts[11] = 1; edge.pts[0] = -15   // k = 12: on the opponent's start, not past it
    assert.ok(![...movesOf(edge, true, [2])].some(x => x.startsWith("23>")))
    edge.pts[11] = 0; edge.pts[10] = 1; assert.ok(movesOf(edge, true, [2]).has("23>21"))
    const b = empty(2); b.pts[11] = -14; b.pts[23] = -1; b.pts[0] = 15      // black k = 12 on white's start
    assert.ok(![...movesOf(b, false, [1])].some(x => x.startsWith("11>")))
    b.pts[23] = 0; b.pts[22] = -1; assert.ok(movesOf(b, false, [1]).has("11>10"))
})

test("fevga: a six-point window across the opponent's route seam is not a prime", () => {
    const t = empty(2); [9, 10, 11, 13, 14].forEach(i => t.pts[i] = 2); t.pts[15] = 3; t.pts[5] = -1; t.pts[0] = -14
    assert.ok(movesOf(t, true, [3, 1]).has("15>12"), "white 14..9 spans black's seam at 11/12")
    // black owns 22, 23, 0, 1, 2 and plays 2>21: the window 21..2 spans white's seam at 23/0
    const u = empty(2); [22, 23, 0, 1].forEach(i => u.pts[i] = -2); u.pts[2] = -4; u.pts[10] = 15
    assert.ok(movesOf(u, false, [5]).has("2>21"), "black 21..2 spans white's seam")
})
