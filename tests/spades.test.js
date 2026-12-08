const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const S = load("Spades")

const c = (r, s) => ({ r, s })                 // s: 0 spades, 1 hearts, 2 diamonds, 3 clubs

test("deck has 52 unique cards", () => {
    const d = S.deck()
    assert.equal(d.length, 52)
    assert.equal(new Set(d.map((x) => x.r * 10 + x.s)).size, 52)
})

test("trick winner: highest spade beats any led suit", () => {
    const t = [{ p: 0, c: c(13, 1) }, { p: 1, c: c(2, 0) }, { p: 2, c: c(1, 1) }, { p: 3, c: c(9, 1) }]
    assert.equal(S.trickWinner(t).p, 1)
})

test("trick winner: without spades the highest card of the led suit wins", () => {
    const t = [{ p: 0, c: c(10, 2) }, { p: 1, c: c(1, 3) }, { p: 2, c: c(12, 2) }, { p: 3, c: c(13, 1) }]
    assert.equal(S.trickWinner(t).p, 2)
})

test("ace is high for trick winning", () => {
    const t = [{ p: 0, c: c(13, 1) }, { p: 1, c: c(1, 1) }]
    assert.equal(S.trickWinner(t).p, 1)
})

test("legal plays: must follow the led suit when you can", () => {
    const hand = [c(2, 1), c(5, 0), c(9, 3)]
    const trick = [{ p: 1, c: c(7, 1) }]
    assert.deepEqual(S.legalPlays(hand, trick, false), [c(2, 1)])
})

test("legal plays: any card when you cannot follow", () => {
    const hand = [c(2, 0), c(5, 3)]
    const trick = [{ p: 1, c: c(7, 1) }]
    assert.equal(S.legalPlays(hand, trick, false).length, 2)
})

test("legal plays: spades cannot lead until broken", () => {
    const hand = [c(2, 0), c(5, 3)]
    assert.deepEqual(S.legalPlays(hand, [], false), [c(5, 3)])
    assert.equal(S.legalPlays(hand, [], true).length, 2)
})

test("legal plays: a spades-only hand may lead spades", () => {
    const hand = [c(2, 0), c(5, 0)]
    assert.equal(S.legalPlays(hand, [], false).length, 2)
})

test("scoring: made contract gives 10 per bid, and a set costs 10 per bid", () => {
    const r = S.scoreHand([4, 3, 2, 4], [false, false, false, false], [3, 0, 3, 0], [0, 0])
    // team 0 bid 4+2=6 and took 6 -> 60; team 1 bid 3+4=7 and took 0 -> -70
    assert.deepEqual(r.pts, [60, -70])
    assert.deepEqual(r.bags, [0, 0])
})

test("scoring: overtricks become bags", () => {
    const r = S.scoreHand([3, 2, 4, 2], [false, false, false, false], [3, 2, 5, 0], [0, 0])
    // team 0 bid 3+4=7 and took 8 -> 70 + 1 bag; team 1 bid 2+2=4 and took 2 -> -40
    assert.deepEqual(r.pts, [71, -40])
    assert.deepEqual(r.bags, [1, 0])
})

test("scoring: a set costs 10 per bid", () => {
    const r = S.scoreHand([5, 3, 3, 2], [false, false, false, false], [1, 2, 1, 2], [0, 0])
    // team 0 bid 5+3=8 and took 2 -> -80; team 1 bid 3+2=5 and took 4 -> -50
    assert.deepEqual(r.pts, [-80, -50])
})

test("nil: succeeds for +100 when the nil player takes no tricks", () => {
    const r = S.scoreHand([0, 3, 4, 2], [true, false, false, false], [0, 2, 4, 1], [0, 0])
    // team 0: nil (0) + partner bid 4 took 4 -> 40 + 100 nil
    assert.equal(r.pts[0], 140)
})

test("nil: fails for -100 when the nil player takes a trick", () => {
    const r = S.scoreHand([0, 3, 4, 2], [true, false, false, false], [1, 2, 3, 1], [0, 0])
    // team 0 bid 4 took 4 -> 40, nil broken -100
    assert.equal(r.pts[0], -60)
})

