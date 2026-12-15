const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
// the move of a Stuck.js search as the argument of B.move
const dst = (m) => m.to.k === "found" ? { k: "found" } : { k: "col", c: m.to.c }
const B = load("BeleagueredCastle"), ST = load("Stuck"), K = require("./soldeck.js"), { lcg } = K

const c = (r, s = 0) => K.face(r, s)
const game = (tab, found = [0, 0, 0, 0]) => ({ tab: tab.concat(Array.from({ length: 8 - tab.length }, () => [])), found })

test("castle deal: the Aces start on the foundations, the other 48 cards make 8 columns of 6", () => {
    for (let n = 0; n < 10; n++) {
        const g = B.deal(K.shuffled(lcg(n)), "castle")
        assert.deepEqual(g.found, [1, 1, 1, 1])
        assert.deepEqual(g.tab.map((x) => x.length), [6, 6, 6, 6, 6, 6, 6, 6])
        assert.ok(g.tab.every((col) => col.every((v) => ST.rk(v) !== 1)))
        assert.ok(B.valid(g))
    }
})

test("a card goes onto a card one rank higher, any suit, or into an empty column", () => {
    const g = game([[c(9, 0), c(5, 1)], [c(6, 0)], [c(6, 2), c(4, 3)], [], [c(8, 1)]])
    assert.ok(B.canCol(c(5, 1), g.tab[1]), "5♥ on 6♠, colours don't matter")
    assert.ok(B.canCol(c(5, 1), g.tab[2]) === false, "the top of column 2 is a 4")
    const r = B.move(g, 0, { k: "col", c: 1 })
    assert.deepEqual(r.tab[1], [c(6, 0), c(5, 1)]); assert.deepEqual(r.tab[0], [c(9, 0)])
    assert.equal(B.move(g, 0, { k: "col", c: 2 }), null, "a 5 on a 4")
    assert.equal(B.move(g, 1, { k: "col", c: 4 }), null, "a 6 on an 8")
    assert.ok(B.move(g, 1, { k: "col", c: 3 }), "any card into an empty column")
    assert.equal(B.move(g, 0, { k: "col", c: 0 }), null)
    assert.equal(B.move(g, 3, { k: "col", c: 1 }), null, "nothing to move in an empty column")
    assert.deepEqual(g.tab[0], [c(9, 0), c(5, 1)], "the old game is left alone")
})

test("one card at a time: only the top card moves", () => {
    const g = game([[c(7), c(6, 1)], [c(7, 2)]])
    const r = B.move(g, 0, { k: "col", c: 1 })
    assert.deepEqual(r.tab[1], [c(7, 2), c(6, 1)]); assert.deepEqual(r.tab[0], [c(7)])
})

test("foundations build up by suit from the Ace", () => {
    const g = game([[c(2, 1), c(2, 0)], [c(1, 2)], [c(3, 0)]], [0, 1, 0, 0])
    assert.ok(B.canFound(c(1, 2), g.found) && B.canFound(c(2, 1), g.found))
    assert.ok(!B.canFound(c(2, 0), g.found), "no Ace of spades there yet")
    assert.equal(B.move(g, 0, { k: "found" }), null, "the top is the 2♠")
    const r = B.move(g, 1, { k: "found" })
    assert.deepEqual(r.found, [0, 1, 1, 0]); assert.deepEqual(r.tab[1], [])
    const s = B.move(r, 0, { k: "col", c: 2 })
    assert.deepEqual(s.tab[2], [c(3, 0), c(2, 0)], "a 2 on a 3, whatever the suits")
})

test("won when every foundation holds 13", () => {
    assert.ok(B.won({ tab: Array.from({ length: 8 }, () => []), found: [13, 13, 13, 13] }))
    assert.ok(!B.won({ tab: Array.from({ length: 8 }, () => []), found: [13, 13, 13, 12] }))
})

