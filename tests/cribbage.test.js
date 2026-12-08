const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const CR = load("Cribbage")

// s: 0 spades, 1 hearts, 2 diamonds, 3 clubs
const c = (r, s) => ({ r, s })
const total = (hand, cut, crib) => CR.scoreHand(hand, cut, !!crib).total
const has = (res, re, pts) => res.parts.some((p) => re.test(p.label) && (pts === undefined || p.pts === pts))

test("deck has 52 unique cards", () => {
    const d = CR.deck()
    assert.equal(d.length, 52)
    assert.equal(new Set(d.map((x) => x.r * 10 + x.s)).size, 52)
})

test("counting: 5-5-5-J with a 5 starter, jack matching the starter's suit = 29", () => {
    const r = CR.scoreHand([c(5, 0), c(5, 1), c(5, 2), c(11, 3)], c(5, 3))
    assert.equal(r.total, 29)
    assert.ok(has(r, /nobs/, 1))
    assert.ok(has(r, /pair royal/, 12), "four fives is 12 for pairs")
})

test("counting: 5-5-5-J with a 5 starter, jack of another suit = 28", () => {
    const r = CR.scoreHand([c(5, 0), c(5, 1), c(5, 2), c(11, 2)], c(5, 3))
    assert.equal(r.total, 28)
})

test("counting: nothing scores 0", () => {
    assert.equal(total([c(2, 0), c(4, 1), c(6, 2), c(8, 3)], c(13, 0)), 0)
})

test("counting: a run of five with two fifteens = 9", () => {
    const r = CR.scoreHand([c(3, 0), c(4, 1), c(5, 2), c(6, 3)], c(7, 0))
    assert.equal(r.total, 9)
    assert.ok(has(r, /Run of 5/, 5))
})

test("counting: double run of four (6-7-7-8-9) scores 8 for the run", () => {
    const r = CR.scoreHand([c(6, 0), c(7, 1), c(7, 2), c(8, 3)], c(9, 0))
    assert.ok(has(r, /Run of 4 \(x2\)/, 8))
})

test("counting: four-card flush scores 4, five-card flush scores 5", () => {
    const four = CR.scoreHand([c(2, 1), c(5, 1), c(9, 1), c(12, 1)], c(3, 0))
    assert.ok(has(four, /Flush \(four cards\)/, 4))
    const five = CR.scoreHand([c(2, 1), c(5, 1), c(9, 1), c(12, 1)], c(3, 1))
    assert.ok(has(five, /Flush \(five cards\)/, 5))
})

test("crib: a flush needs all five cards of one suit", () => {
    const yes = CR.scoreHand([c(2, 1), c(5, 1), c(9, 1), c(12, 1)], c(3, 1), true)
    assert.ok(has(yes, /Flush \(crib\)/, 5))
    const no = CR.scoreHand([c(2, 1), c(5, 1), c(9, 1), c(12, 1)], c(3, 0), true)
    assert.ok(!has(no, /Flush/))
})

test("counting: his nobs needs a jack of the starter's suit", () => {
    assert.ok(has(CR.scoreHand([c(11, 2), c(2, 0), c(4, 1), c(9, 3)], c(6, 2)), /nobs/, 1))
    assert.ok(!has(CR.scoreHand([c(11, 2), c(2, 0), c(4, 1), c(9, 3)], c(6, 1)), /nobs/))
})

test("his heels: a jack turned up scores 2 for the dealer", () => {
    assert.equal(CR.heels(c(11, 0)), 2)
    assert.equal(CR.heels(c(10, 0)), 0)
})

test("breakdown parts add up to the total", () => {
    const r = CR.scoreHand([c(5, 0), c(5, 1), c(10, 2), c(11, 3)], c(5, 3))
    assert.equal(r.total, r.parts.reduce((a, p) => a + p.pts, 0))
})

