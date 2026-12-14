const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const W = load("Whist")

// s: 0 spades, 1 hearts, 2 diamonds, 3 clubs; r: 1 ace, 2..10, 11 J, 12 Q, 13 K
const c = (r, s) => ({ r, s })
const tr = (...x) => x.map(([p, r, s]) => ({ p, c: c(r, s) }))
const cards = (...x) => x.map(([r, s]) => c(r, s))
// seeded random numbers so a failure can be replayed
function lcg(seed) { let s = seed >>> 0; return () => ((s = (Math.imul(s, 1664525) + 1013904223) >>> 0) / 4294967296) }
// a round in the middle of play, built by hand
function mk(o) {
    const n = o.hands.length
    return { mode: o.mode || "ohhell", n, hs: o.hs || o.hands[0].length + (o.count || 0), dealer: o.dealer || 0, trump: o.trump === undefined ? 1 : o.trump, turned: o.turned || null,
             hands: o.hands, trick: o.trick || [], turn: o.turn || 0, leader: o.leader || 0, count: o.count || 0, won: o.won || o.hands.map(() => 0),
             bids: o.bids || o.hands.map(() => 0), hist: o.hist || [], honours: [0, 0] }
}
const rules = (mode, n, extra) => Object.assign(mode === "whist"
    ? { mode, n: 4, sizes: [13], hook: true, minus: false, honours: false, to: 5, noTrumpLast: false }
    : { mode, n, sizes: W.roundSizes(3, false), hook: true, minus: false, honours: false, to: 5, noTrumpLast: false }, extra)

test("deck: 52 unique cards", () => {
    const d = W.deck()
    assert.equal(d.length, 52)
    assert.equal(new Set(d.map(W.id)).size, 52)
})

test("whist deal: 13 each, the turned card is the dealer's last card", () => {
    for (let dealer = 0; dealer < 4; dealer++) {
        const d = W.deal(4, 13, dealer)
        assert.ok(d.hands.every((h) => h.length === 13))
        assert.equal(new Set(d.hands.flat().map(W.id)).size, 52)
        assert.deepEqual(d.turned, d.hands[dealer][12])
    }
})

test("oh hell deal: hand size each, the turned card comes from the stock", () => {
    for (const [n, size] of [[3, 10], [4, 7], [5, 10], [5, 1]]) {
        const d = W.deal(n, size, 1)
        assert.ok(d.hands.every((h) => h.length === size))
        const all = d.hands.flat().concat([d.turned])
        assert.equal(new Set(all.map(W.id)).size, n * size + 1)
    }
})

test("round sizes: down to one and back up, or down only", () => {
    assert.deepEqual(W.roundSizes(3, false), [3, 2, 1, 2, 3])
    assert.deepEqual(W.roundSizes(3, true), [3, 2, 1])
    assert.equal(W.roundSizes(7, false).length, 13)
    assert.equal(W.roundSizes(10, false).length, 19)
    assert.equal(W.roundSizes(10, true).length, 10)
})

test("legal plays: lead anything, follow suit when you can, otherwise anything", () => {
    const h = cards([2, 0], [9, 0], [5, 1], [13, 3])
    assert.equal(W.legalPlays(h, []).length, 4)
    assert.deepEqual(W.legalPlays(h, tr([3, 4, 0])), cards([2, 0], [9, 0]))
    assert.equal(W.legalPlays(h, tr([3, 4, 2])).length, 4, "no diamonds: any card, trump or not")
})

test("trick winner: highest of the led suit; trump beats it; highest trump wins; ace is high", () => {
    assert.equal(W.trickWinner(tr([0, 10, 0], [1, 1, 0], [2, 13, 0], [3, 7, 0]), 1), 1)
    assert.equal(W.trickWinner(tr([0, 1, 0], [1, 2, 1], [2, 13, 2], [3, 5, 3]), 1), 1, "a low trump beats an ace")
    assert.equal(W.trickWinner(tr([0, 1, 0], [1, 2, 1], [2, 12, 1], [3, 5, 1]), 1), 2)
    assert.equal(W.trickWinner(tr([0, 3, 0], [1, 1, 2], [2, 13, 3], [3, 12, 2]), 1), 0, "off-suit cards that are not trump never win")
    assert.equal(W.trickWinner(tr([2, 5, 0], [3, 9, 0], [0, 4, 0], [1, 8, 0]), -1), 3, "seats wrap around")
    assert.equal(W.trickWinner(tr([0, 3, 0], [1, 2, 1]), -1), 0, "no trump: a heart does not beat a spade lead")
})

