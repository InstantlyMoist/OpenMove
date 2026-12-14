const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const D = load("Durak")
const GS = load("GameSave")

function lcg(seed) { let x = seed >>> 0; return () => ((x = (Math.imul(x, 1664525) + 1013904223) >>> 0) / 4294967296) }
// suits: 0 spades, 1 hearts, 2 diamonds, 3 clubs; ranks 6..14 (J 11, Q 12, K 13, A 14)
const c = (r, s) => s * 9 + r - 6
// A hand-made state: 2 players, spades are trumps, player 0 attacks player 1.
function state(o) {
    const g = D.newGame({ opp: o.opp || 1, variant: o.variant || "throw" }, lcg(1))
    g.trump = 0
    g.hands = o.hands; g.known = g.hands.map(() => [])
    g.stock = o.stock || []; g.out = o.out || []; g.table = o.table || []
    g.att = o.att || 0; g.def = o.def === undefined ? 1 : o.def; g.turn = o.turn === undefined ? g.att : o.turn
    g.phase = o.phase || "lead"; g.passes = []
    return g
}
const ids = (arr) => arr.slice().sort((a, b) => a - b)

test("the deal: 36 unique cards, 6 each, trump from the bottom card, lowest trump leads", () => {
    for (let seed = 1; seed <= 60; seed++) {
        const opp = 1 + (seed % 3)
        const g = D.newGame({ opp, variant: "throw" }, lcg(seed))
        const all = g.hands.flat().concat(g.stock)
        assert.equal(all.length, 36)
        assert.equal(new Set(all).size, 36)
        g.hands.forEach((h) => assert.equal(h.length, 6))
        assert.equal(g.stock.length, 36 - 6 * (opp + 1))
        assert.equal(g.trump, D.suit(g.stock[0]), "the trump is the suit of the bottom card")
        const trumps = g.hands.map((h) => h.filter((x) => D.suit(x) === g.trump).map(D.rank))
        const low = Math.min(...trumps.flat())
        if (trumps.flat().length) assert.ok(trumps[g.att].includes(low), "the holder of the lowest trump attacks")
        assert.equal(g.def, (g.att + 1) % (opp + 1))
        assert.equal(g.phase, "lead")
        assert.equal(g.turn, g.att)
    }
})

test("sorted hands: by suit and rank, trumps last", () => {
    const g = state({ hands: [[], []] })
    const hand = [c(14, 0), c(9, 3), c(6, 0), c(10, 1), c(7, 3), c(8, 2)]
    assert.deepEqual(D.sorted(g, hand), [c(10, 1), c(8, 2), c(7, 3), c(9, 3), c(6, 0), c(14, 0)])
    assert.deepEqual(hand[0], c(14, 0), "the hand itself is not reordered")
})

test("what beats what", () => {
    const g = state({ hands: [[], []] })
    assert.ok(D.beats(g, c(7, 1), c(8, 1)), "higher of the same suit")
    assert.ok(!D.beats(g, c(8, 1), c(7, 1)), "lower of the same suit")
    assert.ok(!D.beats(g, c(7, 1), c(14, 2)), "another suit, not a trump")
    assert.ok(D.beats(g, c(14, 1), c(6, 0)), "any trump beats a plain card")
    assert.ok(D.beats(g, c(9, 0), c(10, 0)), "higher trump beats a trump")
    assert.ok(!D.beats(g, c(10, 0), c(9, 0)), "lower trump does not")
    assert.ok(!D.beats(g, c(6, 0), c(14, 1)), "a plain card never beats a trump")
    assert.ok(!D.beats(g, c(7, 1), c(7, 1)), "a card does not beat itself")
})

