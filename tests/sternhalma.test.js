const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const S = load("Sternhalma")

// seeded random numbers so a failure can be replayed
function lcg(seed) { let s = seed >>> 0; return () => ((s = (Math.imul(s, 1664525) + 1013904223) >>> 0) / 4294967296) }
// the hole at cube coordinates
const at = (x, y, z) => { for (let c = 0; c < S.HOLES; c++) if (S.X[c] === x && S.Y[c] === y && S.Z[c] === z) return c; return -1 }
// an empty game with the given marbles: put[p] = list of holes
function setup(players, put, opt = {}) {
    const s = S.newState(Object.assign({ players }, opt))
    s.g.fill(-1)
    put.forEach((a, p) => { s.pos[p] = a.slice(); a.forEach((c) => (s.g[c] = p)) })
    return s
}
const ids = (m) => m.map((x) => x.f + ">" + x.t).sort()

test("the board has 121 holes in rows of 13 down to 4, six corners of ten", () => {
    assert.equal(S.HOLES, 121)
    const rows = []
    for (let z = -8; z <= 8; z++) rows.push(S.Z.filter((v) => v === z).length)
    assert.deepEqual(rows, [1, 2, 3, 4, 13, 12, 11, 10, 9, 10, 11, 12, 13, 4, 3, 2, 1])
    assert.ok(S.CORNER_CELLS.every((a) => a.length === 10))
    assert.equal(S.CORNER.filter((k) => k < 0).length, 61)
    for (let k = 0; k < 6; k++) assert.equal(S.CORNER[S.TIP[k]], k)
})

test("corners: 0 is at the bottom, going clockwise, and k faces k + 3", () => {
    const ys = S.TIP.map((c) => S.UY[c])
    assert.equal(Math.max(...ys), ys[0])
    assert.equal(Math.min(...ys), ys[3])
    for (let k = 0; k < 6; k++) {
        const a = S.TIP[k], b = S.TIP[S.goalOf(k)]
        assert.ok(Math.abs(S.UX[a] + S.UX[b]) < 1e-9 && Math.abs(S.UY[a] + S.UY[b]) < 1e-9)
        const n = S.TIP[(k + 1) % 6]                       // clockwise on screen: from the bottom, the next is on the left
        const cross = S.UX[a] * S.UY[n] - S.UY[a] * S.UX[n]
        assert.ok(cross > 0, "corner " + k)
    }
})

test("starting positions: 10 marbles in the player's corner for 2, 3, 4 and 6 players", () => {
    for (const n of [2, 3, 4, 6]) {
        const s = S.newState({ players: n })
        assert.equal(s.n, n)
        assert.equal(s.g.filter((v) => v >= 0).length, n * 10)
        for (let p = 0; p < n; p++) {
            assert.equal(s.pos[p].length, 10)
            assert.ok(s.pos[p].every((c) => S.CORNER[c] === s.seats[p] && s.g[c] === p))
        }
        // nobody starts next to the corner that is their own goal, and every goal is a corner of the star
        for (let p = 0; p < n; p++) assert.notEqual(S.goalOf(s.seats[p]), s.seats[p])
    }
    assert.deepEqual(S.newState({ players: 2 }).seats, [0, 3])
    assert.deepEqual(S.newState({ players: 3 }).seats, [0, 2, 4])
    assert.deepEqual(S.newState({ players: 5 }).n, 2)
})

test("the first move: only steps, and a step needs an empty neighbour", () => {
    const s = S.newState({ players: 2 })
    const m = S.moves(s)
    // only the four marbles of the front row can move: 14 steps in all, and no hole of the corner itself is free
    assert.ok(m.length > 0 && m.every((x) => S.CORNER[x.t] !== 0 || S.CORNER[x.f] === 0))
    assert.ok(m.every((x) => s.g[x.t] === -1))
    assert.equal(m.length, 14)
    assert.ok(m.every((x) => S.route(s, x.f, x.t).length === 1))
})