test("a round: playing all the cards takes every trick exactly once", () => {
    const rng = lcg(3), st = W.newRound("whist", 4, 13, 2, false, rng)
    assert.equal(st.turn, 3)
    let n = 0
    while (st.count < 13) {
        const legal = W.legalPlays(st.hands[st.turn], st.trick)
        const seat = st.turn
        if (W.playCard(st, legal[0])) { const w = W.resolveTrick(st); assert.equal(st.turn, w); assert.equal(st.leader, w) } else assert.equal(st.turn, (seat + 1) % 4)
        n++
    }
    assert.equal(n, 52)
    assert.equal(st.won.reduce((a, b) => a + b), 13)
    assert.ok(st.hands.every((h) => h.length === 0))
})

test("honours: the A K Q J of trump each side was dealt", () => {
    for (let i = 0; i < 20; i++) {
        const st = W.newRound("whist", 4, 13, i % 4, false, lcg(i))
        const hon = (p) => st.hands[p].filter((x) => x.s === st.trump && (x.r === 1 || x.r >= 11)).length
        assert.deepEqual(st.honours, [hon(0) + hon(2), hon(1) + hon(3)])
        assert.equal(st.honours[0] + st.honours[1], 4)
    }
})

test("whist hand: a point per trick over six; honours 4 or 2 only when switched on", () => {
    const st = mk({ mode: "whist", hands: [[], [], [], []], won: [4, 3, 4, 2] })
    st.honours = [3, 1]
    assert.deepEqual(W.whistHand(st, false), { tricks: [8, 5], pts: [2, 0], hon: [0, 0] })
    assert.deepEqual(W.whistHand(st, true).hon, [2, 0])
    st.honours = [4, 0]; assert.deepEqual(W.whistHand(st, true).hon, [4, 0])
    st.honours = [2, 2]; assert.deepEqual(W.whistHand(st, true).hon, [0, 0])
    st.won = [3, 3, 3, 4]; assert.deepEqual(W.whistHand(st, false).pts, [0, 1])
    st.won = [3, 3, 3, 3]; assert.deepEqual(W.whistHand(st, false).pts, [0, 0], "six tricks each: nothing")
    st.won = [7, 0, 6, 0]; assert.deepEqual(W.whistHand(st, false).pts, [7, 0], "a slam is 7")
})

test("whist apply: tricks first; honours do not count once the tricks end the game", () => {
    const hand = { tricks: [10, 3], pts: [4, 0], hon: [0, 4] }
    assert.deepEqual(W.whistApply([0, 0], hand, 5), { scores: [4, 4], hon: [0, 4], winner: -1 })
    assert.deepEqual(W.whistApply([1, 2], hand, 5), { scores: [5, 2], hon: [0, 0], winner: 0 })
    assert.deepEqual(W.whistApply([0, 3], { tricks: [7, 6], pts: [1, 0], hon: [0, 2] }, 5), { scores: [1, 5], hon: [0, 2], winner: 1 })
    assert.equal(W.whistApply([4, 0], { tricks: [7, 6], pts: [1, 0], hon: [0, 0] }, 10).winner, -1, "5 is not enough in the long game")
    assert.equal(W.GAME.LONG, 10)
})

test("whist apply: at four (one short of the game) a side cannot score honours", () => {
    assert.deepEqual(W.whistApply([4, 3], { tricks: [7, 6], pts: [0, 1], hon: [4, 0] }, 5), { scores: [4, 4], hon: [0, 0], winner: -1 })
    assert.deepEqual(W.whistApply([3, 4], { tricks: [6, 7], pts: [0, 0], hon: [4, 0] }, 5), { scores: [7, 4], hon: [4, 0], winner: 0 })
    assert.deepEqual(W.whistApply([9, 0], { tricks: [6, 6], pts: [0, 0], hon: [4, 0] }, 10).hon, [0, 0], "at nine in long whist")
})

