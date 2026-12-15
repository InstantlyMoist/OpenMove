const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const M = load("MancalaAI")

const mk = (v, b, o) => Object.assign(M.newGame(v), { b }, o || {})
const total = st => st.b.reduce((a, x) => a + x, 0) + (st.v === "kalah" ? 0 : st.sc[0] + st.sc[1])

// ---- Oware ----
test("oware: start, a sowing with a lap skips the house it started from", () => {
    assert.deepEqual(M.newGame("oware").b, new Array(12).fill(4))
    const b = new Array(12).fill(0); b[0] = 12; b[6] = 1
    const r = M.play(mk("oware", b), 0)
    assert.equal(r.st.b[0], 0)                              // never refilled
    assert.deepEqual(r.st.b.slice(1, 6), [2, 1, 1, 1, 1])  // the twelfth seed lands in house 1 again
    assert.equal(r.st.b[6], 2)
    assert.equal(r.last, 1)
    assert.equal(total(r.st), 13)
})

test("oware: captures 2s and 3s backwards from the last house, stops at another count", () => {
    const b = new Array(12).fill(0)
    b[5] = 1; b[6] = 1; b[7] = 2; b[8] = 4; b[9] = 1; b[10] = 3; b[0] = 0
    b[4] = 1                                                   // sowing house 4 (one seed) lands in 5, not a capture
    // house 5 (1 seed) lands in 6 making 2: captured; 5 behind is side 0 so it stops
    let r = M.play(mk("oware", b), 5)
    assert.equal(r.cap, 2); assert.equal(r.st.sc[0], 2); assert.equal(r.st.b[6], 0)
    // chain: houses 7,8 hold 1 and 2 -> sow 6 seeds ending at 8 making 3 and 7 making 2
    const c = new Array(12).fill(0)
    c[0] = 8; c[7] = 1; c[8] = 2; c[9] = 5; c[3] = 1
    r = M.play(mk("oware", c), 0)                              // seeds into 1..8: 7 becomes 2, 8 becomes 3
    assert.equal(r.last, 8)
    assert.equal(r.cap, 5); assert.equal(r.st.b[7], 0); assert.equal(r.st.b[8], 0); assert.equal(r.st.b[9], 5)
    // a 4 behind a capturable house stops the chain
    const d = new Array(12).fill(0)
    d[5] = 3; d[6] = 3; d[7] = 4; d[8] = 1; d[9] = 1; d[10] = 5
    r = M.play(mk("oware", d), 5)                               // 6 -> 4, 7 -> 5, 8 -> 2: capture 8 only
    assert.equal(r.last, 8); assert.equal(r.cap, 2); assert.equal(r.st.b[7], 5)
    // own side is never captured
    const e = new Array(12).fill(0); e[0] = 1; e[1] = 1; e[6] = 1
    r = M.play(mk("oware", e), 0)
    assert.equal(r.cap, 0)
})

test("oware: a grand slam captures nothing", () => {
    const s = new Array(12).fill(0)
    s[5] = 2; s[6] = 1; s[7] = 2; s[0] = 1                    // 5 sows into 6 and 7: 2 and 3, together everything they own
    const r = M.play(mk("oware", s), 5)
    assert.equal(r.grand, true); assert.equal(r.cap, 0); assert.equal(r.st.sc[0], 0)
    assert.deepEqual(r.st.b.slice(6, 8), [2, 3])
    s[11] = 1                                                  // one more seed elsewhere: a normal capture
    const r2 = M.play(mk("oware", s), 5)
    assert.equal(r2.cap, 5); assert.equal(r2.grand, false)
})

test("oware: an empty opponent must be fed; with no way to feed the game ends", () => {
    const b = new Array(12).fill(0); b[0] = 1; b[3] = 2; b[4] = 2; b[5] = 1
    assert.deepEqual(M.legal(mk("oware", b)), [4, 5])          // only houses 4 and 5 reach the other side
    const c = new Array(12).fill(0); c[0] = 1; c[1] = 2
    assert.deepEqual(M.legal(mk("oware", c)), [])
    const t = new Array(12).fill(0); t[0] = 1; t[11] = 1       // the tablet sows its last seed onto your side
    const r = M.play(mk("oware", t, { turn: 1 }), 11)
    assert.equal(r.over, true)                                  // you cannot feed the empty tablet: you keep your 2
    assert.equal(r.st.sc[0], 2); assert.equal(r.st.sc[1], 0); assert.equal(total(r.st), 2)
    const f = new Array(12).fill(0); f[5] = 1; f[0] = 1; f[7] = 1
    const q = M.play(mk("oware", f), 5)                         // an ordinary move goes on
    assert.equal(q.over, false); assert.equal(q.st.turn, 1)
})