test("leading: the attacker may lead any card, nobody else may add", () => {
    const g = state({ hands: [[c(6, 1), c(9, 2), c(14, 0)], [c(7, 1)]] })
    assert.deepEqual(ids(D.adds(g, 0)), ids(g.hands[0]))
    assert.deepEqual(D.adds(g, 1), [])
    D.apply(g, { t: "add", p: 0, id: c(9, 2) })
    assert.equal(g.phase, "defend")
    assert.equal(g.turn, 1)
    assert.deepEqual(g.table, [{ a: c(9, 2), d: -1 }])
    assert.throws(() => D.apply(g, { t: "add", p: 0, id: c(6, 1) }), /illegal/)
})

test("beating: only a higher card of the suit or a trump, and the round goes on", () => {
    const g = state({ hands: [[c(6, 1), c(9, 2)], [c(7, 1), c(8, 2), c(10, 2), c(6, 0)]], phase: "defend", turn: 1, table: [{ a: c(9, 2), d: -1 }] })
    assert.deepEqual(ids(D.beaters(g, 0)), ids([c(10, 2), c(6, 0)]))
    assert.throws(() => D.apply(g, { t: "beat", id: c(8, 2), i: 0 }), /illegal/)
    assert.throws(() => D.apply(g, { t: "beat", id: c(7, 1), i: 0 }), /illegal/)
    D.apply(g, { t: "beat", id: c(10, 2), i: 0 })
    assert.equal(g.table[0].d, c(10, 2))
    assert.equal(g.phase, "attack", "all beaten: the attackers may add")
    assert.equal(g.turn, 0)
    assert.ok(!g.hands[1].includes(c(10, 2)))
})

test("adding to the table: only ranks that are on it, at most 6, at most as many as the defender holds", () => {
    const g = state({ hands: [[c(9, 1), c(9, 3), c(10, 3), c(6, 3), c(11, 3)], [c(6, 0), c(7, 0), c(8, 0), c(9, 0)]], phase: "attack", turn: 0,
                      table: [{ a: c(9, 2), d: c(10, 2) }] })
    // rank 9 (attack card) and rank 10 (the beating card) are both on the table
    assert.deepEqual(ids(D.adds(g, 0)), ids([c(9, 1), c(9, 3), c(10, 3)]))
    // the defender holds 4 cards: with 3 unbeaten attack cards on the table nothing more can be added once 4 are unbeaten
    g.table = [{ a: c(9, 2), d: -1 }, { a: c(9, 3), d: -1 }, { a: c(9, 1), d: -1 }]
    g.hands[0] = [c(10, 3), c(9, 0)]
    assert.deepEqual(D.adds(g, 0), [c(9, 0)])
    g.table.push({ a: c(10, 1), d: -1 })
    assert.deepEqual(ids(D.adds(g, 0)), [], "4 unbeaten cards against 4 cards in hand")
    g.hands[1].push(c(14, 2))
    assert.deepEqual(ids(D.adds(g, 0)), ids([c(10, 3), c(9, 0)]), "one more card in the defender's hand makes room")
    // six attack cards is the limit
    g.hands = [[c(14, 2)], new Array(9).fill(0).map((_, i) => c(6 + i, 1))]
    g.table = new Array(5).fill(0).map(() => ({ a: c(14, 1), d: c(6, 0) }))
    assert.deepEqual(D.adds(g, 0), [c(14, 2)])
    g.table.push({ a: c(14, 3), d: c(7, 0) })
    assert.deepEqual(D.adds(g, 0), [])
})

