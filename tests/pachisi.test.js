const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const P = load("Pachisi")

// seeded random numbers so a failure can be replayed
function lcg(seed) { let s = seed >>> 0; return () => ((s = (Math.imul(s, 1664525) + 1013904223) >>> 0) / 4294967296) }
const game = (rules, n, teams) => P.newState({ rules, n, teams })
// a state ready to move with the given roll
function at(st, roll, turn) { const s = P.clone(st); s.phase = "move"; s.roll = roll; s.turn = turn || 0; return s }
const key = (c) => c.join(",")

test("board: 52 distinct ring squares, each next to the one before, none in the centre block", () => {
    const seen = new Set()
    for (let R = 0; R < P.RING; R++) {
        const [r, c] = P.ringCell(R)
        assert.ok(r >= 0 && r < 15 && c >= 0 && c < 15)
        assert.ok(!(r >= 6 && r <= 8 && c >= 6 && c <= 8), "ring square in the centre block")
        seen.add(key([r, c]))
        const [r2, c2] = P.ringCell((R + 1) % P.RING)
        assert.ok(Math.abs(r - r2) <= 1 && Math.abs(c - c2) <= 1 && (r !== r2 || c !== c2), "ring squares " + R + " and the next are not neighbours")
    }
    assert.equal(seen.size, 52)
})

test("board: the four arms are quarter turns of each other and the paths end in the middle column", () => {
    for (let a = 0; a < 4; a++) {
        const [r, c] = P.pathCell(a, 0)                           // the arm's end square
        const [er, ec] = [[14, 7], [7, 14], [0, 7], [7, 0]][a]
        assert.deepEqual([r, c], [er, ec])
        assert.equal(P.pathCell(a, P.DONE).join(), "7,7")
    }
    // the middle column runs from next to the end square up to the centre block
    assert.deepEqual(P.pathCell(0, P.HOME0), [13, 7]); assert.deepEqual(P.pathCell(0, P.HOME0 + 4), [9, 7])
    assert.deepEqual(P.pathCell(1, P.HOME0), [7, 13])
    assert.deepEqual(P.pathCell(1, P.HOME0 + 4), [7, 9])
    assert.deepEqual(P.pathCell(2, P.HOME0 + 4), [5, 7])
    assert.deepEqual(P.pathCell(3, P.HOME0 + 4), [7, 5])
})

test("path: a token goes once round all 52 ring squares and then up its own middle column", () => {
    for (let a = 0; a < 4; a++) {
        const ring = new Set()
        for (let p = 0; p < 52; p++) ring.add(P.ringOf(a, p))
        assert.equal(ring.size, 52)
        assert.equal(P.ringOf(a, 0), a * 13 + 6)
        // the last ring square is the one just before the arm's end square, on the entry side
        assert.equal((P.ringOf(a, 51) + 1) % 52, P.ringOf(a, 0))
    }
})

test("castles: three per arm in classic, only the end square in simple", () => {
    let n = 0, m = 0
    for (let R = 0; R < 52; R++) { if (P.isSafeRing(R, "classic")) n++; if (P.isSafeRing(R, "simple")) m++ }
    assert.equal(n, 12); assert.equal(m, 4)
    // a middle castle: closed in classic, a plain square (capture) in simple
    for (const [rules, caps] of [["classic", 0], ["simple", 1]]) {
        const s = game(rules, 2); s.pos[0][0] = 5
        const R = P.ringOf(0, 9)                                                   // 6 + 9 = 15 = arm 1, k = 2
        assert.equal(R % 13, 2)
        s.pos[1][0] = (R - 32 + 104) % 52
        const m = P.legalMoves(at(s, 4)).find((x) => x.t === 0)
        if (rules === "classic") assert.equal(m, undefined)                       // the castle is closed to a second side
        else assert.equal(m.cap.length, caps)
    }
    for (let a = 0; a < 4; a++) assert.ok(P.isSafeRing(P.ringOf(a, 0), "classic") && P.isSafeRing(P.ringOf(a, 0), "simple"))
})