test("oware: more than 24 wins at once; 24-24 is a draw", () => {
    const b = new Array(12).fill(0); b[5] = 1; b[6] = 1; b[11] = 3
    const r = M.play(mk("oware", b, { sc: [24, 20] }), 5)
    assert.equal(r.cap, 2); assert.equal(r.over, true); assert.equal(M.result(r.st), 1)
    assert.equal(r.st.b[11], 3)                                 // the rest stays unswept
    const q = M.play(mk("oware", b, { sc: [22, 24] }), 5)       // 24-24: the game goes on
    assert.equal(q.over, false); assert.equal(M.score(q.st, 0), 24)
    assert.equal(M.result(mk("oware", new Array(12).fill(0), { sc: [24, 24] })), 0)
})

test("oware: 100 moves without a capture end the game, seeds to their owners", () => {
    const b = new Array(12).fill(0); b[0] = 1; b[6] = 1; b[1] = 1
    const r = M.play(mk("oware", b, { quiet: 99 }), 0)
    assert.equal(r.over, true)
    assert.equal(r.st.sc[0], 2); assert.equal(r.st.sc[1], 1)
})

// ---- Toguz Kumalak ----
test("toguz: first stone goes back in the house, a single stone moves on", () => {
    const g = M.newGame("toguz")
    assert.equal(g.b.length, 18)
    const r = M.play(g, 2)                                      // 9 stones: houses 2..10, the last in 10 makes 10: captured
    assert.equal(r.last, 10)
    assert.equal(r.st.b[2], 1); assert.equal(r.st.b[3], 10); assert.equal(r.st.b[9], 10)
    assert.equal(r.cap, 10); assert.equal(r.st.b[10], 0); assert.equal(r.st.sc[0], 10)
    const b = new Array(18).fill(0); b[3] = 1; b[4] = 2; b[9] = 1
    const s = M.play(mk("toguz", b), 3)
    assert.equal(s.st.b[3], 0); assert.equal(s.st.b[4], 3); assert.equal(s.last, 4)
    const t = M.play(mk("toguz", b), 4)                         // 2 stones: 4 and 5
    assert.equal(t.st.b[4], 1); assert.equal(t.st.b[5], 1)
})

test("toguz: even count on the opponent's side is captured, odd is not", () => {
    const b = new Array(18).fill(1); b[0] = 2; b[9] = 1; b[10] = 2
    const r = M.play(mk("toguz", b), 0)                         // stones in 0,1: last on own side
    assert.equal(r.cap, 0)
    const c = new Array(18).fill(1); c[8] = 2
    const q = M.play(mk("toguz", c), 8)                         // 8 and 9: 9 becomes 2
    assert.equal(q.last, 9); assert.equal(q.cap, 2); assert.equal(q.st.b[9], 0)
    const d = new Array(18).fill(1); d[8] = 2; d[9] = 2
    const q2 = M.play(mk("toguz", d), 8)                        // 9 becomes 3: tuzdyk, house 1 of the opponent
    assert.equal(q2.tuz, true); assert.equal(q2.st.tz[0], 9); assert.equal(q2.st.sc[0], 3)
})