test("oh hell points: 10 + bid when exact; else 0 or minus the difference", () => {
    assert.equal(W.ohPoints(3, 3, false), 13)
    assert.equal(W.ohPoints(0, 0, false), 10)
    assert.equal(W.ohPoints(2, 3, false), 0)
    assert.equal(W.ohPoints(2, 3, true), -1)
    assert.equal(W.ohPoints(5, 1, true), -4)
    assert.equal(W.ohPoints(2, 2, true), 12)
})

test("hook: the dealer may not make the bids add up to the hand size", () => {
    const st = mk({ hands: [[], [], [], []], hs: 5, dealer: 3 })
    st.bids = [2, 1, 1, -1]
    assert.equal(W.hookBid(st, 3), 1)
    st.bids = [3, 2, 1, -1]; assert.equal(W.hookBid(st, 3), -1, "already over: nothing is forbidden")
    st.bids = [0, 0, 0, -1]; assert.equal(W.hookBid(st, 3), 5)
    st.bids = [5, 0, 0, -1]; assert.equal(W.hookBid(st, 3), 0)
})

test("round entry, whist: scores add up and the winner shows", () => {
    const st = mk({ mode: "whist", hands: [[], [], [], []], won: [5, 2, 4, 2], trump: 2 })
    const a = W.roundEntry(rules("whist"), st, [3, 1], 0)
    assert.deepEqual(a.entry, { trump: 2, tricks: [9, 4], pts: [3, 0], hon: [0, 0] })
    assert.deepEqual(a.scores, [6, 1])
    assert.deepEqual(a.winners, [0])
    assert.deepEqual(W.roundEntry(rules("whist"), st, [0, 0], 0).winners, [])
})

test("round entry, oh hell: points per seat, winners only after the last round, ties share", () => {
    const st = mk({ hands: [[], [], []], hs: 3, won: [2, 1, 0], bids: [2, 2, 0] })
    const r = rules("ohhell", 3)
    const a = W.roundEntry(r, st, [5, 20, 10], 2)
    assert.deepEqual(a.entry.pts, [12, 0, 10])
    assert.deepEqual(a.scores, [17, 20, 20])
    assert.deepEqual(a.winners, [], "not the last round")
    const b = W.roundEntry(r, st, [5, 20, 10], 4)
    assert.deepEqual(b.winners, [1, 2], "a tie for the lead")
    assert.deepEqual(W.roundEntry(rules("ohhell", 3, { minus: true }), st, [0, 0, 0], 4).entry.pts, [12, -1, 10])
})

test("estimates: strong hands are worth more, and over random deals they add up to the hand size", () => {
    const sure = cards([1, 1], [13, 1], [12, 1])
    const weak = cards([2, 0], [3, 2], [4, 3])
    const turned = c(7, 1)
    assert.ok(W.estimateTricks(sure, 1, 3, 4, turned) > W.estimateTricks(weak, 1, 3, 4, turned) + 1.5)
    assert.ok(W.estimateTricks(cards([1, 0]), 1, 1, 4, turned) > W.estimateTricks(cards([1, 1]), 0, 1, 4, turned) - 1, "an ace is worth most as trump")
    const rng = lcg(7)
    for (const [n, hs] of [[3, 10], [4, 7], [5, 5], [4, 1], [5, 10], [3, 3]]) {
        let tot = 0
        for (let i = 0; i < 400; i++) {
            const st = W.newRound("ohhell", n, hs, 0, false, rng)
            for (let p = 0; p < n; p++) tot += W.estimateTricks(st.hands[p], st.trump, hs, n, st.turned)
        }
        assert.ok(Math.abs(tot / 400 - hs) < 0.12 * hs + 0.1, `n=${n} hs=${hs}: ${tot / 400}`)
    }
})