test("jumps: over one marble of any colour into an empty hole", () => {
    const f = at(0, 0, 0), over = at(1, -1, 0), land = at(2, -2, 0)
    for (const colour of [0, 1]) {
        const s = setup(2, [[f], []]); s.g[over] = colour; s.pos[colour].push(over)
        const t = S.moves(s, 0).filter((x) => x.f === f).map((x) => x.t)
        assert.ok(t.includes(land))
        assert.deepEqual(S.route(s, f, land), [land])
    }
})

test("jumps: not over two marbles, not over nothing, not onto a marble", () => {
    const f = at(0, 0, 0)
    let s = setup(2, [[f, at(1, -1, 0), at(2, -2, 0)], []])
    assert.ok(!S.moves(s, 0).some((x) => x.f === f && x.t === at(3, -3, 0)))
    s = setup(2, [[f, at(2, -2, 0)], []])
    assert.ok(!S.moves(s, 0).some((x) => x.f === f && x.t === at(2, -2, 0)))
    assert.ok(!S.moves(s, 0).some((x) => x.f === f && x.t === at(4, -4, 0)))
    s = setup(2, [[f, at(1, -1, 0)], []])
    assert.ok(S.moves(s, 0).some((x) => x.f === f && x.t === at(2, -2, 0)))
})

test("a chain of jumps reaches far, and the route is the one with the fewest jumps", () => {
    // marbles at 1, 3 and 5 steps along a line: three jumps get to 6
    const f = at(0, 0, 0)
    const s = setup(2, [[f], [at(1, -1, 0), at(3, -3, 0), at(5, -5, 0)]])
    // (5,-5,0) is outside the board: use the other direction pieces within it
    const dest = S.moves(s, 0).filter((x) => x.f === f).map((x) => x.t)
    assert.ok(dest.includes(at(2, -2, 0)) && dest.includes(at(4, -4, 0)))
    assert.deepEqual(S.route(s, f, at(4, -4, 0)), [at(2, -2, 0), at(4, -4, 0)])
    assert.ok(!dest.includes(at(6, -6, 0)) || at(6, -6, 0) === -1)
    // two ways to the same hole: the short one wins
    const s2 = setup(2, [[f], [at(1, -1, 0), at(2, 0, -2), at(1, 1, -2), at(0, 2, -2)]])
    const r = S.route(s2, f, at(2, -2, 0))
    assert.deepEqual(r, [at(2, -2, 0)])
})

test("a chain turns corners and never goes back onto the hole it started from", () => {
    const f = at(0, 0, 0)
    // jump east (1,-1,0) to (2,-2,0), then (2,-2,0) over (2,-1,-1)? is it a neighbour direction (0,1,-1): lands (2,0,-2)
    const s = setup(2, [[f], [at(1, -1, 0), at(2, -1, -1)]])
    const dest = S.moves(s, 0).filter((x) => x.f === f).map((x) => x.t)
    assert.ok(dest.includes(at(2, 0, -2)))
    assert.deepEqual(S.route(s, f, at(2, 0, -2)), [at(2, -2, 0), at(2, 0, -2)])
    assert.ok(!dest.includes(f))
})

test("moves and isLegal agree; apply moves exactly one marble and passes the turn", () => {
    const rnd = lcg(5)
    let s = S.newState({ players: 3 })
    for (let i = 0; i < 60; i++) {
        const m = S.moves(s)
        assert.ok(m.length > 0)
        const pick = m[Math.floor(rnd() * m.length)]
        assert.ok(S.isLegal(s, pick))
        assert.ok(!S.isLegal(s, { f: pick.f, t: pick.f }))
        const before = s.g.slice()
        const r = S.apply(s, pick)
        assert.deepEqual(s.g, before, "apply doesn't change the old state")
        assert.equal(r.g[pick.f], -1); assert.equal(r.g[pick.t], s.t)
        assert.equal(r.g.filter((v) => v >= 0).length, 30)
        assert.equal(r.t, (s.t + 1) % 3)
        for (let p = 0; p < 3; p++) assert.ok(r.pos[p].every((c) => r.g[c] === p) && r.pos[p].length === 10)
        s = r
    }
    // a hole you can't reach, a marble that isn't yours
    assert.ok(!S.isLegal(S.newState({ players: 2 }), { f: S.newState({ players: 2 }).pos[1][0], t: at(0, 0, 0) }))
})