test("shells: values, odds add up to 1, the mean is believable", () => {
    assert.deepEqual(P.SHELL_VALUE, [25, 10, 2, 3, 4, 5, 6])
    for (const rules of ["classic", "simple"]) {
        const odds = P.throwOdds(rules)
        assert.ok(Math.abs(Object.values(odds).reduce((a, b) => a + b, 0) - 1) < 1e-9)
    }
    assert.equal(P.throwOdds("classic")[25], 1 / 64)
    assert.equal(P.throwOdds("classic")[10], 6 / 64)
    const rnd = lcg(3)
    const seen = {}
    for (let i = 0; i < 20000; i++) { const t = P.throwOf("classic", rnd); seen[t.roll] = (seen[t.roll] || 0) + 1; assert.equal(P.SHELL_VALUE[t.up], t.roll) }
    assert.deepEqual(Object.keys(seen).map(Number).sort((a, b) => a - b), [2, 3, 4, 5, 6, 10, 25])
    assert.ok(seen[3] > seen[10] * 2.5 && seen[3] > seen[2])           // 3 is the most common throw
    const d = {}
    for (let i = 0; i < 6000; i++) { const t = P.throwOf("simple", rnd); d[t.roll] = 1; assert.equal(t.up, -1) }
    assert.deepEqual(Object.keys(d).map(Number).sort(), [1, 2, 3, 4, 5, 6])
})

test("shells: a shell falls up with the injected luck", () => {
    assert.equal(P.shellsUp(() => 0.1), 6)
    assert.equal(P.shellsUp(() => 0.9), 0)
    assert.equal(P.throwOf("classic", () => 0.1).roll, 6)
    assert.equal(P.throwOf("classic", () => 0.9).roll, 25)
})

test("entering: classic needs 6, 10 or 25, simple a 6", () => {
    for (let r = 1; r <= 30; r++) {
        assert.equal(P.entering("classic", r), r === 6 || r === 10 || r === 25)
        assert.equal(P.entering("simple", r), r === 6)
    }
    const c = at(game("classic", 2), 3), cs = P.legalMoves(c)
    assert.equal(cs.length, 0)
    assert.equal(P.legalMoves(at(game("classic", 2), 25)).length, 4)
    const m = P.legalMoves(at(game("simple", 2), 6))[0]
    assert.equal(m.enter, true); assert.equal(m.to, 0)
})

test("a throw that brings a token in, or a capture, gives another throw; a token home does not", () => {
    let s = at(game("simple", 2), 6)
    let n = P.applyMove(s, P.legalMoves(s)[0])
    assert.equal(n.turn, 0); assert.equal(n.phase, "throw")
    s = game("simple", 2); s.pos[0][0] = 10; s = at(s, 3)
    n = P.applyMove(s, P.legalMoves(s)[0])
    assert.equal(n.turn, 1); assert.equal(n.pos[0][0], 13)
    // capture: classic gives another throw, simple does not
    for (const [rules, again] of [["classic", true], ["simple", false]]) {
        s = game(rules, 2); s.pos[0][0] = 1
        const R = P.ringOf(0, 3)
        s.pos[1][0] = (R - 26 - 6 + 52 * 2) % 52                                  // seat 1 sits on arm 2: ring = 26 + 6 + p
        s = at(s, 2)
        assert.equal(P.ringOf(2, s.pos[1][0]), R)
        const mv = P.legalMoves(s).find((m) => m.t === 0)
        assert.equal(mv.cap.length, 1)
        n = P.applyMove(s, mv)
        assert.equal(n.pos[1][0], -1)
        assert.equal(n.turn === 0, again)
    }
    // a token home in classic: no extra throw (not traditional)
    s = game("classic", 2); s.pos[0][0] = 54; s = at(s, 3)
    n = P.applyMove(s, P.legalMoves(s)[0])
    assert.equal(n.pos[0][0], 57); assert.equal(n.turn, 1)
    s = game("simple", 2); s.pos[0][0] = 54; s = at(s, 3)
    n = P.applyMove(s, P.legalMoves(s)[0])
    assert.equal(n.turn, 1)
})

test("the finish: simple needs the exact throw, classic takes any throw that reaches the centre", () => {
    let s = game("simple", 2); s.pos[0][0] = 55; s = at(s, 3)
    assert.equal(P.legalMoves(s).filter((m) => m.t === 0).length, 0)
    s = at(s, 2)
    let m = P.legalMoves(s).find((x) => x.t === 0)
    assert.equal(m.to, 57); assert.equal(m.fin, true)
    s = game("classic", 2); s.pos[0][0] = 56; s = at(s, 4)
    m = P.legalMoves(s).find((x) => x.t === 0)
    assert.equal(m.to, 57); assert.equal(m.fin, true)
    s = game("classic", 2); s.pos[0][0] = 55; s = at(s, 2)
    assert.equal(P.legalMoves(s).find((x) => x.t === 0).fin, true)
    s = game("classic", 2); s.pos[0][0] = 50; s = at(s, 3)
    assert.equal(P.legalMoves(s).find((x) => x.t === 0).fin, false)
})