test("estimates: the table of mean raw strengths matches a fresh measurement", () => {
    const rng = lcg(5)
    for (const [n, hs] of [[3, 2], [4, 5], [5, 8], [4, 10]]) {
        let tot = 0
        for (let i = 0; i < 3000; i++) { const st = W.newRound("ohhell", n, hs, 0, false, rng); tot += W.rawStrength(st.hands[1], st.trump, hs, n, st.turned) }
        const measured = tot / 3000 / (hs / n)
        assert.ok(Math.abs(measured - W.RAW_MEAN[n - 3][hs - 1]) < 0.06, `n=${n} hs=${hs}: ${measured} vs ${W.RAW_MEAN[n - 3][hs - 1]}`)
    }
})

test("nearest bid skips the forbidden number and stays in range", () => {
    assert.equal(W.nearestBid(2.4, 5, -1), 2)
    assert.equal(W.nearestBid(2.4, 5, 2), 3)
    assert.equal(W.nearestBid(2.6, 5, 3), 2)
    assert.equal(W.nearestBid(0.2, 5, 0), 1)
    assert.equal(W.nearestBid(4.9, 5, 5), 4)
    assert.equal(W.nearestBid(-3, 5, -1), 0)
    assert.equal(W.nearestBid(9, 5, -1), 5)
})

test("bots bid in range and never the hook bid", () => {
    const rng = lcg(11)
    for (let i = 0; i < 600; i++) {
        const n = 3 + (i % 3), hs = 1 + (i % 7), st = W.newRound("ohhell", n, hs, i % n, false, rng)
        const lv = ["easy", "normal", "hard"][i % 3]
        for (let k = 0; k < n; k++) {
            const p = (st.dealer + 1 + k) % n, bad = k === n - 1 ? W.hookBid(st, p) : -1
            const b = W.botBid(st.hands[p], st, lv, bad, rng)
            assert.ok(Number.isInteger(b) && b >= 0 && b <= hs && b !== bad)
            st.bids[p] = b
        }
        assert.notEqual(st.bids.reduce((a, b) => a + b), hs, "the bids never add up to the hand size")
    }
})

// the card the computer plays, as the game does it: hard runs the search
function pick(st, level, rng) {
    if (level !== "hard") return W.choosePlay(st, level, rng).c
    const s = W.newSearch(st, rng)
    while (!s.done) W.stepSearch(s, 20)
    return W.bestCard(s)
}
function playRound(st, levels, rng) {
    while (st.count < st.hs) {
        const card = pick(st, levels[st.turn], rng)
        assert.ok(W.legalPlays(st.hands[st.turn], st.trick).some((x) => W.same(x, card)), "the computer played an illegal card")
        if (W.playCard(st, card)) W.resolveTrick(st)
    }
}
function bidAll(st, levels, hook, rng) {
    for (let k = 0; k < st.n; k++) {
        const p = (st.dealer + 1 + k) % st.n
        st.bids[p] = W.botBid(st.hands[p], st, levels[p], hook && k === st.n - 1 ? W.hookBid(st, p) : -1, rng)
    }
}

test("games of whist at every level: only legal cards, 13 tricks, 52 cards played", () => {
    const rng = lcg(21)
    for (let g = 0; g < 18; g++) {
        const lv = ["easy", "normal", "hard"], levels = [lv[g % 3], lv[(g + 1) % 3], lv[(g + 2) % 3], lv[g % 3]]
        const st = W.newRound("whist", 4, 13, g % 4, false, rng)
        playRound(st, levels, rng)
        assert.equal(st.won.reduce((a, b) => a + b), 13)
        assert.equal(st.hist.length, 13)
        assert.equal(new Set(st.hist.flatMap((t) => t.cards.map((x) => W.id(x.c)))).size, 52)
    }
})

test("games of oh hell at every level and size: only legal cards, the tricks add up", () => {
    const rng = lcg(22)
    for (let g = 0; g < 60; g++) {
        const n = 3 + (g % 3), hs = 1 + (g % 10), lv = ["easy", "normal", "hard"]
        if (n * hs + 1 > 52) continue
        const levels = Array.from({ length: n }, (_, p) => lv[(g + p) % 3])
        const st = W.newRound("ohhell", n, hs, g % n, g % 7 === 0, rng)
        bidAll(st, levels, true, rng)
        playRound(st, levels, rng)
        assert.equal(st.won.reduce((a, b) => a + b), hs)
        assert.equal(st.trump, g % 7 === 0 ? -1 : st.turned.s)
    }
})