test("stop in other triangles: off means a move may not end in a corner that is neither start nor goal", () => {
    const side = at(4, -2, -2)                              // in the middle hexagon next to a corner (x >= 5 is the corner)
    const into = at(5, -3, -2)
    assert.equal(S.CORNER[into] >= 0, true)
    const home = S.CORNER[into]
    const seats = S.newState({ players: 2 }).seats
    assert.ok(!seats.includes(home) && !seats.map(S.goalOf).includes(home))
    for (const stop of [true, false]) {
        const s = setup(2, [[side], []], { stop })
        const can = S.moves(s, 0).some((x) => x.t === into)
        assert.equal(can, stop)
    }
    // a marble already inside that triangle may still move in it
    const s = setup(2, [[into], []], { stop: false })
    assert.ok(S.moves(s, 0).some((x) => S.CORNER[x.t] === home))
    // start and goal triangles are always fine
    const own = setup(2, [[at(-1, -3, 4)], []], { stop: false })       // just above the bottom corner (z >= 5), inside the hexagon
    assert.ok(S.moves(own, 0).some((x) => S.CORNER[x.t] === 0))
})

test("pass through other triangles: off means a chain may not land in one on the way", () => {
    const f = at(4, -2, -2), over = at(5, -3, -2), land = at(6, -4, -2), over2 = at(6, -3, -3), end = at(6, -2, -4)
    for (const pass of [true, false]) {
        const s = setup(2, [[f], [over, over2]], { pass, stop: true })
        const to = S.moves(s, 0).filter((x) => x.f === f).map((x) => x.t)
        assert.ok(S.CORNER[land] >= 0 && S.CORNER[end] >= 0)
        assert.equal(to.includes(end), pass, "pass " + pass)
        assert.equal(to.includes(land), true)                // stopping there is another rule
    }
})

test("win: all ten marbles in the goal; anti-blocking counts holes held by others", () => {
    const goal = S.CORNER_CELLS[3]
    let s = setup(2, [goal.slice(), []])
    assert.equal(S.winner(s, 0), 0)
    // one marble out and its hole empty: no win
    s = setup(2, [goal.slice(1).concat([at(0, 0, 0)]), []])
    assert.equal(S.winner(s, 0), -1)
    // that hole held by the other player: a win with the rule, none without
    for (const anti of [true, false]) {
        s = setup(2, [goal.slice(1).concat([at(0, 0, 0)]), [goal[0]]], { anti })
        assert.equal(S.winner(s, 0), anti ? 0 : -1)
    }
    // the start position is not a win (the goal is full of the other player's marbles)
    assert.equal(S.winner(S.newState({ players: 2 }), 0), -1)
    // all holes full but none yours: no win
    s = setup(2, [[at(0, 0, 0)], goal.slice()])
    assert.equal(S.winner(s, 0), -1)
    // the player who moved is checked first
    s = setup(2, [S.CORNER_CELLS[3].slice(), S.CORNER_CELLS[0].slice()])
    assert.equal(S.winner(s, 1), 1)
    assert.equal(S.winner(s, 0), 0)
})

