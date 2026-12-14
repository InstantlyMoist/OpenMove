const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const C = load("Calculation"), ST = load("Stuck"), K = require("./soldeck.js"), { lcg } = K
const c = (r, s = 0) => K.face(r, s)
// a game with the given foundation contents (ranks, filled with spades/hearts alternately) and nothing else dealt
const game = (o) => Object.assign({ stock: [], hand: -1, found: [[c(1)], [c(2)], [c(3)], [c(4)]], piles: [[], [], [], []] }, o)

test("each foundation counts up by its own step and ends on a King", () => {
    const seq = (f) => Array.from({ length: 13 }, (_, i) => C.want(f, i))
    assert.deepEqual(seq(0), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13])
    assert.deepEqual(seq(1), [2, 4, 6, 8, 10, 12, 1, 3, 5, 7, 9, 11, 13])
    assert.deepEqual(seq(2), [3, 6, 9, 12, 2, 5, 8, 11, 1, 4, 7, 10, 13])
    assert.deepEqual(seq(3), [4, 8, 12, 3, 7, 11, 2, 6, 10, 1, 5, 9, 13])
    for (let f = 0; f < 4; f++) assert.deepEqual([...seq(f)].sort((a, b) => a - b), seq(0), "every rank once")
})

test("deal: foundations start with an Ace, 2, 3 and 4, the other 48 cards are the stock", () => {
    for (let n = 0; n < 20; n++) {
        const g = C.deal(K.shuffled(lcg(n)))
        assert.deepEqual(g.found.map((f) => f.length), [1, 1, 1, 1])
        assert.deepEqual(g.found.map((f) => ST.rk(f[0])), [1, 2, 3, 4])
        assert.equal(g.stock.length, 48); assert.equal(g.hand, -1)
        assert.ok(C.valid(g))
    }
})

test("the stock turns one card into the hand, and not again until the hand is played", () => {
    const g = game({ stock: [c(9), c(5, 1)] })
    const d = C.draw(g)
    assert.equal(d.hand, c(5, 1)); assert.deepEqual(d.stock, [c(9)])
    assert.equal(C.draw(d), null)
    assert.equal(C.draw(game({})), null, "an empty stock")
    assert.equal(g.hand, -1, "the old game is left alone")
})

test("a card goes onto the foundation that wants its rank, any suit, and no other", () => {
    const g = game({ hand: c(2, 3) })                                    // foundation 1 starts at 2... it holds the 2♥ already, wants 4; foundation 0 wants 2
    assert.deepEqual(C.fits(g, c(2, 3)), [0])
    assert.equal(C.toFound(g, "hand", 1), null)
    const r = C.toFound(g, "hand", 0)
    assert.equal(r.hand, -1); assert.deepEqual(r.found[0], [c(1), c(2, 3)])
    assert.deepEqual(C.fits(game({}), c(4, 2)), [1], "4 goes onto the 2s foundation")
    assert.deepEqual(C.fits(game({}), c(8, 2)), [3])
    assert.deepEqual(C.fits(game({}), c(6, 2)), [2])
    assert.deepEqual(C.fits(game({}), c(13, 2)), [])
})

test("the hand goes onto any waste pile; waste cards only go up to a foundation, and only the top one", () => {
    const g = game({ hand: c(7), piles: [[c(9)], [], [c(2), c(5)], []] })
    const r = C.toPile(g, 2)
    assert.deepEqual(r.piles[2], [c(2), c(5), c(7)]); assert.equal(r.hand, -1)
    assert.equal(C.toPile(game({}), 0), null, "nothing in hand")
    const h = game({ piles: [[c(9), c(2, 1)], [], [], []] })
    assert.equal(C.toFound(h, 0, 1), null, "the 2 wants foundation 0")
    const up = C.toFound(h, 0, 0)
    assert.deepEqual(up.piles[0], [c(9)]); assert.deepEqual(up.found[0], [c(1), c(2, 1)])
    assert.equal(C.toFound(h, 1, 0), null, "an empty pile")
})

test("won when all four foundations hold 13", () => {
    const full = [0, 1, 2, 3].map((f) => Array.from({ length: 13 }, (_, i) => c(C.want(f, i), i % 4)))
    assert.ok(C.won(game({ found: full })))
    assert.ok(!C.won(game({ found: [full[0], full[1], full[2], full[3].slice(1)] })))
    assert.equal(C.need(game({ found: full }), 0), 0)
})

