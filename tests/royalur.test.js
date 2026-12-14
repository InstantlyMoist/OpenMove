const test = require("node:test")
const assert = require("node:assert")
const R = require("./run.js").load("RoyalUr")
const GS = require("./run.js").load("GameSave")

const opt = (v, safe, extra) => R.options(v, safe, extra)
// p0 / p1: lists of positions with a piece; the rest wait in the pool
function mk(o, p0, p1, t, r) {
    const s = R.newState(o || opt("finkel"))
    for (const [p, a] of [[0, p0 || []], [1, p1 || []]]) for (const pos of a) { s.c[p][pos]++; s.c[p][0]-- }
    s.t = t || 0; s.r = r === undefined ? -1 : r
    return s
}
const mv = s => R.moves(s).map(m => m.f + ">" + m.to + (m.cap ? "x" : "")).sort()
function rng(seed) { let x = seed; return () => (x = (x * 1664525 + 1013904223) % 4294967296) / 4294967296 }

test("dice odds are binomial", () => {
    assert.deepEqual(R.ODDS.map(x => x * 16), [1, 4, 6, 4, 1])
    assert.equal(R.count([true, false, true, true]), 3)
    assert.equal(R.count(R.facesFor(3)), 3)
    const hist = [0, 0, 0, 0, 0], g = rng(9)
    for (let i = 0; i < 16000; i++) hist[R.count(R.rollFaces(g))]++
    assert.ok(hist[2] > 5500 && hist[2] < 6500 && hist[0] > 800 && hist[0] < 1200 && hist[4] > 800 && hist[4] < 1200)
})
test("start: seven in the pool, entering lands on the roll, 0 means no move", () => {
    const s = R.roll(R.newState(opt("finkel")), 3)
    assert.equal(s.c[0][0], 7)
    assert.deepEqual(mv(s), ["0>3"])
    assert.deepEqual(mv(R.roll(s, 0)), [])
})
test("no landing on own piece; exact roll to bear off", () => {
    assert.deepEqual(mv(mk(null, [2, 13, 14], [], 0, 2)), ["13>15", "2>4"].sort())      // 14>16 overshoots, 0>2 is occupied
    assert.deepEqual(mv(mk(null, [14], [], 0, 1)), ["0>1", "14>15"])
    assert.deepEqual(mv(mk(null, [14], [], 0, 2)), ["0>2"])
    assert.deepEqual(mv(mk(null, [13, 14], [], 0, 1)), ["0>1", "14>15"])               // 13>14 is blocked by own piece
})
test("landing on an opponent in the shared lane captures", () => {
    const s = mk(null, [3], [6], 0, 3)
    assert.deepEqual(mv(s), ["3>6x"])                                                  // 0>3 is occupied
    const n = R.apply(s, { f: 3, to: 6, cap: true })
    assert.equal(n.c[1][6], 0); assert.equal(n.c[1][0], 7); assert.equal(n.c[0][6], 1); assert.equal(n.t, 1); assert.equal(n.r, -1)
})
test("private lanes are never captured: both players can share a lane number", () => {
    const s = mk(null, [], [3], 0, 3)           // their piece on their square 3, I enter on my square 3
    assert.deepEqual(mv(s), ["0>3"])
    const n = R.apply(s, R.moves(s)[0])
    assert.equal(n.c[1][3], 1); assert.equal(n.c[0][3], 1)
})
test("centre rosette is safe when the option is on, capturable when off", () => {
    assert.deepEqual(mv(mk(opt("finkel", true, true), [5], [8], 0, 3)), ["0>3"])
    assert.deepEqual(mv(mk(opt("finkel", false, true), [5], [8], 0, 3)), ["0>3", "5>8x"])
})
test("rosettes give another roll only when the option is on", () => {
    const s = mk(opt("finkel", true, true), [2], [], 0, 2)
    assert.equal(R.apply(s, { f: 2, to: 4, cap: false }).t, 0)
    const e = mk(opt("finkel", true, true), [6], [], 0, 2)
    assert.equal(R.apply(e, { f: 6, to: 8, cap: false }).t, 0)
    const f = mk(opt("finkel", true, true), [12], [], 0, 2)
    assert.equal(R.apply(f, { f: 12, to: 14, cap: false }).t, 0)
    assert.equal(R.apply(f, { f: 12, to: 14, cap: false }).r, -1)
    const off = mk(opt("finkel", true, false), [2], [], 0, 2)
    assert.equal(R.apply(off, { f: 2, to: 4, cap: false }).t, 1)
    const plain = mk(opt("finkel", true, true), [2], [], 0, 1)
    assert.equal(R.apply(plain, { f: 2, to: 3, cap: false }).t, 1)
})
test("pass hands the turn over", () => { const n = R.pass(mk(null, [], [], 0, 0)); assert.equal(n.t, 1); assert.equal(n.r, -1) })
test("win: seven off in Finkel, five off in Blitz", () => {
    const s = mk(opt("finkel"), [14], [], 0, 1); s.c[0][0] = 0; s.c[0][15] = 6
    assert.equal(R.winner(s), -1)
    const n = R.apply(s, { f: 14, to: 15, cap: false })
    assert.equal(R.winner(n), 0)
    const b = mk(opt("blitz"), [14], [], 1, 1); b.c[1][0] = 2; b.c[1][15] = 4
    assert.equal(R.winner(b), -1)
    b.c[1][14] = 0; b.c[1][15] = 5; b.c[1][0] = 2
    assert.equal(R.winner(b), 1)
    assert.deepEqual(R.moves(R.roll(b, 1)), [])
})
test("a piece count of every game stays 7 per side and no square holds two", () => {
    const g = rng(3)
    for (let k = 0; k < 40; k++) {
        let s = R.newState(opt(k % 2 ? "blitz" : "finkel", k % 3 !== 0, k % 4 !== 0)), n = 0
        while (R.winner(s) < 0 && n++ < 3000) {
            s = R.roll(s, R.count(R.rollFaces(g)))
            const m = R.moves(s)
            s = m.length ? R.apply(s, m[Math.floor(g() * m.length)]) : R.pass(s)
            for (let p = 0; p < 2; p++) assert.equal(s.c[p].reduce((a, b) => a + b, 0), 7)
            assert.ok(R.valid(s) || R.winner(s) >= 0)
        }
        assert.ok(R.winner(s) >= 0, "game ends")
    }
})
test("every computer level only plays legal moves over many random games", () => {
    const g = rng(11)
    for (let level = 0; level < 3; level++) {
        for (let k = 0; k < (level === 2 ? 1 : 25); k++) {
            let s = R.newState(opt(k % 2 ? "blitz" : "finkel", true, k % 3 !== 0)), n = 0
            while (R.winner(s) < 0 && n++ < 3000) {
                s = R.roll(s, R.count(R.rollFaces(g)))
                const m = R.moves(s)
                if (!m.length) { assert.equal(R.aiMove(s, level, g), null); s = R.pass(s); continue }
                const a = R.aiMove(s, level === 2 ? 2 : level, g)
                assert.ok(m.some(x => x.f === a.f && x.to === a.to && x.cap === a.cap), "legal")
                s = R.apply(s, a)
            }
            assert.ok(R.winner(s) >= 0)
        }
    }
})
test("greedy bears off or captures when it can; hard answers within the time budget", () => {
    const cap = mk(null, [3, 6], [10], 0, 4)
    assert.deepEqual(R.greedyMove(cap, rng(1)), { f: 6, to: 10, cap: true })
    const off = mk(null, [14, 5], [9], 0, 1)
    assert.equal(R.greedyMove(off, rng(1)).to, 15)
    const s = mk(null, [2, 5, 9, 13], [3, 6, 10], 0, 2)
    const t0 = Date.now(), m = R.aiMove(s, 2, rng(2))
    assert.ok(Date.now() - t0 < 1800)
    assert.ok(R.moves(s).some(x => x.f === m.f && x.to === m.to))
})
test("hard beats easy clearly", () => {
    const g = rng(21); let hardWins = 0, games = 12
    for (let k = 0; k < games; k++) {
        let s = R.newState(opt("blitz", true, true)), n = 0
        const hard = k % 2           // which side is hard
        while (R.winner(s) < 0 && n++ < 2000) {
            s = R.roll(s, R.count(R.rollFaces(g)))
            const m = R.moves(s)
            if (!m.length) { s = R.pass(s); continue }
            s = R.apply(s, s.t === hard ? R.bestMove(s, 3, 300, g) : R.easyMove(s, g))
        }
        if (R.winner(s) === hard) hardWins++
    }
    assert.ok(hardWins >= 9, "hard won " + hardWins + " of " + games)
})
test("hard (depth 5) is fast enough for a slow tablet and beats normal", () => {
    const g = rng(33); let wins = 0, games = 20, worst = 0, worstS = null
    for (let k = 0; k < games; k++) {
        let s = R.newState(opt("blitz", true, true)), n = 0
        const hard = k % 2
        while (R.winner(s) < 0 && n++ < 2000) {
            s = R.roll(s, R.count(R.rollFaces(g)))
            const m = R.moves(s)
            if (!m.length) { s = R.pass(s); continue }
            const t0 = Date.now()
            const a = s.t === hard ? R.aiMove(s, 2, g) : R.aiMove(s, 1, g)
            if (s.t === hard && Date.now() - t0 >= worst) { worst = Date.now() - t0; worstS = s }
            s = R.apply(s, a)
        }
        if (R.winner(s) === hard) wins++
    }
    // the slowest position again, best of 3, so a busy machine (other tests running) doesn't fail it
    for (let r = 0; r < 3 && worstS; r++) { const t0 = process.hrtime.bigint(); R.aiMove(worstS, 2, rng(r)); worst = Math.min(worst, Number(process.hrtime.bigint() - t0) / 1e6) }
    assert.ok(worst < 60, "slowest hard move " + worst + " ms")
    assert.ok(wins >= 12, "hard won " + wins + " of " + games)
})
test("hint returns a legal move with a reason", () => {
    const s = mk(null, [5, 2], [6], 0, 1)
    const h = R.hint(s, rng(4))
    assert.ok(R.moves(s).some(x => x.f === h.m.f && x.to === h.m.to)); assert.ok(h.why.length > 5)
    assert.equal(R.hint(mk(null, [], [], 0, 0), rng(4)), null)
})
test("saved game validation rejects junk", () => {
    const ok = o => R.valid(o.s)
    const s = mk(null, [3, 6], [9], 1, 2)
    assert.ok(GS.parse(JSON.stringify({ s: s }), ok))
    assert.equal(GS.parse("", ok), null); assert.equal(GS.parse("{not json", ok), null); assert.equal(GS.parse("[]", ok), null)
    const bad = f => { const c = JSON.parse(JSON.stringify(s)); f(c); return GS.parse(JSON.stringify({ s: c }), ok) }
    assert.equal(bad(c => { c.c[0][5] = 2 }), null)                     // two on a square (and wrong total)
    assert.equal(bad(c => { c.c[0][0] = 9 }), null)                     // wrong total
    assert.equal(bad(c => { c.c[1].pop() }), null)
    assert.equal(bad(c => { c.t = 2 }), null)
    assert.equal(bad(c => { c.r = 5 }), null)
    assert.equal(bad(c => { c.o.goal = 3 }), null)
    assert.equal(bad(c => { c.c[0][0]--; c.c[0][9]++; }), null)           // both sides on shared square 9
    assert.equal(bad(c => { c.c[0][0] -= 0; c.c[0][15] = 7; c.c[0][0] = 0; c.c[0][3] = 0; c.c[0][6] = 0 }), null)   // already won
    assert.equal(GS.parse(JSON.stringify({ s: null }), ok), null)
})