test("toguz: tuzdyk rules - not the 9th house, one each, not the mirror of the other's", () => {
    const zero = () => new Array(18).fill(0)
    let b = zero(); b[8] = 10; b[17] = 2                         // 8..17: the opponent's 9th house reaches 3
    let r = M.play(mk("toguz", b), 8)
    assert.equal(r.last, 17); assert.equal(r.st.b[17], 3); assert.equal(r.tuz, false); assert.equal(r.st.tz[0], -1)
    b = zero(); b[8] = 2; b[9] = 2; b[0] = 1; b[17] = 1         // 9 reaches 3: house 1 of the opponent
    r = M.play(mk("toguz", b), 8)
    assert.equal(r.tuz, true); assert.equal(r.st.tz[0], 9); assert.equal(r.st.b[9], 0); assert.equal(r.st.sc[0], 3)
    b = zero(); b[8] = 4; b[11] = 2; b[0] = 1                   // already owns one (house 9): a 3 elsewhere stays a 3
    r = M.play(mk("toguz", b, { tz: [9, -1] }), 8)
    assert.equal(r.last, 11); assert.equal(r.st.b[11], 3); assert.equal(r.tuz, false); assert.equal(r.st.tz[0], 9)
    assert.equal(r.st.sc[0], 1)                                  // the stone that fell into the tuzdyk
    b = zero(); b[0] = 12; b[11] = 2; b[17] = 1                  // 0..11: house 3 of the opponent reaches 3
    r = M.play(mk("toguz", b, { tz: [-1, 2] }), 0)               // the tablet's tuzdyk is your house 3: the mirror
    assert.equal(r.last, 11); assert.equal(r.tuz, false)
    r = M.play(mk("toguz", b, { tz: [-1, 3] }), 0)               // elsewhere: allowed
    assert.equal(r.tuz, true); assert.equal(r.st.tz[0], 11)
    // the tablet makes one in your house 2 (index 1)
    const t = mk("toguz", zero(), { turn: 1 }); t.b[9] = 11; t.b[1] = 2
    r = M.play(t, 9)                                             // 9..17, 0, 1: index 1 reaches 3
    assert.equal(r.last, 1); assert.equal(r.tuz, true); assert.equal(r.st.tz[1], 1)
})

test("toguz: stones landing in a tuzdyk go to its owner", () => {
    const b = new Array(18).fill(0); b[0] = 3; b[17] = 1; b[5] = 1
    const r = M.play(mk("toguz", b, { tz: [-1, 1] }), 0)         // 0, 1 (tablet's tuzdyk), 2
    assert.equal(r.st.sc[1], 1); assert.equal(r.st.b[1], 0); assert.equal(r.st.b[2], 1)
    assert.equal(total(r.st), 5)
})

test("toguz: no stones for the next player ends it, each side keeps its own", () => {
    const b = new Array(18).fill(0); b[0] = 1; b[1] = 3
    const r = M.play(mk("toguz", b, { sc: [10, 20] }), 0)        // the opponent has nothing to move
    assert.equal(r.over, true); assert.equal(r.st.sc[0], 10 + 4); assert.equal(r.st.sc[1], 20)
    assert.equal(M.result(mk("toguz", new Array(18).fill(0), { sc: [81, 81] })), 0)
    const w = new Array(18).fill(0); w[8] = 1; w[9] = 1; w[17] = 5
    const win = M.play(mk("toguz", w, { sc: [80, 70] }), 8)      // 9 becomes 2: captured, 82 wins at once
    assert.equal(win.cap, 2); assert.equal(win.over, true); assert.equal(M.score(win.st, 0), 82)
    assert.equal(win.st.b[17], 5)
})

test("kalah: 4 seeds each, extra turn from the house next to the store, capture", () => {
    const g = M.newGame("kalah")
    assert.equal(g.b.length, 14)
    const r = M.play(g, 2)
    assert.equal(r.extra, true); assert.equal(r.st.turn, 0); assert.equal(r.st.b[6], 1)
    const b = new Array(14).fill(0); b[0] = 1; b[11] = 2; b[12] = 1
    const c = M.play(mk("kalah", b), 0)                          // lands in the empty house 1, opposite is house 11
    assert.equal(c.cap, 3); assert.equal(c.st.b[6], 3); assert.equal(c.st.b[11], 0)
})

test("valid(): good saves pass, junk is refused", () => {
    for (const v of M.VARIANTS) assert.ok(M.valid(M.newGame(v)), v)
    const g = M.newGame("toguz")
    assert.ok(!M.valid(Object.assign({}, g, { v: "chess" })))
    assert.ok(!M.valid(Object.assign({}, g, { b: g.b.slice(1) })))
    assert.ok(!M.valid(Object.assign({}, g, { turn: 2 })))
    const bad = M.newGame("oware"); bad.b[3] = 5
    assert.ok(!M.valid(bad))
    const neg = M.newGame("oware"); neg.b[3] = -4; neg.b[4] = 12
    assert.ok(!M.valid(neg))
    const tz = M.newGame("toguz"); tz.tz = [3, -1]                // a tuzdyk on your own side
    assert.ok(!M.valid(tz))
    const ok = M.newGame("toguz"); ok.b[9] = 0; ok.sc[0] = 9; ok.tz[0] = 9
    assert.ok(M.valid(ok))
    const mirror = M.newGame("toguz"); mirror.b[9] = 0; mirror.b[2] = 0; mirror.sc = [9, 9]; mirror.tz = [9, 0]
    assert.ok(!M.valid(mirror))                                   // 9 and 0 are both house 1
    assert.ok(!M.valid(Object.assign(M.newGame("kalah"), { b: [0, 0, 0, 0, 0, 0, 24, 0, 0, 0, 0, 0, 0, 24] })))   // nobody can move
})