test("auto play: safe moves a card that fits one foundation only, all also when two want it", () => {
    const g = game({ found: [[c(1), c(2), c(3), c(4), c(5)], [c(2)], [c(3)], [c(4)]], hand: c(6, 1) })      // foundations 0 and 2 both want a 6
    assert.deepEqual(C.fits(g, c(6, 1)), [0, 2])
    assert.equal(C.autoMove(g, "safe"), null)
    assert.deepEqual(C.autoMove(g, "all"), { from: "hand", f: 0 })
    assert.equal(C.autoMove(g, "off"), null)
    const one = game({ hand: c(4, 1) })
    assert.deepEqual(C.autoMove(one, "safe"), { from: "hand", f: 1 })
    const pile = game({ piles: [[], [c(9)], [], [c(8, 2)]] })
    assert.deepEqual(C.autoMove(pile, "safe"), { from: 3, f: 3 }, "a waste top goes too")
    assert.equal(C.autoMove(game({ hand: c(9) }), "all"), null)
})

test("stuck: no stock, no hand and no pile top that fits", () => {
    assert.ok(C.isStuck(game({ piles: [[c(9)], [c(11)], [], []] })))
    assert.ok(!C.isStuck(game({ piles: [[c(9)], [c(2)], [], []] })), "the 2 can go up")
    assert.ok(!C.isStuck(game({ stock: [c(9)] })), "a card to turn")
    assert.ok(!C.isStuck(game({ hand: c(9) })), "a card to place")
})

test("hint: a card that fits goes up first", () => {
    assert.deepEqual(C.hint(game({ hand: c(2, 1) })).to, { k: "found", f: 0 })
    assert.deepEqual(C.hint(game({ piles: [[c(9)], [], [c(8, 1)], []] })).to, { k: "found", f: 3 })
    assert.equal(C.hint(game({ stock: [c(9)] })).to.k, "draw")
    assert.equal(C.hint(game({ piles: [[c(9)], [], [], []] })), null)
})

test("hint: the hand card goes on a card that is needed later, never on one needed sooner, and keeps empty piles", () => {
    // foundations want 2, 4, 6, 8: the 3 is needed long before the 10 (it comes right after the 2); the K is the very last card
    const g = game({ hand: c(10), piles: [[c(3)], [c(13)], [], []] })
    const h = C.hint(g)
    assert.equal(h.from, "hand"); assert.equal(h.card, c(10)); assert.equal(h.onto, c(13))
    assert.deepEqual(h.to, { k: "pile", p: 1 })
    // with only the 3 and empty piles to choose from it takes an empty pile
    const h2 = C.hint(game({ hand: c(10), piles: [[c(3)], [], [], []] }))
    assert.deepEqual(h2.to, { k: "pile", p: 1 }); assert.equal(h2.onto, -1)
})

test("playing the hints to the end: every move is legal and the game ends", () => {
    let wins = 0
    for (let n = 0; n < 60; n++) {
        let g = C.deal(K.shuffled(lcg(500 + n))), steps = 0
        while (!C.won(g) && !C.isStuck(g) && steps++ < 400) {
            const h = C.hint(g)
            assert.ok(h, "a hint while the game goes on")
            let r
            if (h.to.k === "draw") r = C.draw(g)
            else if (h.to.k === "found") { assert.equal(C.cardAt(g, h.from), h.card); r = C.toFound(g, h.from, h.to.f) }
            else { assert.equal(h.card, g.hand); assert.equal(h.onto, g.piles[h.to.p].length ? g.piles[h.to.p][g.piles[h.to.p].length - 1] : -1); r = C.toPile(g, h.to.p) }
            assert.ok(r, "the hinted move is legal")
            g = r
            assert.ok(C.valid(g))
        }
        assert.ok(steps < 400)
        if (C.won(g)) wins++
    }
    assert.ok(wins >= 1, `hint play won ${wins} of 60`)
})

test("valid rejects junk and impossible games", () => {
    const g = C.deal(K.shuffled(lcg(9)))
    assert.ok(C.valid(g))
    const bad = (f) => { const x = JSON.parse(JSON.stringify(g)); f(x); assert.ok(!C.valid(x)) }
    bad((x) => { x.stock.pop() })
    bad((x) => { x.stock[0] = x.stock[1] })
    bad((x) => { x.found[1].push(x.stock.pop()) ; x.found[1][1] = 51 })
    bad((x) => { x.hand = 52 })
    bad((x) => { x.piles.pop() })
    bad((x) => { x.found[0] = [] })
    bad((x) => { x.stock[0] = 1.5 })
    assert.ok(!C.valid(null)); assert.ok(!C.valid({}))
})
