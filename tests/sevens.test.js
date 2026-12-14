const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const S = load("Sevens")
const GS = load("GameSave")

// a small seeded random generator so a failing game can be replayed
function lcg(seed) { let x = seed >>> 0; return () => ((x = (Math.imul(x, 1664525) + 1013904223) >>> 0) / 4294967296) }
const cfg = (o) => Object.assign({ opp: 3, rounds: 1, start: "d", penalty: 0, scoring: "cards" }, o)
const id = (r, s) => S.cardId(r, s)

// plays a whole round; levels[p] is the AI level of player p. Returns the number of turns taken.
function playRound(g, levels, rng) {
    let turns = 0
    while (g.phase === "play") {
        const p = g.turn, L = S.legal(g, p)
        if (L.length) {
            const c = S.choose(g, p, levels[p], rng)
            assert.ok(L.includes(c), "the AI chose a card that is not legal")
            S.play(g, p, c)
        } else S.pass(g, p)
        assert.ok(++turns < 2000, "round does not end")
    }
    return turns
}

test("the deal uses all 52 cards and the 7 of diamonds opens", () => {
    for (const opp of [2, 3, 4]) {
        const g = S.newMatch(cfg({ opp }), lcg(opp))
        const all = g.hands.flat()
        assert.equal(g.hands.length, opp + 1)
        assert.equal(new Set(all).size, 52)
        assert.equal(all.length, 52)
        assert.ok(g.hands[g.turn].includes(id(7, 2)))
        assert.deepEqual(S.legal(g, g.turn), [id(7, 2)])
    }
    const h = S.newMatch(cfg({ start: "h" }), lcg(5))
    assert.ok(h.hands[h.turn].includes(id(7, 1)))
    assert.deepEqual(S.legal(h, h.turn), [id(7, 1)])
})

test("the opening move is forced, then any seven and neighbours of the rows are legal", () => {
    const g = S.newMatch(cfg(), lcg(1))
    const other = (g.turn + 1) % 4
    assert.deepEqual(S.legal(g, other), [])
    assert.throws(() => S.play(g, other, g.hands[other][0]))
    S.play(g, g.turn, id(7, 2))
    assert.deepEqual(g.rows[2], [7, 7])
    // now the other sevens and the 6 and 8 of diamonds may be played
    const open = S.openIds(g.rows).sort((a, b) => a - b)
    assert.deepEqual(open, [id(7, 0), id(7, 1), id(7, 3), id(6, 2), id(8, 2)].sort((a, b) => a - b))
})

test("rows grow from the seven in both directions and nothing else is legal", () => {
    const g = S.newMatch(cfg(), lcg(2))
    g.hands = [[id(7, 2), id(6, 2), id(5, 2), id(9, 2), id(8, 2), id(1, 0)], [id(4, 2)], [id(13, 0)], [id(2, 3)]]
    g.turn = 0
    S.play(g, 0, id(7, 2))
    g.turn = 0
    assert.ok(!S.legal(g, 0).includes(id(5, 2)), "5 needs the 6 first")
    assert.ok(!S.legal(g, 0).includes(id(9, 2)), "9 needs the 8 first")
    S.play(g, 0, id(6, 2)); g.turn = 0
    assert.ok(S.legal(g, 0).includes(id(5, 2)))
    S.play(g, 0, id(8, 2)); g.turn = 0
    assert.ok(S.legal(g, 0).includes(id(9, 2)))
    assert.deepEqual(g.rows[2], [6, 8])
    assert.throws(() => S.play(g, 0, id(1, 0)), /illegal/)
})

test("passing is refused while a card can be played", () => {
    const g = S.newMatch(cfg(), lcg(3))
    assert.throws(() => S.pass(g, g.turn), /illegal/)
    S.play(g, g.turn, id(7, 2))
    const p = g.turn
    g.hands[p] = [id(13, 0), id(1, 0)]
    assert.deepEqual(S.legal(g, p), [])
    S.pass(g, p)
    assert.equal(g.turn, (p + 1) % 4)
})