test("hard beats easy at whist over many deals", () => {
    const rng = lcg(31)
    let hard = 0
    const N = 60
    for (let g = 0; g < N; g++) {
        const st = W.newRound("whist", 4, 13, g % 4, false, rng)
        playRound(st, ["hard", "easy", "hard", "easy"], rng)
        hard += st.won[0] + st.won[2]
    }
    assert.ok(hard / N > 7.2, `hard side averaged ${hard / N} tricks of 13`)
})

test("hard beats easy at oh hell over many rounds", () => {
    const rng = lcg(32)
    let hard = 0, easy = 0
    const N = 200
    for (let g = 0; g < N; g++) {
        const hs = 1 + (g % 7), st = W.newRound("ohhell", 4, hs, g % 4, false, rng)
        const levels = ["hard", "easy", "easy", "easy"]
        bidAll(st, levels, true, rng)
        playRound(st, levels, rng)
        st.bids.forEach((b, p) => { const v = W.ohPoints(b, st.won[p], false); if (p === 0) hard += v; else easy += v / 3 })
    }
    assert.ok(hard > easy * 1.15, `hard ${hard / N} against easy ${easy / N}`)
})

test("play, oh hell: take a trick you need with the cheapest winner, duck one you don't want", () => {
    // seat 1 plays last; hearts are trump; the queen of spades was led
    const lead = tr([2, 12, 0], [3, 4, 0], [0, 3, 0])
    const hand = cards([1, 0], [13, 0], [2, 2])
    const need = mk({ hands: [[], hand, [], []], trick: lead, turn: 1, leader: 2, hs: 3, bids: [0, 1, 0, 0] })
    assert.deepEqual(W.choosePlay(need, "normal").c, c(13, 0), "the king over the queen, not the ace")
    const done = mk({ hands: [[], hand, [], []], trick: lead, turn: 1, leader: 2, hs: 3, bids: [0, 0, 0, 0] })
    assert.equal(W.choosePlay(done, "normal").why, "forced", "both spades win and it wants no more tricks")
    const high = mk({ hands: [[], cards([1, 0], [9, 0], [2, 2]), [], []], trick: tr([2, 13, 0], [3, 4, 0], [0, 3, 0]), turn: 1, leader: 2, hs: 3, bids: [0, 0, 0, 0] })
    assert.deepEqual(W.choosePlay(high, "normal").c, c(9, 0), "the highest card that still loses")
})

test("play, whist: a low card when the partner is winning, the lowest trump when you must ruff", () => {
    // seat 3 is the partner of seat 1, who leads the king of spades
    const hands = [cards([5, 2], [6, 2]), cards([2, 3], [3, 3]), cards([9, 3], [8, 3]), cards([4, 0], [11, 0])]
    const part = mk({ mode: "whist", hands, trick: tr([1, 13, 0], [2, 7, 0]), turn: 3, leader: 1 })
    const r = W.choosePlay(part, "normal")
    assert.deepEqual(r.c, c(4, 0), "keep the jack")
    assert.equal(r.why, "partner")
    const ruff = mk({ mode: "whist", hands: [[], cards([2, 1], [9, 1], [7, 3]), [], []], trick: tr([0, 1, 0]), turn: 1, leader: 0, trump: 1 })
    ruff.hs = 3
    const t = W.choosePlay(ruff, "normal")
    assert.deepEqual(t.c, c(2, 1), "no spades: the lowest trump takes the ace")
    assert.equal(t.why, "win_trump")
})