// ---- AI ----
function randomGame(v, rnd) {
    let st = M.newGame(v), plies = 0
    while (!st.over && plies < 600) {
        const mv = M.legal(st)
        assert.ok(mv.length > 0, "a live game has a move")
        st = M.play(st, mv[Math.floor(rnd() * mv.length)]).st
        assert.equal(total(st), M.SEEDS[v], v + " seeds are conserved")
        plies++
    }
    return st
}
let seed = 7
const rnd = () => (seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff

test("random games end with every seed counted and a result", () => {
    for (const v of M.VARIANTS) for (let i = 0; i < 25; i++) {
        const st = randomGame(v, rnd)
        assert.ok(st.over, v + " ended")
        if (v === "kalah") assert.equal(M.score(st, 0) + M.score(st, 1), 48)
        else if (st.sc[0] + st.sc[1] + M.seeds(st, 0) + M.seeds(st, 1) !== M.SEEDS[v]) assert.fail("seeds lost")
        assert.ok(M.score(st, 0) + M.score(st, 1) <= M.SEEDS[v])
        if (v === "toguz") assert.ok(st.tz[0] < 0 || st.tz[0] % 9 !== st.tz[1] % 9)
    }
})

test("the AI only plays legal moves, at every level, in all variants", () => {
    for (const v of M.VARIANTS) for (const lv of ["easy", "normal", "hard"]) {
        let st = M.newGame(v), plies = 0
        while (!st.over && plies < 400) {
            const mv = M.legal(st)
            const S = M.newSearch(st, Object.assign({}, M.LEVELS[lv], { ms: 40, depth: Math.min(3, M.LEVELS[lv].depth), rnd }))
            while (!M.stepSearch(S, 0, 50)) { /* sliced */ }
            const pit = M.searchMove(S)
            assert.ok(mv.includes(pit), v + " " + lv)
            st = M.play(st, pit).st; plies++
        }
        assert.ok(plies > 5)
    }
})

test("the search finds a capture and a free turn, and is the same sliced or whole", () => {
    const b = new Array(14).fill(0); b[2] = 4; b[0] = 1; b[10] = 3; b[12] = 3; b[13] = 0
    const g = mk("kalah", b)
    assert.equal(M.bestMove(g, { depth: 4 }), 2)                  // house 2 holds 4: lands in the store
    const o = new Array(12).fill(0); o[5] = 1; o[6] = 1; o[7] = 5; o[4] = 1; o[11] = 5
    const og = mk("oware", o)
    assert.equal(M.bestMove(og, { depth: 3 }), 5)                 // 6 becomes 2 and is captured
    const t = M.newGame("toguz")
    const whole = M.bestMove(t, { depth: 4, rnd: () => 0.5 })
    const S = M.newSearch(t, { depth: 4, rnd: () => 0.5 })
    let steps = 0
    while (!M.stepSearch(S, 0, 37)) steps++
    assert.ok(steps > 3)
    assert.equal(M.searchMove(S), whole)
})

test("alpha-beta agrees with a plain minimax at the same depth", () => {
    const plain = (st, d, p) => {
        if (st.over) return M.score(st, p) - M.score(st, 1 - p) > 0 ? 10000 + 100 * (M.score(st, p) - M.score(st, 1 - p)) : M.score(st, p) === M.score(st, 1 - p) ? 0 : -10000 + 100 * (M.score(st, p) - M.score(st, 1 - p))
        if (d === 0) return M.evalSt(st, p)
        const vals = M.legal(st).map(m => plain(M.play(st, m).st, d - 1, p))
        return st.turn === p ? Math.max(...vals) : Math.min(...vals)
    }
    for (const v of M.VARIANTS) {
        let st = M.newGame(v)
        for (let k = 0; k < 6; k++) st = M.play(st, M.legal(st)[k % M.legal(st).length]).st
        const mv = M.legal(st), vals = mv.map(m => { const r = M.play(st, m); return r.over ? plain(r.st, 0, st.turn) : plain(r.st, 2, st.turn) })
        const best = Math.max(...vals)
        const pick = M.bestMove(st, { depth: 3, rnd: () => 0.3 })
        assert.equal(vals[mv.indexOf(pick)], best, v)
    }
})

test("no search slice runs longer than 60 ms", () => {
    let worst = 0
    for (const v of M.VARIANTS) {
        let st = M.newGame(v)
        for (let plies = 0; plies < 6 && !st.over; plies++) {
            const S = M.newSearch(st, Object.assign({}, M.LEVELS.hard, { ms: 300 }))
            while (true) {
                const t0 = Date.now(), done = M.stepSearch(S, 30)
                worst = Math.max(worst, Date.now() - t0)
                if (done) break
            }
            st = M.play(st, M.searchMove(S)).st
        }
    }
    assert.ok(worst < 60, "slice took " + worst + " ms")
})

test("oware: the same position a third time ends the game, seeds to their owners", () => {
    // two lone seeds chase each other round the board: you on 0/1, the tablet on 6/7, nothing is ever captured
    const b = new Array(12).fill(0); b[0] = 1; b[6] = 1
    let st = mk("oware", b, { hist: [] })
    let ended = -1
    for (let i = 0; i < 80 && ended < 0; i++) {
        const mv = M.legal(st)
        const r = M.play(st, mv[0]); st = r.st
        if (r.over) ended = i
    }
    assert.ok(ended >= 0 && ended < 40, "ended after " + ended)
    assert.equal(st.why, "repeat"); assert.ok(st.quiet < 100)
    assert.equal(M.SEEDS.oware, 48)
    assert.equal(st.sc[0] + st.sc[1], 2)
})

test("oware: a capture resets the position history; the quiet cap reports why", () => {
    const b = new Array(12).fill(0); b[5] = 1; b[6] = 1; b[0] = 1; b[11] = 3
    const r = M.play(mk("oware", b, { hist: ["x", "y"] }), 5)
    assert.equal(r.cap, 2); assert.equal(r.st.hist.length, 1)
    const q = new Array(12).fill(0); q[0] = 1; q[6] = 1; q[1] = 1
    assert.equal(M.play(mk("oware", q, { quiet: 99 }), 0).why, "quiet")
    assert.equal(M.newGame("oware").hist.length, 1)
    const saved = JSON.parse(JSON.stringify(M.newGame("oware")))
    assert.deepEqual(M.restore(saved).hist, saved.hist)
    assert.equal(M.restore(Object.assign({}, saved, { hist: [1, 2] })).hist.length, 1)    // junk history: starts again
})

test("a save in the old format (Kalah game kept inside mancala) is a valid Kalah game", () => {
    // what the shipped version wrote: { rec, level, game: { b, turn, last, hints } }
    const old = { rec: [3, 2, 1], level: 2, game: { b: [4, 0, 5, 5, 5, 1, 1, 4, 4, 4, 4, 4, 4, 3], turn: 0, last: 5, hints: 1 } }
    assert.equal(old.game.b.length, 14)
    const o = { v: "kalah", b: old.game.b, turn: old.game.turn, last: old.game.last, hints: old.game.hints }
    assert.ok(M.valid(o))
    const g = M.restore(o)
    assert.equal(g.v, "kalah"); assert.equal(g.turn, 0); assert.deepEqual(g.b, old.game.b)
})

test("hints: legal, give a reason; none when the game is over", () => {
    for (const v of M.VARIANTS) {
        const g = M.newGame(v), h = M.hint(g)
        assert.ok(M.legal(g).includes(h.pit)); assert.ok(h.why)
    }
    const b = new Array(18).fill(0); b[8] = 2; b[9] = 2
    b[0] = 1; b[13] = 5
    const h = M.hint(mk("toguz", b))
    assert.equal(h.pit, 8); assert.match(h.why, /tuzdyk/)
    const oware = new Array(12).fill(0); oware[5] = 1; oware[6] = 1; oware[11] = 4; oware[0] = 3
    assert.match(M.hint(mk("oware", oware)).why, /Captures/)
})
