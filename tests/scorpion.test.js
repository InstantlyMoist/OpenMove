const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const S = load("Scorpion"), ST = load("Stuck"), K = require("./soldeck.js"), { lcg } = K
const c = (r, s) => K.face(r, s)            // face-up card
const dn = (v) => v | 64                    // face down
const empty = () => [[], [], [], [], [], [], []]
const game = (tab, res = [], done = []) => ({ tab: Object.assign(empty(), tab), res, done })

test("deal: 7 columns of 7, three face-down cards under four face-up ones in the first four, 3 in reserve, every card once", () => {
    const g = S.deal(K.shuffled(lcg(5)))
    assert.equal(g.tab.length, 7); assert.equal(g.res.length, 3); assert.deepEqual(g.done, [])
    g.tab.forEach((col, i) => {
        assert.equal(col.length, 7)
        col.forEach((v, k) => assert.equal(S.isUp(v), !(i < 4 && k < 3), `column ${i} card ${k}`))
    })
    assert.ok(K.isFullDeck([...g.tab, g.res]))
    assert.ok(S.valid(g))
})

test("a card moves onto the next higher card of its own suit, with everything on it", () => {
    const g = game({ 0: [c(9, 0), c(4, 1), c(2, 3)], 1: [c(5, 2), c(8, 0)] })
    assert.equal(S.move(g, 1, 1, 0), null, "the 9♠ is covered, only the top card of a column takes cards")
    const g2 = game({ 0: [c(9, 0)], 1: [c(5, 2), c(8, 0), c(3, 1)] })
    const r = S.move(g2, 1, 1, 0)                                       // 8♠ and the 3♥ on it onto 9♠
    assert.deepEqual(r.tab[0], [c(9, 0), c(8, 0), c(3, 1)]); assert.deepEqual(r.tab[1], [c(5, 2)])
    assert.deepEqual(g2.tab[0], [c(9, 0)], "the old game is left alone")
})

test("the card must be the same suit and exactly one rank lower", () => {
    const g = game({ 0: [c(9, 0)], 1: [c(8, 1)], 2: [c(7, 0)], 3: [c(8, 0)] })
    assert.ok(!S.canMove(g.tab, 1, 0, 0), "wrong suit")
    assert.ok(!S.canMove(g.tab, 2, 0, 0), "two ranks lower")
    assert.ok(S.canMove(g.tab, 3, 0, 0))
    assert.ok(!S.canMove(g.tab, 0, 0, 3), "a higher card can't go on a lower one")
    assert.ok(!S.canMove(g.tab, 0, 0, 0), "not onto its own column")
})

test("face-down cards don't move, and the card under a moved run turns up", () => {
    const g = game({ 0: [c(2, 3), dn(c(5, 1)), c(8, 0), c(1, 2)], 1: [c(9, 0)] })
    assert.ok(!S.canMove(g.tab, 0, 1, 1))
    const r = S.move(g, 0, 2, 1)
    assert.equal(r.tab[0].length, 2); assert.ok(S.isUp(r.tab[0][1]), "the 5♥ is turned up"); assert.equal(ST.rk(r.tab[0][1]), 5)
})

test("only a King goes into an empty column, and moving a King that is already at the bottom is refused", () => {
    const g = game({ 0: [c(3, 0), c(13, 1), c(4, 2)], 1: [c(13, 3)], 2: [c(5, 3), c(6, 2)] })
    assert.ok(!S.canMove(g.tab, 2, 1, 3), "a 6 into an empty column")
    assert.ok(S.canMove(g.tab, 0, 1, 3), "the K♥ with the 4♦ on it")
    assert.ok(!S.canMove(g.tab, 1, 0, 3), "K♣ is already at the bottom")
    const r = S.move(g, 0, 1, 3)
    assert.deepEqual(r.tab[3], [c(13, 1), c(4, 2)]); assert.deepEqual(r.tab[0], [c(3, 0)])
})

test("the reserve goes one card each onto the first three columns, once", () => {
    const g = game({ 0: [c(5, 0)], 1: [], 2: [c(6, 0)], 3: [c(7, 0)] }, [c(1, 0), c(2, 0), c(3, 0)])
    const r = S.dealReserve(g)
    assert.deepEqual(r.tab.slice(0, 4), [[c(5, 0), c(1, 0)], [c(2, 0)], [c(6, 0), c(3, 0)], [c(7, 0)]])
    assert.deepEqual(r.res, [])
    assert.equal(S.dealReserve(r), null)
})

test("a finished King to Ace run of one suit is found, put aside, and the card below turns up", () => {
    const run = (s) => { const a = []; for (let r = 13; r >= 1; r--) a.push(c(r, s)); return a }
    const broken = run(2); broken[5] = c(7, 1)
    assert.equal(S.runTop(run(2)), 2)
    assert.equal(S.runTop(broken), -1)
    assert.equal(S.runTop(run(1).slice(1)), -1, "12 cards are not a run")
    const g = game({ 0: [c(4, 3), dn(c(9, 1)), ...run(2)], 1: [c(1, 0)] })
    assert.equal(S.runTop(g.tab[0].map((v) => v)), 2)
    const r = S.clearDone(g)
    assert.deepEqual(r.done, [2]); assert.equal(r.tab[0].length, 2); assert.ok(S.isUp(r.tab[0][1]))
    assert.equal(S.clearDone(r), null)
})