test("the defender takes: attackers may add more, then the defender picks everything up", () => {
    const g = state({ opp: 2, hands: [[c(9, 1), c(9, 3), c(12, 3)], [c(6, 1), c(7, 1), c(8, 1), c(10, 1)], [c(9, 0), c(13, 1)]],
                      stock: [c(14, 0), c(6, 3), c(14, 1), c(13, 2), c(12, 2)], phase: "defend", turn: 1, table: [{ a: c(9, 2), d: -1 }] })
    D.apply(g, { t: "take" })
    assert.equal(g.phase, "pickup")
    assert.equal(g.turn, 0, "the attacker may add first")
    D.apply(g, { t: "add", p: 0, id: c(9, 1) })
    assert.equal(g.phase, "pickup", "the defender gave up, so nothing is answered")
    assert.equal(g.turn, 0)
    assert.equal(g.hands[1].length, 4, "nothing is picked up before everybody is done")
    D.apply(g, { t: "pass", p: 0 })
    assert.equal(g.turn, 2)
    D.apply(g, { t: "add", p: 2, id: c(9, 0) })      // a trump of the right rank; player 2 has nothing more to add, so the round is over
    assert.equal(g.phase, "lead")
    assert.equal(g.att, 2, "the player after the defender attacks")
    assert.equal(g.def, 0)
    assert.deepEqual(ids(g.hands[1]), ids([c(6, 1), c(7, 1), c(8, 1), c(10, 1), c(9, 2), c(9, 1), c(9, 0)]))
    assert.deepEqual(ids(g.known[1]), ids([c(9, 2), c(9, 1), c(9, 0)]), "everybody saw what was taken")
    // refilled to 6, attackers first: player 0 took 4 from the top, player 2 got the last card (the trump card)
    assert.deepEqual(ids(g.hands[0]), ids([c(9, 3), c(12, 3), c(12, 2), c(13, 2), c(14, 1), c(6, 3)]))
    assert.deepEqual(g.hands[2], [c(13, 1), c(14, 0)], "the new card goes to the end of the hand")
    assert.deepEqual(g.known[2], [c(14, 0)], "whoever draws the trump card shows it")
    assert.equal(g.stock.length, 0)
})

test("a successful defence: cards are discarded, the defender attacks next, attackers refill before the defender", () => {
    const g = state({ hands: [[c(7, 1)], [c(10, 2), c(8, 1)]], stock: [c(14, 0), c(12, 3), c(13, 3), c(11, 3)], phase: "defend", turn: 1, table: [{ a: c(9, 2), d: -1 }] })
    D.apply(g, { t: "beat", id: c(10, 2), i: 0 })
    assert.equal(g.phase, "attack")
    D.apply(g, { t: "pass", p: 0 })
    assert.equal(g.phase, "lead")
    assert.deepEqual(ids(g.out), ids([c(9, 2), c(10, 2)]))
    assert.equal(g.att, 1)
    assert.equal(g.def, 0)
    assert.deepEqual(ids(g.hands[0]), ids([c(7, 1), c(11, 3), c(13, 3), c(12, 3), c(14, 0)]), "the attacker drew all four cards")
    assert.deepEqual(g.hands[1], [c(8, 1)])
    assert.deepEqual(g.known[0], [c(14, 0)])
})

test("an attacker who still has a matching card may add after a beat, the round only ends when all pass", () => {
    const g = state({ opp: 2, hands: [[c(9, 1), c(13, 1)], [c(10, 2), c(6, 0), c(14, 2), c(7, 0)], [c(10, 1), c(6, 1)]], phase: "defend", turn: 1, table: [{ a: c(9, 2), d: -1 }] })
    D.apply(g, { t: "beat", id: c(10, 2), i: 0 })
    assert.equal(g.turn, 0)
    D.apply(g, { t: "add", p: 0, id: c(9, 1) })
    assert.equal(g.phase, "defend")
    assert.equal(g.turn, 1)
    D.apply(g, { t: "beat", id: c(6, 0), i: 1 })      // a trump
    assert.equal(g.phase, "attack")
    assert.equal(g.turn, 0, "the attacker is asked again, since the table changed")
    D.apply(g, { t: "pass", p: 0 })
    assert.equal(g.turn, 2)
    assert.deepEqual(ids(D.adds(g, 2)), ids([c(10, 1), c(6, 1)]), "ranks of the beating cards count too")
    D.apply(g, { t: "pass", p: 2 })
    assert.equal(g.phase, "lead")
    assert.equal(g.out.length, 4)
})