test("pegging: three of a kind scores 6 and 15 for 2 more", () => {
    assert.equal(CR.pegPoints([c(5, 0), c(5, 1), c(5, 2)], 15), 8)
})

test("pegging: a pair scores 2, a run of three scores 3", () => {
    assert.equal(CR.pegPoints([c(7, 0), c(7, 1)], 14), 2)
    assert.equal(CR.pegPoints([c(2, 0), c(4, 1), c(3, 2)], 9), 3)
})

test("pegging: reaching 31 scores 2", () => {
    assert.equal(CR.pegPoints([c(10, 0), c(10, 1), c(11, 2)], 31), 2)
})

test("pegging: the other player cannot play, so the last card scores 1 (go) and the count resets", () => {
    let st = CR.newPegging([[c(13, 0), c(5, 0)], [c(13, 1), c(9, 1)]], 0)
    assert.equal(st.turn, 1)
    st = CR.pegPlay(st, 1, c(13, 1))                  // computer K, count 10
    assert.equal(st.turn, 0)
    st = CR.pegPlay(st, 0, c(13, 0))                  // you K, count 20, pair of kings = 2
    assert.equal(st.scores[0], 2)
    assert.equal(st.turn, 1)
    st = CR.pegPlay(st, 1, c(9, 1))                   // computer 9, count 29
    assert.equal(st.event.go, true, "you cannot play 5 on 29, so computer scores the go")
    assert.equal(st.scores[1], 1)
    assert.equal(st.total, 0)
    assert.equal(st.turn, 0)
    st = CR.pegPlay(st, 0, c(5, 0))                   // last card of the round
    assert.equal(st.event.last, true)
    assert.equal(st.scores[0], 3)
    assert.equal(st.turn, -1)
})

test("pegging: a card that makes 31 scores 2 and resets the count", () => {
    let st = CR.newPegging([[c(1, 0)], [c(10, 1), c(10, 2), c(11, 3)]], 0)
    st = CR.pegPlay(st, 1, c(10, 1))                  // computer 10, count 10
    st = CR.pegPlay(st, 0, c(1, 0))                   // you A, count 11
    st = CR.pegPlay(st, 1, c(10, 2))                  // computer 10, count 21; you are out so it carries on
    assert.equal(st.total, 21)
    assert.equal(st.turn, 1)
    st = CR.pegPlay(st, 1, c(11, 3))                  // computer J, count 31
    assert.equal(st.scores[1], 2)
    assert.equal(st.total, 0)
    assert.equal(st.turn, -1)
})

test("computer pegging picks the card that scores most", () => {
    const pick = CR.botPegCard([c(5, 2), c(4, 0)], [c(10, 3)], 10)
    assert.deepEqual(pick, c(5, 2))
})

test("computer pegging returns null when no card fits under 31", () => {
    assert.equal(CR.botPegCard([c(10, 0)], [], 25), null)
})

test("discard: returns two cards from the hand and keeps four", () => {
    const hand = [c(5, 0), c(5, 1), c(9, 2), c(11, 3), c(2, 0), c(13, 2)]
    const d = CR.chooseDiscards(hand, false)
    assert.equal(d.length, 2)
    assert.ok(d.every((x) => hand.includes(x)))
    assert.notEqual(d[0], d[1])
})

test("a full round of pegging always finishes with every card played", () => {
    for (let g = 0; g < 40; g++) {
        const d = CR.deck()
        const hands = [d.slice(0, 4), d.slice(4, 8)]
        let st = CR.newPegging(hands, 0), guard = 0
        while (st.turn !== -1 && guard++ < 50) {
            const p = st.turn
            const card = CR.botPegCard(st.hands[p], st.series, st.total)
            assert.ok(card, "the player to move always has a legal card")
            st = CR.pegPlay(st, p, card)
        }
        assert.equal(st.hands[0].length + st.hands[1].length, 0)
        assert.ok(st.scores[0] + st.scores[1] >= 1)
    }
})