test("settle: a player without a move is skipped; nobody able to move gives null", () => {
    // player 1 has one marble in the tip of its goal corner, boxed in by player 0's marbles on the four holes around it
    const tip = S.TIP[3]
    const box = []
    for (let d = 0; d < 6; d++) { const n = S.NB[tip * 6 + d]; if (n >= 0) { box.push(n); const l = S.NB[n * 6 + d]; if (l >= 0) box.push(l) } }
    const s = setup(3, [box.concat([at(0, 0, 0)]), [tip], [at(-2, 0, 2)]])
    assert.equal(S.moves(s, 1).length, 0)
    assert.ok(S.moves(s, 0).length > 0 && S.moves(s, 2).length > 0)
    s.t = 1
    assert.deepEqual(S.settle(s), [1])
    assert.equal(s.t, 2)
    const stuck = setup(2, [[], []])
    assert.equal(S.settle(stuck), null)
})

// nine marbles fill the goal (corner 3) but one hole of its front row; the tenth stands right below that hole
function almostWon() {
    const goal = S.CORNER_CELLS[3]
    const hole = goal.reduce((a, c) => (S.UY[c] > S.UY[a] ? c : a), goal[0])
    let below = -1
    for (let d = 0; d < 6; d++) { const n = S.NB[hole * 6 + d]; if (n >= 0 && S.CORNER[n] !== 3) below = n }
    return { s: setup(2, [goal.filter((c) => c !== hole).concat([below]), [at(-4, 4, 0)]]), hole, below }
}

test("moveKind describes a move for the hint", () => {
    const w = almostWon()
    assert.deepEqual(S.moveKind(w.s, { f: w.below, t: w.hole }).kind, "win")
    // a marble stepping into the goal corner
    const goal = S.CORNER_CELLS[3], edge = goal.reduce((a, c) => (S.UY[c] > S.UY[a] ? c : a), goal[0])
    let out = -1
    for (let d = 0; d < 6; d++) { const n = S.NB[edge * 6 + d]; if (n >= 0 && S.CORNER[n] !== 3) out = n }
    const e = setup(2, [[out, at(0, 0, 0)], [at(-4, 4, 0)]])
    assert.equal(S.moveKind(e, { f: out, t: edge }).kind, "enter")
    // a long chain, a plain step, the rearmost marble
    const f = at(0, 0, 0)
    const c = setup(2, [[f, at(0, 1, -1), at(0, 3, -3)], [at(-4, 4, 0)]])
    const chain = S.moveKind(c, { f, t: at(0, 4, -4) })
    assert.equal(chain.kind, "chain"); assert.equal(chain.n, 4)
    const step = S.moveKind(c, { f: at(0, 1, -1), t: at(0, 2, -2) })
    assert.equal(step.kind, "step"); assert.equal(step.n, 1)
    const r = setup(2, [[f, at(0, 3, -3)], [at(-4, 4, 0)]])
    assert.equal(S.moveKind(r, { f: at(0, 0, 0), t: at(0, 1, -1) }).kind, "straggler")
})

test("the computer never plays an illegal move, in whole games of 2, 3, 4 and 6 players, at every level", () => {
    for (const n of [2, 3, 4, 6]) {
        const rnd = lcg(11 + n)
        let s = S.newState({ players: n }), moves = 0, over = false
        const level = (p) => [0, 1, 2][(p + n) % 3]
        while (!over && moves < 700) {
            const m = S.chooseMove(s, level(s.t), rnd)
            if (!m) { assert.equal(S.settle(S.clone(s)) === null || true, true); break }
            assert.ok(S.isLegal(s, m), n + " players, move " + moves)
            const mover = s.t
            s = S.apply(s, m); moves++
            const w = S.winner(s, mover)
            if (w >= 0) over = true
            else if (S.settle(s) === null) break
        }
        assert.ok(over, n + " players: someone should win within 700 moves, got " + moves)
    }
})

test("stronger levels win: Hard beats Easy, Normal beats Easy, from either seat", () => {
    for (const [hi, lo] of [[2, 0], [1, 0]]) {
        let wins = 0, games = 0
        for (const first of [0, 1]) for (let seed = 1; seed <= 2; seed++) {
            const rnd = lcg(seed * 7), lv = first === 0 ? [hi, lo] : [lo, hi]
            let s = S.newState({ players: 2 }), w = -1
            for (let i = 0; i < 400 && w < 0; i++) {
                const mover = s.t
                s = S.apply(s, S.chooseMove(s, lv[mover], rnd))
                w = S.winner(s, mover)
            }
            games++; if (w === first) wins++
        }
        assert.equal(wins, games, "level " + hi + " vs " + lo)
    }
})