test("hard play counts the cards: a king is a sure lead once the ace has gone", () => {
    const gone = tr([0, 1, 0], [1, 5, 0], [2, 3, 0], [3, 2, 0])
    const st = mk({ hands: [cards([13, 0], [4, 2], [9, 3]), cards([6, 2]), cards([7, 3]), cards([8, 2])], turn: 0, hs: 3, count: 1, bids: [1, 0, 0, 0],
                    hist: [{ cards: gone, winner: 0 }], trump: 1 })
    st.hs = 3
    const r = W.choosePlay(st, "hard")
    assert.deepEqual(r.c, c(13, 0))
    assert.equal(r.why, "lead_sure")
    assert.notEqual(W.choosePlay(st, "normal").why, "lead_sure", "normal does not count cards")
})

test("hard play remembers who has no cards left in a suit", () => {
    // seat 1 showed it has no spades, and trumps are still out: the spade king is not sure
    const hist = [{ cards: tr([0, 5, 0], [1, 2, 2], [2, 3, 0], [3, 4, 0]), winner: 0 }]
    const st = mk({ hands: [cards([12, 0], [4, 2]), cards([6, 2], [7, 1]), cards([7, 3], [8, 3]), cards([8, 2], [9, 3])], turn: 0, hs: 3, count: 1, bids: [1, 0, 0, 0], hist, trump: 1 })
    const v = W.voidsOf(st)
    assert.equal(v[1][0], true)
    assert.equal(v[0][0], false)
    assert.notEqual(W.choosePlay(st, "hard").why, "lead_sure")
})

test("the search plays a legal card, fast and in short slices", () => {
    const rng = lcg(41)
    let worst = 0, total = 0
    for (let g = 0; g < 40; g++) {
        const mode = g % 2 ? "whist" : "ohhell", n = mode === "whist" ? 4 : 3 + (g % 3), hs = mode === "whist" ? 13 : 10
        const st = W.newRound(mode, n, hs, g % n, false, rng)
        if (mode === "ohhell") bidAll(st, ["hard", "hard", "hard", "hard", "hard"], true, rng)
        const s = W.newSearch(st, rng), t0 = performance.now()
        while (!s.done) { const t = performance.now(); W.stepSearch(s, 0); worst = Math.max(worst, performance.now() - t) }
        total = Math.max(total, performance.now() - t0)
        assert.equal(s.samples, W.SAMPLES)
        assert.ok(W.legalPlays(st.hands[st.turn], st.trick).some((x) => W.same(x, W.bestCard(s))))
    }
    assert.ok(worst < 60, `a slice took ${worst} ms`)
    assert.ok(total < 400, `a whole search took ${total} ms`)
})

test("the other computer moves are quick too", () => {
    const rng = lcg(42)
    let worst = 0
    for (let g = 0; g < 100; g++) {
        const st = W.newRound("ohhell", 5, 10, g % 5, false, rng)
        let t = performance.now()
        W.botBid(st.hands[1], st, "hard", -1, rng)
        W.choosePlay(st, "hard", rng)
        worst = Math.max(worst, performance.now() - t)
    }
    assert.ok(worst < 60, `${worst} ms`)
})

test("hint: the hard play is always a legal card with a known reason", () => {
    const rng = lcg(43), known = ["only", "lead_sure", "lead_high", "lead_short", "lead_low", "win_sure", "win_cheap", "win_trump", "partner", "dump", "duck", "dump_high", "forced"]
    const seen = new Set()
    for (let g = 0; g < 30; g++) {
        const mode = g % 2 ? "whist" : "ohhell", st = W.newRound(mode, mode === "whist" ? 4 : 4, mode === "whist" ? 13 : 6, g % 4, false, rng)
        if (mode === "ohhell") bidAll(st, ["hard", "hard", "hard", "hard"], true, rng)
        while (st.count < st.hs) {
            const r = W.choosePlay(st, "hard", rng)
            assert.ok(known.includes(r.why), r.why)
            seen.add(r.why)
            assert.ok(W.legalPlays(st.hands[st.turn], st.trick).some((x) => W.same(x, r.c)))
            if (W.playCard(st, r.c)) W.resolveTrick(st)
        }
    }
    assert.ok(seen.size >= 8, [...seen].join())
})