test("pass penalty goes to the pot and the winner takes it", () => {
    const g = S.newMatch(cfg({ opp: 2, penalty: 1 }), lcg(4))
    S.play(g, g.turn, id(7, 2))
    const p = g.turn
    g.hands[p] = [id(13, 0), id(1, 0)]
    S.pass(g, p)
    assert.equal(g.pot, 1)
    assert.equal(g.chips[p], -1)
    // the next player passes too, then the third goes out
    const q = g.turn
    g.hands[q] = [id(13, 1)]
    S.pass(g, q)
    assert.equal(g.pot, 2)
    const w = g.turn
    g.hands[w] = [id(6, 2)]
    S.play(g, w, id(6, 2))
    assert.equal(g.phase, "over")
    assert.equal(g.pot, 0)
    assert.equal(g.chips[w], 2)
    assert.equal(g.res.pot, 2)
    assert.equal(g.chips.reduce((a, b) => a + b, 0), 0, "chips are only moved around")
})

test("going out ends the round: others score cards left", () => {
    const g = S.newMatch(cfg({ opp: 2, rounds: 3 }), lcg(7))
    S.play(g, g.turn, id(7, 2))
    g.hands = [[id(6, 2)], [id(1, 0), id(2, 0), id(3, 0)], [id(13, 0), id(12, 0)]]
    g.turn = 0
    S.play(g, 0, id(6, 2))
    assert.equal(g.phase, "round")
    assert.deepEqual(g.pts, [0, 3, 2])
    assert.equal(g.res.winner, 0)
    assert.deepEqual(g.chips, [0, 0, 0], "no chips move in cards scoring")
    S.nextRound(g, lcg(8))
    assert.equal(g.round, 2)
    assert.equal(g.phase, "play")
    assert.deepEqual(g.pts, [0, 3, 2], "the totals carry over")
    assert.equal(g.hands.flat().length, 52)
})

test("chips scoring pays the winner one chip per card left", () => {
    const g = S.newMatch(cfg({ opp: 2, scoring: "chips" }), lcg(9))
    S.play(g, g.turn, id(7, 2))
    g.hands = [[id(1, 0), id(2, 0)], [id(13, 0)], [id(6, 2)]]
    g.turn = 2
    S.play(g, 2, id(6, 2))
    assert.deepEqual(g.chips, [-2, -1, 3])
    assert.deepEqual(S.matchWinners(g), [2])
})

test("match winners: fewest cards left, ties share", () => {
    const g = S.newMatch(cfg({ opp: 2, rounds: 2 }), lcg(10))
    g.pts = [5, 2, 9]
    assert.deepEqual(S.matchWinners(g), [1])
    g.pts = [4, 4, 9]
    assert.deepEqual(S.matchWinners(g), [0, 1])
})

test("the AI never plays illegally and rounds always end (all levels, 2-4 opponents)", () => {
    for (let seed = 1; seed <= 150; seed++) {
        const opp = 2 + (seed % 3)
        const g = S.newMatch(cfg({ opp, penalty: seed % 2, start: seed % 5 ? "d" : "h" }), lcg(seed))
        const levels = Array.from({ length: opp + 1 }, (_, i) => (seed + i) % 3)
        const rng = lcg(seed * 7)
        playRound(g, levels, rng)
        assert.equal(g.phase, "over")
        assert.equal(g.hands[g.res.winner].length, 0)
        assert.equal(g.hands.flat().length + g.rows.reduce((a, r) => a + (r ? r[1] - r[0] + 1 : 0), 0), 52)
    }
})

test("every row is complete from 7 outwards, ending the round only with a hand empty", () => {
    const g = S.newMatch(cfg(), lcg(11))
    playRound(g, [1, 1, 1, 1], lcg(12))
    for (let s = 0; s < 4; s++) if (g.rows[s]) assert.ok(g.rows[s][0] <= 7 && g.rows[s][1] >= 7)
})