test("a defender with no cards left cannot attack: the next player with cards leads", () => {
    const g = state({ opp: 2, hands: [[c(7, 1), c(8, 1)], [c(10, 2)], [c(6, 2), c(6, 1)]], phase: "defend", turn: 1, table: [{ a: c(9, 2), d: -1 }] })
    D.apply(g, { t: "beat", id: c(10, 2), i: 0 })
    D.apply(g, { t: "pass", p: 0 })       // player 2 has nothing to add and is skipped
    assert.equal(g.phase, "lead")
    assert.equal(g.hands[1].length, 0)
    assert.equal(g.att, 2)
    assert.equal(g.def, 0)
})

test("a player with nothing to add is skipped for you only with auto-end", () => {
    const mk = () => state({ hands: [[c(7, 1)], [c(10, 2), c(8, 1)]], phase: "defend", turn: 1, table: [{ a: c(9, 2), d: -1 }] })
    const a = mk(); D.apply(a, { t: "beat", id: c(10, 2), i: 0 }, false)
    assert.equal(a.phase, "attack", "you must press end yourself")
    const b = mk(); D.apply(b, { t: "beat", id: c(10, 2), i: 0 }, true)
    assert.equal(b.phase, "lead", "auto-end passes for you")
})

test("the durak is the last player holding cards", () => {
    const g = state({ hands: [[c(7, 1)], [c(8, 1), c(9, 1)]], att: 0, def: 1 })
    D.apply(g, { t: "add", p: 0, id: c(7, 1) }, true)
    D.apply(g, { t: "take" }, true)
    assert.equal(g.phase, "over")
    assert.equal(g.loser, 1)
    assert.equal(g.hands[1].length, 3)
})

test("nobody is the durak when the last cards go together", () => {
    const g = state({ hands: [[c(7, 1)], [c(10, 1)]], att: 0, def: 1 })
    D.apply(g, { t: "add", p: 0, id: c(7, 1) }, true)
    D.apply(g, { t: "beat", id: c(10, 1), i: 0 }, true)
    assert.equal(g.phase, "over")
    assert.equal(g.loser, -1)
})

test("the game goes on while the stock is not empty, even if a hand is empty during the round", () => {
    const g = state({ hands: [[c(7, 1)], [c(10, 1), c(8, 2)]], stock: [c(14, 0), c(6, 3), c(7, 3), c(8, 3)], att: 0, def: 1 })
    D.apply(g, { t: "add", p: 0, id: c(7, 1) }, true)
    D.apply(g, { t: "beat", id: c(10, 1), i: 0 }, true)
    assert.equal(g.phase, "lead")
    assert.equal(g.att, 1)
    assert.equal(g.hands[0].length, 4)
})

test("perevodnoy: a same-rank card passes the attack on, only before anything is beaten", () => {
    const mk = (variant, n2) => state({ opp: 2, variant, hands: [[c(14, 1)], [c(9, 1), c(9, 3), c(12, 1)], new Array(n2).fill(0).map((_, i) => c(6 + i, 3))],
                                       phase: "defend", turn: 1, table: [{ a: c(9, 2), d: -1 }] })
    assert.deepEqual(D.transfers(mk("throw", 3)), [], "not in the throw-in variant")
    const g = mk("transfer", 3)
    assert.deepEqual(ids(D.transfers(g)), ids([c(9, 1), c(9, 3)]))
    assert.throws(() => D.apply(mk("throw", 3), { t: "transfer", id: c(9, 1) }), /illegal/)
    assert.throws(() => D.apply(g, { t: "transfer", id: c(12, 1) }), /illegal/, "a different rank")
    assert.deepEqual(D.transfers(mk("transfer", 1)), [], "the next player must hold at least as many cards as attack cards after the move")
    D.apply(g, { t: "transfer", id: c(9, 1) })
    assert.equal(g.att, 1, "the player who passed it on is now the attacker")
    assert.equal(g.def, 2)
    assert.equal(g.turn, 2)
    assert.equal(g.phase, "defend")
    assert.deepEqual(g.table.map((x) => x.a), [c(9, 2), c(9, 1)])
    assert.deepEqual(g.table.map((x) => x.d), [-1, -1])
    // once a card has been beaten there is no more passing on
    const h = mk("transfer", 3)
    h.table.push({ a: c(9, 0), d: -1 }); h.hands[1].push(c(10, 0))
    D.apply(h, { t: "beat", id: c(10, 0), i: 1 })
    assert.deepEqual(D.transfers(h), [])
})