test("castle squares are safe: nothing is captured, and a token can't move onto a castle held by another side", () => {
    const s0 = game("classic", 2); s0.pos[1][0] = 0                              // seat 1 on its own end square, ring 32
    s0.pos[0][0] = 20                                                             // seat 0 would reach ring 32 at p = 26
    const s = at(s0, 6)
    assert.equal(P.legalMoves(s).find((x) => x.t === 0), undefined)
    assert.ok(P.legalMoves(s).some((x) => x.enter))                               // the others can still come in
    // entering onto an end square held by an opponent is exempt: both stand there
    const e = game("classic", 2); e.pos[1][0] = 52 - 26 + 0 - 0                   // seat 1 token on ring 0 (seat 0's end square)
    e.pos[1][0] = (P.ringOf(0, 0) - 32 + 52) % 52
    assert.equal(P.ringOf(2, e.pos[1][0]), P.ringOf(0, 0))
    const ev = P.legalMoves(at(e, 6)).find((x) => x.enter)
    assert.ok(ev); assert.equal(ev.cap.length, 0)
    assert.equal(P.tokensOn(P.applyMove(at(e, 6), ev), P.ringOf(0, 0)).length, 2)
    // an empty castle, or one with an own token, is open
    const o = game("classic", 2); o.pos[0][0] = 20; o.pos[0][1] = 26
    assert.ok(P.legalMoves(at(o, 6)).find((x) => x.t === 0))
})

test("classic blocks: two tokens of one side can't be landed on or passed", () => {
    const s = game("classic", 2)
    const R = P.ringOf(0, 6)                                                       // a plain ring square, not a castle
    assert.ok(!P.isSafeRing(R, "classic"))
    const p1 = (R - 32 + 52) % 52
    s.pos[1][0] = p1; s.pos[1][1] = p1; s.pos[0][0] = 3
    assert.equal(P.isBlock(s, R), true)
    const land = P.legalMoves(at(s, 3)).filter((m) => m.t === 0)                   // lands on it
    assert.equal(land.length, 0)
    const pass = P.legalMoves(at(s, 4)).filter((m) => m.t === 0)                   // would go over it
    assert.equal(pass.length, 0)
    const before = P.legalMoves(at(s, 2)).filter((m) => m.t === 0)
    assert.equal(before.length, 1)
    // the owners themselves may stack and pass
    s.pos[0][0] = 3; s.pos[0][1] = 6
    const own = game("classic", 2); own.pos[0][0] = 3; own.pos[0][1] = 3; own.pos[0][2] = 5
    assert.equal(P.legalMoves(at(own, 2)).filter((m) => m.t === 2 || m.t === 0).length, 2)
    // simple has no blocks: the pair is captured together
    const sim = game("simple", 2)
    sim.pos[1][0] = p1; sim.pos[1][1] = p1; sim.pos[0][0] = 3
    const mv = P.legalMoves(at(sim, 3)).find((m) => m.t === 0)
    assert.equal(mv.cap.length, 2)
})

test("a token in the middle column can't be touched and doesn't capture", () => {
    const s = game("classic", 2); s.pos[0][0] = 53; s.pos[1][0] = 53
    const m = P.legalMoves(at(s, 2)).find((x) => x.t === 0)
    assert.equal(m.cap.length, 0)
    assert.equal(P.risk(s, 0, 0), 0)
})

test("teams: partners don't capture each other; once your tokens are home you move your partner's", () => {
    const s = game("classic", 4, true)
    assert.equal(s.teams, true)
    assert.equal(P.teamOf(s, 0), P.teamOf(s, 2)); assert.notEqual(P.teamOf(s, 0), P.teamOf(s, 1))
    // seat 0 token lands on a seat 2 token
    const R = P.ringOf(0, 3)
    s.pos[2][0] = (R - 6 - 26 + 104) % 52
    s.pos[0][0] = 1
    assert.equal(P.ringOf(s.arms[2], s.pos[2][0]), R)
    const m = P.legalMoves(at(s, 2)).find((x) => x.t === 0)
    assert.equal(m.cap.length, 0)
    // all of seat 0 home: seat 0 throws, seat 2's tokens move
    const t = game("classic", 4, true); t.pos[0] = [57, 57, 57, 57]; t.pos[2][1] = 5
    assert.equal(P.mover(t), 2)
    const mv = P.legalMoves(at(t, 3, 0))
    assert.ok(mv.length > 0 && mv.every((x) => x.o === 2))
    // teams only with 4 players in classic
    assert.equal(game("classic", 3, true).teams, false)
    assert.equal(game("simple", 4, true).teams, false)
})

