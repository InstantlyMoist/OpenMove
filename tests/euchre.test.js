const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const E = load("Euchre")

// s: 0 spades, 1 hearts, 2 diamonds, 3 clubs. Spades are trump in most tests.
const c = (r, s) => ({ r, s })

test("deck has 24 unique cards from nine to ace", () => {
    const d = E.deck()
    assert.equal(d.length, 24)
    assert.equal(new Set(d.map((x) => x.r * 10 + x.s)).size, 24)
    assert.ok(d.every((x) => (x.r >= 9 && x.r <= 13) || x.r === 1))
})

test("left bower: the jack of the same colour counts as trump", () => {
    // trump spades: J♣ is the left bower
    assert.equal(E.effSuit(c(11, 3), 0), 0)
    assert.equal(E.effSuit(c(11, 2), 0), 2, "J♦ is not the left bower when spades are trump")
    assert.equal(E.effSuit(c(11, 1), 1), 1, "right bower J♥ stays hearts")
    assert.equal(E.effSuit(c(11, 2), 1), 1, "J♦ is the left bower when hearts are trump")
})

test("bowers rank above every other trump card: right, then left, then ace", () => {
    const right = E.strength(c(11, 0), 0, 0)
    const left = E.strength(c(11, 3), 0, 0)
    const ace = E.strength(c(1, 0), 0, 0)
    assert.ok(right > left && left > ace)
    assert.ok(E.strength(c(9, 0), 0, 0) > E.strength(c(1, 1), 0, 1), "trump 9 beats led-suit ace")
})

test("trick winner: a left bower led in spades wins over the ace of spades", () => {
    const t = [{ p: 0, c: c(11, 3) }, { p: 1, c: c(1, 0) }, { p: 2, c: c(13, 0) }, { p: 3, c: c(10, 0) }]
    assert.equal(E.trickWinner(t, 0).p, 0, "the left bower is the highest trump except the right bower")
})

test("trick winner: off-suit cards never win", () => {
    const t = [{ p: 0, c: c(10, 1) }, { p: 1, c: c(1, 2) }, { p: 2, c: c(9, 1) }, { p: 3, c: c(13, 3) }]
    assert.equal(E.trickWinner(t, 0).p, 0)
})

test("legal plays: a left bower follows the led spades", () => {
    const hand = [c(11, 3), c(9, 2), c(13, 1)]
    const trick = [{ p: 1, c: c(10, 0) }]
    assert.deepEqual(E.legalPlays(hand, trick, 0), [c(11, 3)])
})

test("legal plays: if you cannot follow, any card", () => {
    const hand = [c(9, 2), c(13, 1)]
    const trick = [{ p: 1, c: c(10, 0) }]
    assert.equal(E.legalPlays(hand, trick, 0).length, 2)
})

test("scoring: 3 or 4 tricks makes 1 point, 5 tricks 2 points, alone 5 tricks 4 points", () => {
    assert.deepEqual(E.scoreRound(0, false, [3, 2]), { team: 0, pts: 1, euchre: false })
    assert.deepEqual(E.scoreRound(0, false, [4, 1]), { team: 0, pts: 1, euchre: false })
    assert.deepEqual(E.scoreRound(0, false, [5, 0]), { team: 0, pts: 2, euchre: false })
    assert.deepEqual(E.scoreRound(1, true, [0, 5]), { team: 1, pts: 4, euchre: false })
})

test("scoring: a euchre (makers take fewer than 3 tricks) gives the defenders 2", () => {
    assert.deepEqual(E.scoreRound(0, false, [2, 3]), { team: 1, pts: 2, euchre: true })
    assert.deepEqual(E.scoreRound(0, true, [1, 4]), { team: 1, pts: 2, euchre: true })
})

test("game ends at 10 points", () => {
    assert.equal(E.winner([10, 4]), 0)
    assert.equal(E.winner([9, 10]), 1)
    assert.equal(E.winner([9, 9]), -1)
})

test("ordering up: a right bower plus an ace is enough to order up", () => {
    const hand = [c(11, 0), c(1, 0), c(9, 1), c(10, 2), c(12, 3)]
    assert.equal(E.botOrderUp(hand, c(13, 0), false), true)
})

test("ordering up: a hand with no trump passes", () => {
    const hand = [c(9, 1), c(10, 2), c(12, 3), c(13, 1), c(1, 2)]
    assert.equal(E.botOrderUp(hand, c(13, 0), false), false)
})

test("calling a suit never names the turned-down suit", () => {
    const hand = [c(11, 1), c(1, 1), c(13, 1), c(12, 1), c(10, 2)]
    for (let s = 0; s < 4; s++) assert.notEqual(E.botCallSuit(hand, s, true), s)
    assert.equal(E.botCallSuit(hand, 0, false), 1, "hearts is the strong suit to call")
})

test("going alone needs a very strong hand", () => {
    assert.equal(E.botGoAlone([c(11, 0), c(11, 3), c(1, 0), c(13, 0), c(12, 0)], 0), true)
    assert.equal(E.botGoAlone([c(11, 0), c(9, 1), c(10, 2), c(12, 3), c(13, 1)], 0), false)
})

test("discard: the dealer throws away an off-suit card, keeping trump", () => {
    const hand = [c(11, 0), c(1, 0), c(9, 2), c(13, 1), c(12, 3), c(10, 2)]
    const d = E.botDiscard(hand, 0)
    assert.notEqual(E.effSuit(d, 0), 0)
    assert.ok(hand.includes(d))
})

test("computer leads trump when its side made the trump call", () => {
    const hand = [c(9, 0), c(11, 0), c(10, 2), c(13, 1)]
    const pick = E.botPlay(hand, [], 0, { makers: true, partnerWinning: false })
    assert.deepEqual(pick, c(11, 0))
})

test("computer does not overtake its partner", () => {
    const hand = [c(10, 2), c(13, 2)]
    const trick = [{ p: 0, c: c(1, 2) }]
    const pick = E.botPlay(hand, trick, 0, { makers: false, partnerWinning: true })
    assert.deepEqual(pick, c(10, 2))
})

test("a full computer round uses the 24-card deck and plays five tricks, each legal", () => {
    for (let g = 0; g < 40; g++) {
        const d = E.deck()
        const hands = [[], [], [], []]
        for (let i = 0; i < 20; i++) hands[i % 4].push(d[i])
        const trump = d[20].s
        let leader = 1, counts = [0, 0]
        for (let t = 0; t < 5; t++) {
            const trick = []
            let p = leader
            for (let k = 0; k < 4; k++) {
                const card = E.botPlay(hands[p], trick, trump, { makers: p % 2 === 0, partnerWinning: false })
                assert.ok(hands[p].includes(card))
                assert.ok(E.legalPlays(hands[p], trick, trump).includes(card))
                hands[p] = hands[p].filter((x) => x !== card)
                trick.push({ p, c: card })
                p = (p + 1) % 4
            }
            const w = E.trickWinner(trick, trump).p
            counts[w % 2]++
            leader = w
        }
        assert.equal(counts[0] + counts[1], 5)
        assert.ok(hands.every((h) => h.length === 0))
    }
})