test("hard beats easy: a hard seat wins about half of the 4-player rounds against three easy ones", () => {
    let hardWins = 0, games = 600
    for (let seed = 1; seed <= games; seed++) {
        const g = S.newMatch(cfg(), lcg(seed * 31))
        const seat = seed % 4
        playRound(g, [0, 0, 0, 0].map((_, i) => (i === seat ? 2 : 0)), lcg(seed))
        if (g.res.winner === seat) hardWins++
    }
    assert.ok(hardWins / games > 0.4, "hard won " + hardWins + " of " + games)
})

test("hint: start, only move, pass", () => {
    const g = S.newMatch(cfg(), lcg(13))
    assert.deepEqual(S.hint(g, g.turn), { id: id(7, 2), why: "start" })
    S.play(g, g.turn, id(7, 2))
    const p = g.turn
    g.hands[p] = [id(6, 2), id(13, 0)]
    assert.deepEqual(S.hint(g, p), { id: id(6, 2), why: "only" })
    g.hands[p] = [id(13, 0)]
    assert.deepEqual(S.hint(g, p), { id: -1, why: "pass" })
    g.hands[p] = [id(6, 2), id(5, 2), id(7, 0)]
    const h = S.hint(g, p)
    assert.equal(h.id, id(6, 2))
    assert.equal(h.why, "chain", "playing the 6 keeps the 5 in my own hand")
    assert.ok(S.legal(g, p).includes(h.id))
})

test("the AI prefers the card that frees its own cards and holds back what would free the others'", () => {
    const g = S.newMatch(cfg({ opp: 2 }), lcg(14))
    S.play(g, g.turn, id(7, 2))
    const p = g.turn
    // 6 of diamonds frees my 5 and 4; 8 of diamonds would free cards I do not hold
    g.hands[p] = [id(6, 2), id(5, 2), id(4, 2), id(8, 2), id(1, 3)]
    for (const level of [1, 2]) assert.equal(S.choose(g, p, level, () => 0), id(6, 2))
    g.hands[p] = [id(6, 2), id(8, 2), id(9, 2), id(10, 2)]
    for (const level of [1, 2]) assert.equal(S.choose(g, p, level, () => 0), id(8, 2))
})

test("valid accepts a real game, also mid-round, and rejects junk", () => {
    const g = S.newMatch(cfg(), lcg(15))
    assert.ok(S.valid(g))
    S.play(g, g.turn, id(7, 2))
    assert.ok(S.valid(JSON.parse(JSON.stringify(g))))
    const bad = (f) => { const c = S.clone(g); f(c); return S.valid(c) }
    assert.equal(S.valid(null), false)
    assert.equal(S.valid({}), false)
    assert.equal(bad((c) => { c.hands[0].push(c.hands[1][0]) }), false, "duplicate card")
    assert.equal(bad((c) => { c.hands[0].pop() }), false, "missing card")
    assert.equal(bad((c) => { c.hands[0][0] = 99 }), false, "card out of range")
    assert.equal(bad((c) => { c.turn = 7 }), false)
    assert.equal(bad((c) => { c.cfg.opp = 9 }), false)
    assert.equal(bad((c) => { c.rows[0] = [3, 9] }), false, "row cards that are also in a hand")
    assert.equal(bad((c) => { c.rows = [] }), false)
    assert.equal(bad((c) => { c.phase = "over" }), false)
    assert.equal(bad((c) => { c.first = true }), false, "first move with cards on the table")
    assert.equal(bad((c) => { c.pts = [0, "x", 0, 0] }), false)
    assert.equal(GS.parse("{not json", S.valid), null)
    assert.equal(GS.parse(JSON.stringify(g), S.valid) !== null, true)
    assert.equal(GS.parse(JSON.stringify({ cfg: 1 }), S.valid), null)
})