test("win: all tokens home wins; teams need both partners home", () => {
    let s = game("simple", 3); s.pos[1] = [57, 57, 57, 56]; s = at(s, 1, 1)
    const n = P.applyMove(s, P.legalMoves(s).find((m) => m.t === 3))
    assert.equal(n.winner, 1); assert.equal(n.phase, "over")
    let t = game("classic", 4, true); t.pos[0] = [57, 57, 57, 56]; t.pos[2] = [57, 57, 57, 56]; t = at(t, 1, 0)
    let n2 = P.applyMove(t, P.legalMoves(t).find((m) => m.t === 3))
    assert.equal(n2.winner, -1)
    n2.turn = 2; n2.phase = "move"; n2.roll = 1
    n2 = P.applyMove(n2, P.legalMoves(n2).find((m) => m.t === 3))
    assert.equal(n2.winner, 0)                                                      // team 0 = seats 0 and 2
    assert.equal(P.won(P.newState({ rules: "classic", n: 4, teams: true })), -1)
})

test("passing: no move passes the turn, but a grace throw is still a throw", () => {
    let s = at(game("classic", 2), 3)
    assert.equal(P.legalMoves(s).length, 0)
    let n = P.pass(s)
    assert.equal(n.turn, 1); assert.equal(n.phase, "throw")
    s = at(game("classic", 2), 6)
    s.pos[0] = [57, 57, 57, 57]; s.winner = -1
    n = P.pass(at(game("simple", 2), 6))
    assert.equal(n.turn, 0); assert.equal(n.phase, "throw")
})

test("players: 2 sit opposite, 3 and 4 fill the arms in turn order", () => {
    assert.deepEqual(P.armsFor(2), [0, 2]); assert.deepEqual(P.armsFor(3), [0, 1, 2]); assert.deepEqual(P.armsFor(4), [0, 1, 2, 3])
    const s = game("simple", 3)
    s.turn = 2; s.phase = "move"; s.roll = 6
    assert.equal(P.applyMove(s, P.legalMoves(s)[0]).turn, 2)
    s.roll = 3; s.pos[2][0] = 0
    assert.equal(P.applyMove(s, P.legalMoves(s)[0]).turn, 0)
})

test("risk: a token five squares ahead of an opponent is in danger, on a castle or behind a block it is not", () => {
    const s = game("simple", 2)
    s.pos[0][0] = 10; s.pos[0][1] = -1
    // put seat 1 behind seat 0's token by 3 squares
    const R = P.ringOf(0, 10)
    s.pos[1][0] = (R - 3 - 32 + 104) % 52
    assert.ok(Math.abs(P.risk(s, 0, 0) - 1 / 6) < 1e-9)
    assert.equal(P.risk(s, 1, 0), 0)                                              // the hunter is behind no one
    const safeP = [...Array(52).keys()].find((p) => P.isSafeRing(P.ringOf(0, p), "simple") && p > 6)
    s.pos[0][0] = safeP
    s.pos[1][0] = (P.ringOf(0, safeP) - 3 - 32 + 104) % 52
    assert.equal(P.risk(s, 0, 0), 0)
})

test("saving: a good state loads, junk is rejected", () => {
    for (const rules of ["classic", "simple"]) for (const n of [2, 3, 4]) {
        const s = JSON.parse(JSON.stringify(game(rules, n, true)))
        assert.equal(P.validState(s), true)
    }
    const good = () => JSON.parse(JSON.stringify(P.throwDie(game("classic", 4, true), lcg(1))))
    assert.equal(P.validState(good()), true)
    const bad = [
        (s) => { s.rules = "bridge" }, (s) => { s.n = 5 }, (s) => { s.pos.pop() }, (s) => { s.pos[0][0] = 58 }, (s) => { s.pos[0][1] = -2 },
        (s) => { s.pos[0][2] = 1.5 }, (s) => { s.pos[1] = [0, 0, 0] }, (s) => { s.turn = 4 }, (s) => { s.phase = "dance" },
        (s) => { s.phase = "move"; s.roll = 7 }, (s) => { s.teams = "yes" }, (s) => { s.arms = [0, 1] }, (s) => { s.winner = 0 },
        (s) => { s.pos[0] = [57, 57, 57, 57]; s.pos[2] = [57, 57, 57, 57] },
        (s) => { s.pos[0][0] = 3; s.pos[1][0] = (P.ringOf(0, 3) - 13 - 6 + 104) % 52 }       // two sides on one plain square
    ]
    bad.forEach((f, i) => { const s = good(); f(s); assert.equal(P.validState(s), false, "bad case " + i) })
    assert.equal(P.validState(null), false); assert.equal(P.validState("x"), false); assert.equal(P.validState({}), false)
    const g = require("./run.js").load("GameSave")
    assert.equal(g.parse("{bad", P.validState), null)
})