// ---- saved games
function midGame(mode, steps, round) {
    const rng = lcg(51), r = rules(mode, 4, mode === "whist" ? {} : { sizes: W.roundSizes(3, false) })
    const st = W.newRound(mode, r.n, mode === "whist" ? 13 : r.sizes[round || 0], 1, false, rng)
    if (mode === "ohhell") bidAll(st, ["normal", "normal", "normal", "normal"], true, rng)
    for (let i = 0; i < steps; i++) { if (W.playCard(st, W.choosePlay(st, "normal", rng).c)) { if (i === steps - 1) break; W.resolveTrick(st) } }
    const phase = st.trick.length === st.n ? "collect" : "play"
    return { rules: r, phase, bidSeat: 0, sheet: [], scores: mode === "whist" ? [0, 0] : [0, 0, 0, 0], st }
}

test("save: real games of both modes are accepted, also as JSON", () => {
    for (const [mode, steps] of [["whist", 0], ["whist", 1], ["whist", 22], ["whist", 51], ["ohhell", 0], ["ohhell", 1], ["ohhell", 5], ["ohhell", 11]]) {
        const g = midGame(mode, steps)
        assert.ok(W.validGame(g), `${mode} after ${steps} cards`)
        assert.ok(W.validGame(JSON.parse(JSON.stringify(g))))
    }
    const bid = midGame("ohhell", 0)
    bid.phase = "bid"; bid.st.bids = [-1, -1, -1, -1]; bid.bidSeat = 2
    assert.ok(W.validGame(bid))
})

test("save: junk, missing parts and impossible states are rejected", () => {
    const bad = (fn, mode) => { const g = JSON.parse(JSON.stringify(midGame(mode || "ohhell", 7))); fn(g); assert.equal(W.validGame(g), false, fn.toString()) }
    for (const junk of [null, undefined, 5, "x", [], {}]) assert.equal(W.validGame(junk), false)
    bad((g) => { g.rules.mode = "bridge" })
    bad((g) => { g.rules.n = 6 })
    bad((g) => { g.rules.sizes = [10, 10, 10, 10, 10] })
    bad((g) => { g.phase = "gameover" })
    bad((g) => { g.scores = [1, 0, 0, 0] })
    bad((g) => { g.scores = [0, 0] })
    bad((g) => { g.st.hands[0].pop() })
    bad((g) => { g.st.hands[0][0] = g.st.hands[1][0] })
    bad((g) => { g.st.hands[0][0] = { r: 14, s: 0 } })
    bad((g) => { g.st.turn = (g.st.turn + 1) % 4 })
    bad((g) => { g.st.won[0] += 1 })
    bad((g) => { g.st.bids[0] = 9 })
    bad((g) => { g.st.trump = 7 })
    bad((g) => { g.st.hs = 4 })
    bad((g) => { g.st.hist = [] })
    bad((g) => { g.phase = "collect" })
    bad((g) => { g.st.bids[2] = -1 })
    bad((g) => { g.st.turned = { r: 2, s: (g.st.trump + 1) % 4 } })
    bad((g) => { g.sheet = [{}] })
    bad((g) => { g.rules.hook = "yes" })
    bad((g) => { g.rules.mode = "whist" })
    bad((g) => { g.rules.to = 6 }, "whist")
    bad((g) => { g.rules.to = 7 }, "whist")
    bad((g) => { g.rules.noTrumpLast = true }, "whist")
    bad((g) => { g.scores = [5, 0] }, "whist")
    bad((g) => { g.st.hands[3] = [] }, "whist")
    bad((g) => { g.st.n = 3 }, "whist")
})

test("save: a finished sheet entry must add up to the scores", () => {
    const g = midGame("whist", 9)
    g.sheet = [{ trump: 1, tricks: [8, 5], pts: [2, 0], hon: [0, 2] }]; g.scores = [2, 2]
    assert.ok(W.validGame(g))
    g.scores = [2, 0]; assert.equal(W.validGame(g), false)
    const o = midGame("ohhell", 2, 1)
    o.sheet = [{ size: 3, trump: 1, bids: [1, 1, 1, 1], won: [1, 1, 1, 1], pts: [11, 11, 11, 11] }]; o.scores = [11, 11, 11, 11]
    assert.ok(W.validGame(o))
    o.sheet[0].pts[2] = 0; assert.equal(W.validGame(o), false)
})