test("won needs four built suits, in the columns or put aside", () => {
    const run = (s) => { const a = []; for (let r = 13; r >= 1; r--) a.push(c(r, s)); return a }
    assert.ok(!S.won(game({ 0: run(0), 1: run(1), 2: run(2) })))
    assert.ok(S.won(game({ 0: run(0), 1: run(1), 2: run(2), 3: run(3) })))
    assert.ok(S.won(game({ 0: run(0), 1: run(1) }, [], [2, 3])))
    assert.ok(!S.won(game({ 0: run(0), 1: run(1) }, [], [2])))
})

test("valid rejects junk and impossible games", () => {
    const g = S.deal(K.shuffled(lcg(8)))
    assert.ok(S.valid(g))
    const bad = (f) => { const x = JSON.parse(JSON.stringify(g)); f(x); assert.ok(!S.valid(x)) }
    bad((x) => { x.tab[0][0] = x.tab[1][1] })
    bad((x) => { x.tab.pop() })
    bad((x) => { x.res.pop() })
    bad((x) => { x.done = [9] })
    bad((x) => { x.done = [0, 0] })
    bad((x) => { x.tab[2][3] = 60 })
    bad((x) => { x.tab[0][6] |= 64 })                                   // a face-down card on top of a column
    bad((x) => { x.tab[0][0] = "x" })
    assert.ok(!S.valid(null)); assert.ok(!S.valid({}))
})

function solve(g, rnd, limit) {                                         // plays the search's moves; returns {steps, ends}
    let steps = 0, worst = 0
    for (; steps < limit; steps++) {
        if (S.won(g)) return { steps, ends: "won", worst }
        const f = K.finish(ST.scorpionSearch(g)); worst = Math.max(worst, f.worst)
        const r = f.result
        if (!r.move) return { steps, ends: r.stuck ? "stuck" : "capped", worst }
        const next = r.move.deal ? S.dealReserve(g) : S.move(g, r.move.from.c, r.move.from.i, r.move.to.c)
        assert.ok(next, "the search proposed a legal move")
        if (!r.move.deal) {
            assert.equal(r.move.card, g.tab[r.move.from.c][r.move.from.i] & 63, "the move names the card it moves")
            assert.equal(r.move.onto, g.tab[r.move.to.c].length ? g.tab[r.move.to.c][g.tab[r.move.to.c].length - 1] : -1)
        }
        g = S.clearDone(next) || next
        assert.ok(S.valid(g))
    }
    return { steps, ends: "limit", worst }
}

test("search: its moves are always legal over many random games, and no slice takes longer than 60 ms", () => {
    let worst = 0
    for (let n = 0; n < 12; n++) {
        const r = solve(S.deal(K.shuffled(lcg(100 + n))), null, 150)
        worst = Math.max(worst, r.worst)
    }
    assert.ok(worst < 60, `slowest slice ${worst} ms`)
})

test("search: a position where one move builds a sequence gets that move", () => {
    const g = game({ 0: [c(5, 1), c(9, 0)], 1: [c(8, 0)], 2: [c(13, 2)] })
    const s = K.finish(ST.scorpionSearch(g)).result
    assert.deepEqual([s.move.from.c, s.move.from.i, s.move.to.c], [1, 0, 0])
})

test("search: turning up a hidden card comes first, and a dead position is stuck", () => {
    const g = game({ 0: [dn(c(2, 3)), c(8, 0)], 1: [c(5, 1), c(9, 0)] })
    const s = K.finish(ST.scorpionSearch(g)).result
    assert.equal(s.move.flip, true)
    const dead = game({ 0: [c(5, 0)], 1: [c(9, 1)], 2: [c(7, 3)] })
    const t = K.finish(ST.scorpionSearch(dead)).result
    assert.equal(t.stuck, true)
    const live = game({ 0: [c(5, 0)], 1: [c(9, 1)] }, [c(1, 0), c(2, 1), c(3, 2)])      // the reserve is still to be dealt, but dealing gets nowhere
    const v = K.finish(ST.scorpionSearch(live)).result
    assert.equal(v.stuck, true, "dealing gets nowhere here, so even with the reserve it is stuck")
})

test("search: dealing the reserve is the hint when it is what builds a sequence", () => {
    const g = game({ 0: [c(9, 1)], 1: [c(5, 0)], 2: [c(7, 3)], 3: [c(2, 2)] }, [c(8, 1), c(1, 0), c(1, 1)])
    const s = K.finish(ST.scorpionSearch(g)).result
    assert.equal(s.move.deal, true)
})