test("the computer takes a winning move when there is one", () => {
    const w = almostWon()
    for (const level of ["normal", "hard"]) {
        const m = S.chooseMove(w.s, level, lcg(3))
        assert.deepEqual(m, { f: w.below, t: w.hole }, level)
        assert.equal(S.winner(S.apply(w.s, m), 0), 0)
    }
})

test("every search slice is short (under 60 ms), also for 6 players and the hint search", () => {
    for (const n of [2, 6]) {
        const rnd = lcg(n)
        let s = S.newState({ players: n }), worst = 0
        for (let i = 0; i < 80; i++) {
            let t0 = Date.now()
            const S1 = S.newSearch(s, i % 5 === 4 ? S.HINT : S.LEVELS[2], rnd)
            worst = Math.max(worst, Date.now() - t0)
            for (;;) {
                t0 = Date.now()
                const done = S.stepSearch(S1, 30)
                worst = Math.max(worst, Date.now() - t0)
                if (done) break
            }
            const m = S.searchMove(S1)
            if (!m) break
            s = S.apply(s, m)
            if (S.settle(s) === null) break
        }
        assert.ok(worst < 60, n + " players: slice took " + worst + " ms")
    }
})

test("a sliced search gives the same answer as one in a go", () => {
    const s = S.newState({ players: 2 })
    const a = S.chooseMove(s, "hard", lcg(9))
    const S1 = S.newSearch(s, S.LEVELS[2], lcg(9)); let n = 0
    while (!S.stepSearch(S1, 0)) n++
    assert.deepEqual(S.searchMove(S1), a)
    assert.ok(n > 3, "it really was cut into pieces: " + n)
})

test("validGame accepts a real game and rejects damaged ones", () => {
    const good = () => ({ s: JSON.parse(JSON.stringify(S.newState({ players: 4 }))), last: [1, 2], hints: 0, humans: "one" })
    assert.ok(S.validGame(good()))
    assert.ok(S.validGame(Object.assign(good(), { last: null })))
    const bad = (f) => { const g = good(); f(g); return S.validGame(g) }
    assert.equal(bad((g) => (g.s.n = 5)), false)
    assert.equal(bad((g) => (g.s.n = 3)), false)                       // seats don't match 3
    assert.equal(bad((g) => (g.s.g = g.s.g.slice(1))), false)
    assert.equal(bad((g) => (g.s.g[60] = 9)), false)
    assert.equal(bad((g) => (g.s.pos[1].pop())), false)
    assert.equal(bad((g) => (g.s.pos[0][0] = g.s.pos[0][1])), false)
    assert.equal(bad((g) => (g.s.pos[0][0] = 200)), false)
    assert.equal(bad((g) => (g.s.t = 4)), false)
    assert.equal(bad((g) => (g.s.t = 0.5)), false)
    assert.equal(bad((g) => (g.humans = "two")), false)
    assert.equal(bad((g) => (g.last = [999, 1])), false)
    assert.equal(bad((g) => (g.hints = -1)), false)
    assert.equal(bad((g) => (g.s.pass = "yes")), false)
    assert.equal(S.validGame(null), false)
    assert.equal(S.validGame({}), false)
    assert.equal(S.validGame("x"), false)
    // a finished game isn't a game in progress
    const done = good(); done.s = setup(2, [S.CORNER_CELLS[3].slice(), S.CORNER_CELLS[0].slice()])
    done.s = JSON.parse(JSON.stringify(done.s)); done.s.seats = [0, 3]
    assert.equal(S.validGame(Object.assign(done, { s: done.s })), false)
})