// plays a whole game; every move the computer picks must be among the legal ones
function playOut(rules, n, teams, levels, seed) {
    const rnd = lcg(seed)
    let s = game(rules, n, teams), turns = 0, slowest = 0
    while (s.phase !== "over") {
        if (++turns > 40000) assert.fail("game " + seed + " did not end")
        if (s.phase === "throw") { s = P.throwDie(s, rnd); continue }
        const moves = P.legalMoves(s)
        if (!moves.length) { s = P.pass(s); continue }
        const t0 = process.hrtime.bigint()
        const mv = P.chooseMove(s, moves, levels[s.turn], rnd)
        slowest = Math.max(slowest, Number(process.hrtime.bigint() - t0) / 1e6)
        assert.ok(moves.includes(mv), "the computer played a move that is not legal")
        const pre = s.pos.flat().filter((p) => p === 57).length
        s = P.applyMove(s, mv)
        assert.ok(s.pos.flat().filter((p) => p === 57).length >= pre)
        // sides share a plain square never; a block is at least two of one side
        for (let R = 0; R < 52; R++) {
            const on = P.tokensOn(s, R)
            if (on.length > 1 && !P.isSafeRing(R, s.rules)) assert.ok(on.every((x) => P.teamOf(s, x.o) === P.teamOf(s, on[0].o)), "two sides on square " + R)
        }
    }
    assert.ok(P.won(s) >= 0)
    return slowest
}

test("the computer never plays an illegal move, in whole games of every kind", () => {
    const lv = ["easy", "normal", "hard"]
    let seed = 1
    for (const rules of ["classic", "simple"]) for (const n of [2, 3, 4]) for (const teams of rules === "classic" && n === 4 ? [false, true] : [false])
        for (let g = 0; g < 4; g++, seed++) playOut(rules, n, teams, [lv[g % 3], lv[(g + 1) % 3], lv[(g + 2) % 3], lv[g % 3]], seed)
})

test("a computer move takes far less than 60 ms", () => {
    let slowest = 0
    for (let g = 0; g < 4; g++) slowest = Math.max(slowest, playOut("classic", 4, false, ["hard", "hard", "hard", "hard"], 100 + g))
    assert.ok(slowest < 60, "slowest choice " + slowest + " ms")
})

test("the computer prefers a capture, a finish and safety to a plain step (Normal and Hard)", () => {
    for (const level of ["normal", "hard"]) {
        // token A can capture, token B can only step
        let s = game("simple", 2)
        const R = P.ringOf(0, 12)
        s.pos[0][0] = 9; s.pos[0][1] = 20
        s.pos[1][0] = (R - 32 + 104) % 52; s = at(s, 3)
        const mv = P.chooseMove(s, P.legalMoves(s), level, () => 0.5)
        assert.equal(mv.t, 0); assert.equal(mv.cap.length, 1)
        // finish beats a step
        s = game("simple", 2); s.pos[0][0] = 54; s.pos[0][1] = 10; s = at(s, 3)
        assert.equal(P.chooseMove(s, P.legalMoves(s), level, () => 0.5).t, 0)
    }
    // Hard takes a hunted token out of danger instead of moving another
    let s = game("simple", 2)
    s.pos[0] = [10, 30, 45, 46]
    s.pos[1][0] = (P.ringOf(0, 10) - 2 - 32 + 104) % 52                           // two squares behind token 0
    s = at(s, 5)                                                                  // only token 0 gets clear of it
    const mv = P.chooseMove(s, P.legalMoves(s), "hard", () => 0.5)
    assert.equal(mv.t, 0)
    const h = P.hint(s, P.legalMoves(s))
    assert.equal(h.m.t, 0)
    assert.ok(typeof h.why === "string" && h.why.startsWith("This "))
})

test("Easy still makes legal, varied moves", () => {
    let s = game("simple", 2); s.pos[0] = [5, 6, 7, 8]; s = at(s, 2)
    const moves = P.legalMoves(s), picked = new Set(), rnd = lcg(7)
    for (let i = 0; i < 100; i++) picked.add(P.chooseMove(s, moves, "easy", rnd).t)
    assert.ok(picked.size >= 3)
})