test("perevodnoy with two players: the attacker becomes the defender", () => {
    const g = state({ variant: "transfer", hands: [[c(7, 1), c(8, 1), c(9, 1)], [c(9, 0), c(12, 3)]], att: 0, def: 1 })
    D.apply(g, { t: "add", p: 0, id: c(9, 1) }, true)
    D.apply(g, { t: "transfer", id: c(9, 0) }, true)
    assert.equal(g.att, 1)
    assert.equal(g.def, 0)
    assert.equal(g.turn, 0)
})

test("canBeatAll: needs a different card for every attack card", () => {
    const g = state({ hands: [[], [c(10, 2), c(6, 0)]], phase: "defend", turn: 1, table: [{ a: c(9, 2), d: -1 }, { a: c(8, 2), d: -1 }] })
    assert.equal(D.canBeatAll(g), true)
    g.table.push({ a: c(7, 1), d: -1 })
    g.hands[1].push(c(14, 3)); g.hands[1].pop()
    assert.equal(D.canBeatAll(g), false, "two cards for three attack cards")
})

test("the AI never plays an illegal action and every game ends (all levels, both variants, 2-4 players)", () => {
    for (let seed = 1; seed <= 90; seed++) {
        const opp = 1 + (seed % 3), variant = seed % 2 ? "throw" : "transfer"
        const rng = lcg(seed * 5)
        const g = D.newGame({ opp, variant }, rng)
        let steps = 0
        while (g.phase !== "over") {
            const level = (seed + g.turn) % 3
            const a = D.aiAction(g, level, rng, { rounds: 2, ms: 1e9 })
            D.apply(g, a, seed % 4 !== 0)
            const all = g.hands.flat().concat(g.stock, g.out, g.table.flatMap((x) => (x.d >= 0 ? [x.a, x.d] : [x.a])))
            assert.equal(new Set(all).size, 36, "cards are never lost or doubled")
            assert.equal(all.length, 36)
            assert.ok(++steps < 3000, "game does not end (seed " + seed + ")")
        }
        assert.ok(g.loser === -1 || g.hands[g.loser].length > 0)
        g.hands.forEach((h, q) => { if (q !== g.loser) assert.equal(h.length, 0) })
    }
})

test("a saved game state stays valid through a whole game", () => {
    const rng = lcg(77)
    const g = D.newGame({ opp: 2, variant: "transfer" }, rng)
    let n = 0
    while (g.phase !== "over") {
        assert.ok(D.valid(JSON.parse(JSON.stringify(g))), "invalid state after " + n + " steps")
        D.apply(g, D.aiAction(g, 1, rng), false)
        if (g.turn === 0 && g.phase !== "over" && ["attack", "pickup"].includes(g.phase) && !D.adds(g, 0).length) D.apply(g, { t: "pass", p: 0 })
        assert.ok(++n < 3000)
    }
})

test("hard (searching the hidden cards) beats normal", () => {
    let hard = 0, normal = 0, N = 100
    for (let s = 1; s <= N; s++) {
        const rng = lcg(s * 13), g = D.newGame({ opp: 1, variant: "throw" }, rng), seat = s % 2
        while (g.phase !== "over") D.apply(g, D.aiAction(g, g.turn === seat ? 2 : 1, rng, { rounds: 8, ms: 1e9 }), true)
        if (g.loser === seat) hard++; else if (g.loser >= 0) normal++
    }
    assert.ok(normal - hard > N * 0.15, "hard was durak " + hard + " times, normal " + normal)
})

