const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
// the move of a Stuck.js search as the argument of B.move
const dst = (m) => m.to.k === "found" ? { k: "found" } : { k: "col", c: m.to.c }
const B = load("BeleagueredCastle"), ST = load("Stuck"), K = require("./soldeck.js"), { lcg } = K

const c = (r, s = 0) => K.face(r, s)
const game = (tab, found = [0, 0, 0, 0]) => ({ tab: tab.concat(Array.from({ length: 8 - tab.length }, () => [])), found })

test("streets deal: all 52 cards, Aces included, in 4 columns of 7 and 4 of 6, foundations empty", () => {
    for (let n = 0; n < 10; n++) {
        const g = B.deal(K.shuffled(lcg(n)), "streets")
        assert.deepEqual(g.found, [0, 0, 0, 0])
        assert.deepEqual(g.tab.map((x) => x.length), [7, 7, 7, 7, 6, 6, 6, 6])
        assert.ok(K.isFullDeck(g.tab))
        assert.ok(B.valid(g))
    }
})

test("an Ace goes up first and can also sit on a 2 or in an empty column", () => {
    const g = game([[c(5), c(1, 1)], [c(2, 3)], [c(9)], []])
    assert.ok(B.canCol(c(1, 1), g.tab[1]), "A on 2")
    assert.ok(B.canFound(c(1, 1), g.found))
    assert.ok(!B.canFound(c(2, 3), g.found), "a 2 needs its Ace first")
    assert.deepEqual(B.autoMove(g, "safe"), { a: 0 }, "the Ace of hearts goes up at once")
    const r = B.move(g, 0, { k: "found" })
    assert.deepEqual(r.found, [0, 1, 0, 0])
    assert.ok(B.move(g, 0, { k: "col", c: 3 }), "an empty column takes it too")
})

test("with no Aces up the safe rule holds back a 2 until every Ace is up", () => {
    const g = game([[c(2, 0)], [c(1, 0)]], [0, 0, 0, 0])
    assert.deepEqual(B.autoMove(game([[c(2, 1)]], [0, 1, 0, 0]), "safe"), null, "the other three Aces are still in play")
    assert.deepEqual(B.autoMove(game([[c(2, 1)]], [0, 1, 1, 1]), "safe"), null, "the A♠ is not up yet")
    assert.deepEqual(B.autoMove(game([[c(2, 1)]], [1, 1, 1, 1]), "safe"), { a: 0 })
    assert.deepEqual(B.autoMove(g, "safe"), { a: 1 }, "the Ace goes, the 2 on it is not the top")
})

test("following the hints in a streets game: every move is legal and cards go up", () => {
    let up = 0, worst = 0
    for (let n = 0; n < 15; n++) {
        let g = B.deal(K.shuffled(lcg(900 + n)), "streets")
        for (let step = 0; step < 500 && !B.won(g); step++) {
            let a
            while ((a = B.autoMove(g, "safe"))) g = B.move(g, a.a, { k: "found" })
            if (B.won(g)) break
            const f = K.finish(ST.castleSearch(g)); worst = Math.max(worst, f.worst)
            if (!f.result.move) break
            g = B.move(g, f.result.move.from.c, dst(f.result.move))
            assert.ok(g && B.valid(g))
        }
        up += B.foundTotal(g.found)
    }
    assert.ok(worst < 60, `slowest slice ${worst} ms`)
    assert.ok(up >= 30, `${up} cards went up in 15 games`)
})