test("bags: 10 accumulated bags cost 100 points and reset by 10", () => {
    const r = S.scoreHand([1, 1, 1, 1], [false, false, false, false], [6, 0, 0, 0], [8, 0])
    // team 0 bid 2 took 6 -> 20 + 4 overtricks -> bags 8+4 = 12 -> -100, bags 2
    assert.equal(r.bags[0], 2)
    assert.equal(r.pts[0], 20 + 4 - 100)
})

test("game ends at 500, higher score wins when both reach it", () => {
    assert.equal(S.winner([510, 300]), 0)
    assert.equal(S.winner([300, 520]), 1)
    assert.equal(S.winner([499, 499]), -1)
    assert.equal(S.winner([520, 530]), 1)
})

test("sortHand groups spades first and high to low", () => {
    const h = S.sortHand([c(2, 3), c(1, 0), c(13, 0), c(9, 1)])
    assert.deepEqual(h, [c(1, 0), c(13, 0), c(9, 1), c(2, 3)])
})

test("bot bids a whole number of at least 1, or nil with a weak hand", () => {
    const strong = [c(1, 0), c(13, 0), c(12, 0), c(1, 1), c(13, 1), c(1, 2), c(1, 3), c(2, 3), c(3, 3), c(4, 2), c(5, 2), c(6, 1), c(7, 1)]
    const b = S.botBid(strong)
    assert.equal(b.nil, false)
    assert.ok(b.bid >= 4 && b.bid <= 13)
    const weak = [c(2, 0), c(3, 0), c(9, 1), c(8, 1), c(7, 2), c(4, 2), c(6, 3), c(5, 3), c(9, 3), c(10, 3), c(10, 2), c(8, 2), c(4, 1)]
    const w = S.botBid(weak)
    assert.equal(w.nil, true)
    assert.equal(w.bid, 0)
})

test("bot follows suit and plays the cheapest card that wins", () => {
    const hand = [c(3, 2), c(12, 2), c(9, 2), c(1, 0)]
    const trick = [{ p: 1, c: c(10, 2) }]
    const pick = S.botPlay(hand, trick, true, { nil: false, needTricks: true, partnerWinning: false, partnerNil: false })
    assert.deepEqual(pick, c(12, 2))
})

test("bot does not overtake its partner when partner is winning", () => {
    const hand = [c(12, 2), c(9, 2)]
    const trick = [{ p: 3, c: c(2, 2) }, { p: 0, c: c(13, 2) }]
    const pick = S.botPlay(hand, trick, true, { nil: false, needTricks: true, partnerWinning: true, partnerNil: false })
    assert.deepEqual(pick, c(9, 2))
})

test("bot nil player plays the lowest card", () => {
    const hand = [c(2, 1), c(13, 1), c(7, 0)]
    const pick = S.botPlay(hand, [], true, { nil: true, needTricks: false, partnerWinning: false, partnerNil: false })
    assert.deepEqual(pick, c(2, 1))
})

test("a full computer hand plays 13 tricks without getting stuck", () => {
    for (let game = 0; game < 30; game++) {
        const d = S.deck()
        const hands = [[], [], [], []]
        for (let i = 0; i < 52; i++) hands[i % 4].push(d[i])
        let h = hands.map((x) => S.sortHand(x))
        let broken = false, leader = 0, counts = [0, 0, 0, 0]
        for (let t = 0; t < 13; t++) {
            const trick = []
            let p = leader
            for (let k = 0; k < 4; k++) {
                const ctx = { nil: false, needTricks: true, partnerWinning: false, partnerNil: false }
                const card = S.botPlay(h[p], trick, broken, ctx)
                assert.ok(h[p].includes(card), "card in hand")
                assert.ok(S.legalPlays(h[p], trick, broken).includes(card), "card is legal")
                h[p] = h[p].filter((x) => x !== card)
                if (card.s === 0) broken = true
                trick.push({ p, c: card })
                p = (p + 1) % 4
            }
            const w = S.trickWinner(trick).p
            counts[w]++
            leader = w
        }
        assert.equal(counts.reduce((a, b) => a + b, 0), 13)
        assert.ok(h.every((x) => x.length === 0))
    }
})