test("normal and hard beat easy", () => {
    for (const level of [1, 2]) {
        let me = 0, easy = 0, N = 60
        for (let s = 1; s <= N; s++) {
            const rng = lcg(s * 3), g = D.newGame({ opp: 1, variant: "throw" }, rng), seat = s % 2
            while (g.phase !== "over") D.apply(g, D.aiAction(g, g.turn === seat ? level : 0, rng, { rounds: 4, ms: 1e9 }), true)
            if (g.loser === seat) me++; else if (g.loser >= 0) easy++
        }
        assert.ok(easy > me * 3, "level " + level + " lost " + me + " of " + N + ", easy " + easy)
    }
})

test("the hint is a legal action for the current state", () => {
    for (let seed = 1; seed <= 30; seed++) {
        const rng = lcg(seed), g = D.newGame({ opp: 1 + seed % 2, variant: seed % 3 ? "throw" : "transfer" }, rng)
        for (let n = 0; n < 40 && g.phase !== "over"; n++) {
            const h = D.hint(g)
            assert.ok(["lead", "add", "pass", "beat", "trump", "take", "transfer"].includes(h.why))
            const probe = D.clone(g)
            D.apply(probe, h.act, true)        // throws when the hinted action is illegal
            D.apply(g, D.aiAction(g, 1, rng), true)
        }
    }
})

test("valid accepts real games and rejects junk", () => {
    const g = D.newGame({ opp: 2, variant: "throw" }, lcg(5))
    assert.ok(D.valid(g))
    const bad = (f) => { const x = D.clone(g); f(x); return D.valid(x) }
    assert.equal(D.valid(null), false)
    assert.equal(D.valid({}), false)
    assert.equal(bad((x) => { x.hands[0][0] = x.hands[1][0] }), false, "a card twice")
    assert.equal(bad((x) => { x.hands[0].pop() }), false, "a card missing")
    assert.equal(bad((x) => { x.hands[0][0] = 40 }), false)
    assert.equal(bad((x) => { x.cfg.opp = 7 }), false)
    assert.equal(bad((x) => { x.cfg.variant = "x" }), false)
    assert.equal(bad((x) => { x.phase = "defend" }), false, "defending with nothing on the table")
    assert.equal(bad((x) => { x.def = x.att }), false)
    assert.equal(bad((x) => { x.trump = (x.trump + 1) % 4 }), false, "the trump is the suit of the bottom card")
    assert.equal(bad((x) => { x.turn = 9 }), false)
    assert.equal(bad((x) => { x.stock = "no" }), false)
    assert.equal(GS.parse("{oops", D.valid), null)
    assert.equal(GS.parse(JSON.stringify(g), D.valid) !== null, true)
    assert.equal(GS.parse(JSON.stringify({ cfg: 1 }), D.valid), null)
})

test("autoEnd off: a player who is already out is never asked to add cards", () => {
    const g = state({ opp: 2, hands: [[], [c(7, 1)], [c(10, 2), c(6, 1)]], att: 1, def: 2, phase: "defend", turn: 2, table: [{ a: c(9, 2), d: -1 }] })
    D.apply(g, { t: "beat", id: c(10, 2), i: 0 }, false)
    assert.equal(g.phase, "lead", "the round ended; player 0 had no cards to add")
    assert.equal(g.table.length, 0)
})

test("valid checks the known cards", () => {
    const g = D.newGame({ opp: 2, variant: "throw" }, lcg(5))
    const bad = (f) => { const x = D.clone(g); f(x); return D.valid(x) }
    assert.equal(bad((x) => { delete x.known }), false)
    assert.equal(bad((x) => { x.known = [[], []] }), false)
    assert.equal(bad((x) => { x.known[0] = "no" }), false)
    assert.equal(bad((x) => { x.known[0] = [x.hands[1][0]] }), false, "a card from another hand")
    assert.equal(bad((x) => { x.known[0] = [x.hands[0][0], x.hands[0][0]] }), false)
    assert.equal(bad((x) => { x.known[0] = [x.hands[0][0]] }), true)
})