test("auto play: safe waits until every card one rank lower is up; all moves any card that can go", () => {
    const g = game([[c(3, 0)], [c(2, 1)]], [2, 0, 0, 0])
    assert.equal(B.autoMove(g, "off"), null)
    assert.equal(B.autoMove(g, "safe"), null, "the 3♠ could be a support for a 2 that is still in a column")
    assert.deepEqual(B.autoMove(g, "all"), { a: 0 })
    const h = game([[c(3, 0)], [c(4, 1)]], [2, 2, 2, 2])
    assert.deepEqual(B.autoMove(h, "safe"), { a: 0 }, "all the 2s are up, nothing needs the 3 as a support")
    const k = game([[c(1, 2)]], [0, 0, 0, 0])
    assert.deepEqual(B.autoMove(k, "safe"), { a: 0 }, "an Ace is always safe")
})

test("valid rejects junk and impossible games", () => {
    const g = B.deal(K.shuffled(lcg(4)), "castle")
    assert.ok(B.valid(g))
    const bad = (f) => { const x = JSON.parse(JSON.stringify(g)); f(x); assert.ok(!B.valid(x)) }
    bad((x) => { x.tab[0][0] = x.tab[1][0] })
    bad((x) => { x.tab[0].pop() })
    bad((x) => { x.found = [1, 1, 1] })
    bad((x) => { x.found[0] = 2 })                                       // a card of that suit still on the foundation's side
    bad((x) => { x.tab[3][2] = 52 })
    bad((x) => { x.tab[3][2] = 1.5 })
    bad((x) => { x.tab.pop() })
    assert.ok(!B.valid(null))
})

// plays the search's moves (and the safe auto play) until it is won or stuck; checks every move
function play(g, limit) {
    let worst = 0, ends = "limit"
    for (let step = 0; step < limit; step++) {
        let a
        while ((a = B.autoMove(g, "safe"))) { g = B.move(g, a.a, { k: "found" }); assert.ok(g) }
        if (B.won(g)) { ends = "won"; break }
        const f = K.finish(ST.castleSearch(g)); worst = Math.max(worst, f.worst)
        const m = f.result.move
        if (!m) { ends = f.result.stuck ? "stuck" : "capped"; break }
        const top = g.tab[m.from.c][g.tab[m.from.c].length - 1]
        assert.equal(m.card, top)
        const next = B.move(g, m.from.c, dst(m))
        assert.ok(next, "the search proposed a legal move")
        if (m.to.k === "tab") assert.equal(m.onto, g.tab[m.to.c].length ? g.tab[m.to.c][g.tab[m.to.c].length - 1] : -1)
        g = next
        assert.ok(B.valid(g))
    }
    return { ends, worst, g }
}

test("search: its moves are always legal over many random games, and no slice takes longer than 60 ms", () => {
    let worst = 0, won = 0
    for (let n = 0; n < 15; n++) {
        const r = play(B.deal(K.shuffled(lcg(700 + n)), "castle"), 400)
        worst = Math.max(worst, r.worst); if (r.ends === "won") won++
    }
    assert.ok(worst < 60, `slowest slice ${worst} ms`)
    assert.ok(won >= 1, `following the hints won ${won} of 15`)
})

test("search: a card that can't go up yet gets the move that frees the one beneath it", () => {
    // 2♥ is under the 9♣; the 9♣ can go on the 10♦, and then the 2♥ goes up (hearts has its Ace)
    const g = game([[c(2, 1), c(9, 3)], [c(10, 2)], [c(12, 0)]], [1, 1, 1, 1])
    g.tab[3] = [c(5, 0)]
    const f = K.finish(ST.castleSearch(g))
    assert.deepEqual([f.result.move.from.c, f.result.move.to.k, f.result.move.to.c], [0, "tab", 1])
})

test("search: a card that can go up is the move; no way to get a card up is stuck", () => {
    const g = game([[c(9, 0), c(2, 1)], [c(7)]], [1, 1, 1, 1])
    const f = K.finish(ST.castleSearch(g))
    assert.deepEqual([f.result.move.from.c, f.result.move.to.k], [0, "found"])
    // every column is a different rank in a dead pile: nothing goes up, only reshuffling is possible
    const dead = game([[c(11, 0), c(6, 0)], [c(13, 1)], [c(9, 2)]], [1, 1, 1, 1])
    const t = K.finish(ST.castleSearch(dead))
    assert.equal(t.result.stuck, true)
})
