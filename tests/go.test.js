const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const G = load("Go")
const P = load("GoProblems")

const rnd = () => Math.random()
const put = (n, pts) => { const b = G.newBoard(n); for (const [p, c] of pts) b[p] = c; return b }
const at = (n, r, c) => r * n + c

test("rules: a stone with no liberties is captured", () => {
    // white in the corner (0,0) has one liberty left, (1,0); black takes it and the white stone goes
    const n = 9
    const w = put(n, [[at(n, 0, 0), 2], [at(n, 0, 1), 1]])
    const r = G.place(G.ctx(n), w, at(n, 1, 0), 1, -1)
    assert.ok(r)
    assert.equal(r.cap, 1)
    assert.equal(w[at(n, 0, 0)], 0)
    assert.equal(w[at(n, 1, 0)], 1)
})

test("rules: suicide is refused and leaves the board unchanged", () => {
    const n = 9
    const b = put(n, [[at(n, 0, 1), 2], [at(n, 1, 0), 2]])
    const before = b.slice()
    assert.equal(G.place(G.ctx(n), b, 0, 1, -1), null)
    assert.deepEqual(b, before)
})

test("rules: a stone that captures is not suicide", () => {
    const n = 9
    // black at (0,0) looks surrounded by whites at (0,1) and (1,0), but it takes the white stone at (0,1), which has no liberty left
    const b = put(n, [[at(n, 0, 1), 2], [at(n, 0, 2), 1], [at(n, 1, 1), 1], [at(n, 1, 0), 2]])
    const r = G.place(G.ctx(n), b, at(n, 0, 0), 1, -1)
    assert.ok(r, "illegal?")
    assert.equal(r.cap, 1)           // the white stone at (0,1) has no liberty left and goes
    assert.equal(b[at(n, 0, 1)], 0)
})

test("rules: simple ko", () => {
    const n = 9, g = G.ctx(n)
    // white captures a black stone at (1,1) by playing (1,2); black may not retake at once
    const b = put(n, [[at(n, 0, 1), 2], [at(n, 2, 1), 2], [at(n, 1, 0), 2], [at(n, 1, 1), 1],
                      [at(n, 0, 2), 1], [at(n, 2, 2), 1], [at(n, 1, 3), 1]])
    const r = G.place(g, b, at(n, 1, 2), 2, -1)
    assert.ok(r)
    assert.equal(r.cap, 1)
    assert.equal(r.ko, at(n, 1, 1))
    assert.equal(G.place(g, b.slice(), at(n, 1, 1), 1, r.ko), null, "retaking at once is ko")
    // after another move the retake is allowed again
    const later = G.place(g, b.slice(), at(n, 1, 1), 1, -1)
    assert.ok(later)
})

test("area score: komi 6.5 goes to white", () => {
    const n = 9, b = G.newBoard(n)
    for (let r = 0; r < n; r++) for (let c = 0; c < n; c++) {
        if (c < 4) b[at(n, r, c)] = 1
        else if (c > 4) b[at(n, r, c)] = 2
    }
    const s = G.areaScore(G.ctx(n), b)
    assert.equal(s.b, 36)
    assert.equal(s.w, 36)
    assert.equal(G.diff(G.ctx(n), b), -6.5)
})

test("dead stones are removed before scoring", () => {
    const n = 9, b = put(n, [[at(n, 4, 4), 1]])
    const alive = G.scoreWithDead(G.ctx(n), b, [])
    assert.equal(alive.b, 81)
    assert.equal(alive.w, 0)
    const s = G.scoreWithDead(G.ctx(n), b, [at(n, 4, 4)])
    assert.equal(s.b, 0)
    assert.equal(s.w, 0)
})

test("computer: legal moves within the time budget on 9x9, 13x13 and 19x19", () => {
    for (const n of [9, 13, 19]) {
        const g = G.ctx(n)
        let b = G.newBoard(n), c = 1, ko = -1, moves = 0
        for (let k = 0; k < 4; k++) {
            const t0 = Date.now()
            const r = G.genMove(g, b, c, ko, 400, false, moves, rnd)
            const took = Date.now() - t0
            assert.ok(took < 3000, `n=${n} took ${took} ms`)
            if (r.mv < 0) break
            const res = G.place(g, b, r.mv, c, ko)
            assert.ok(res, `n=${n} illegal move ${r.mv}`)
            ko = res.ko; moves++; c = 3 - c
        }
    }
})

test("computer: takes a stone that is already in atari", () => {
    const n = 9
    let seed = 7
    const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647
    // white stone at (4,4) has one liberty left at (4,5); black to move
    const b = put(n, [[at(n, 4, 4), 2], [at(n, 3, 4), 1], [at(n, 5, 4), 1], [at(n, 4, 3), 1]])
    const r = G.genMove(G.ctx(n), b, 1, -1, 400, false, 5, rnd)
    assert.equal(r.mv, at(n, 4, 5))
})

test("problems: the data is well formed", () => {
    assert.ok(P.PROBLEMS.length >= 60, `only ${P.PROBLEMS.length} problems`)
    for (const p of P.PROBLEMS) {
        assert.ok([5, 6, 7, 9].includes(p.n))
        assert.equal(p.rows.length, p.n)
        for (const row of p.rows) assert.equal(row.split(" ").length, p.n, row)
        assert.ok(p.goal === "capture" || p.goal === "live")
        assert.equal(p.to, 1)
        assert.equal(P.board(p).length, p.n * p.n)
    }
    assert.ok(P.PROBLEMS.some(p => p.goal === "capture") && P.PROBLEMS.some(p => p.goal === "live"))
})

test("problems: every problem has a winning first move, and the stored solution plays through", () => {
    for (let i = 0; i < P.PROBLEMS.length; i++) {
        const p = P.PROBLEMS[i], g = G.ctx(p.n)
        const b = P.board(p), region = G.region(g, b, 1)
        assert.equal(G.terminal(g, b, 1, p.goal), 0, `problem ${i + 1} already decided`)
        const wins = G.winningMoves(g, b, 1, p.goal, p.depth, region, -1)
        assert.ok(wins.length >= 1, `problem ${i + 1} has no winning move`)
        assert.ok(G.isWinningMove(g, b, 1, p.goal, p.depth, region, -1, wins[0]), `problem ${i + 1} check`)
        // play the winning line: player's winning move, then the defender's best reply, until the player wins
        let cur = b.slice(), ko = -1, to = 1, done = false
        for (let step = 0; step < 60 && !done; step++) {
            if (to === 1) {
                const w = G.winningMoves(g, cur, 1, p.goal, p.depth, region, ko)
                assert.ok(w.length >= 1, `problem ${i + 1}: no winning move after ${step} moves`)
                const r = G.place(g, cur, w[0], 1, ko)
                assert.ok(r, `problem ${i + 1}: winning move illegal`)
                ko = r.ko
            } else {
                const d = G.defenderReply(g, cur, 1, p.goal, p.depth, region, ko, 2)
                if (!d) { to = 1; continue }
                const r = G.place(g, cur, d.mv, 2, ko)
                assert.ok(r, `problem ${i + 1}: defender reply illegal`)
                ko = r.ko
            }
            to = 3 - to
            if (G.terminal(g, cur, 1, p.goal) > 0) done = true
            assert.ok(G.terminal(g, cur, 1, p.goal) >= 0, `problem ${i + 1} lost`)
        }
        assert.ok(done, `problem ${i + 1} not solved in the line`)
    }
})
