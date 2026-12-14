const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const K = load("Klaverjas")

// s: 0 spades, 1 hearts, 2 diamonds, 3 clubs; r: 1 ace, 7..10, 11 J, 12 Q, 13 K. Hearts are trump unless a test says otherwise.
const c = (r, s) => ({ r, s })
const T = 1
const tr = (...x) => x.map(([p, r, s]) => ({ p, c: c(r, s) }))
const cardsOf = (...x) => x.map(([r, s]) => c(r, s))
const same = (a, b) => a.length === b.length && a.every((x) => b.some((y) => K.same(x, y)))
// seeded random numbers so a failure can be replayed
function lcg(seed) { let s = seed >>> 0; return () => ((s = (Math.imul(s, 1664525) + 1013904223) >>> 0) / 4294967296) }

test("deck: 32 unique cards, 7 to ace, worth 152 points before the last trick", () => {
    const d = K.deck()
    assert.equal(d.length, 32)
    assert.equal(new Set(d.map(K.id)).size, 32)
    assert.ok(d.every((x) => x.r === 1 || (x.r >= 7 && x.r <= 13)))
    for (let t = 0; t < 4; t++) assert.equal(d.reduce((a, x) => a + K.points(x, t), 0), 152)
    assert.equal(K.ALL_POINTS, 152 + K.LAST_TRICK)
})

test("deal: 8 cards each, the turned card is the dealer's last", () => {
    const d = K.deal(2)
    assert.ok(d.hands.every((h) => h.length === 8))
    assert.equal(new Set(d.hands.flat().map(K.id)).size, 32)
    assert.deepEqual(d.turned, d.hands[2][7])
})

test("card points: trump J 20, 9 14, A 11, 10 10, K 4, Q 3; plain A 11, 10 10, K 4, Q 3, J 2", () => {
    assert.deepEqual([11, 9, 1, 10, 13, 12, 8, 7].map((r) => K.points(c(r, T), T)), [20, 14, 11, 10, 4, 3, 0, 0])
    assert.deepEqual([1, 10, 13, 12, 11, 9, 8, 7].map((r) => K.points(c(r, 0), T)), [11, 10, 4, 3, 2, 0, 0, 0])
})

test("card order: trump J > 9 > A > 10 > K > Q > 8 > 7, plain A > 10 > K > Q > J > 9", () => {
    const order = (suit, ranks) => ranks.map((r) => K.power(c(r, suit), T))
    const strictlyDown = (a) => a.every((v, i) => i === 0 || a[i - 1] > v)
    assert.ok(strictlyDown(order(T, [11, 9, 1, 10, 13, 12, 8, 7])))
    assert.ok(strictlyDown(order(0, [1, 10, 13, 12, 11, 9, 8, 7])))
})

test("trick winner: highest of the led suit, any trump beats it, highest trump wins", () => {
    assert.equal(K.trickWinner(tr([0, 10, 0], [1, 1, 0], [2, 13, 0], [3, 7, 0]), T), 1)
    assert.equal(K.trickWinner(tr([0, 1, 0], [1, 1, 2], [2, 7, 1], [3, 1, 3]), T), 2, "a low trump beats an ace")
    assert.equal(K.trickWinner(tr([0, 1, 0], [1, 7, 1], [2, 9, 1], [3, 11, 1]), T), 3, "J of trump beats 9")
    assert.equal(K.trickWinner(tr([0, 8, 0], [1, 1, 2], [2, 1, 3], [3, 1, 1]), T), 3)
    assert.equal(K.trickWinner(tr([2, 7, 0], [3, 9, 0], [0, 10, 0], [1, 8, 0]), T), 0, "seats wrap around; 10 beats 9")
})

test("legal: the leader may play anything", () => {
    const h = cardsOf([1, 0], [7, 1], [9, 2])
    assert.equal(K.legalPlays(h, [], T, "rotterdam").length, 3)
})

test("legal: you must follow suit, with no duty to go higher", () => {
    const h = cardsOf([7, 0], [10, 0], [1, 2], [9, 1])
    for (const v of ["rotterdam", "amsterdam"])
        assert.ok(same(K.legalPlays(h, tr([0, 13, 0]), T, v), cardsOf([7, 0], [10, 0])))
})

test("legal: trump led, you must go higher when you can", () => {
    const h = cardsOf([7, T], [9, T], [12, T], [1, 0])
    assert.ok(same(K.legalPlays(h, tr([0, 10, T]), T, "rotterdam"), cardsOf([9, T])), "only the 9 beats the 10 (order J 9 A 10 K Q)")
    assert.ok(same(K.legalPlays(h, tr([0, 11, T]), T, "rotterdam"), cardsOf([7, T], [9, T], [12, T])), "cannot beat the J: any trump")
    assert.ok(same(K.legalPlays(cardsOf([1, 0], [8, 2]), tr([0, 11, T]), T, "rotterdam"), cardsOf([1, 0], [8, 2])), "no trump: free")
})

test("legal (Rotterdam): when you can't follow you must trump, even if your partner is winning", () => {
    const h = cardsOf([7, T], [12, T], [1, 2], [8, 3])
    // seat 2's partner (seat 0) leads an ace of spades and is winning
    assert.ok(same(K.legalPlays(h, tr([0, 1, 0], [1, 8, 0]), T, "rotterdam"), cardsOf([7, T], [12, T])))
})

test("legal (Amsterdam): no need to trump when your partner is winning, but when an opponent is you must", () => {
    const h = cardsOf([7, T], [12, T], [1, 2], [8, 3])
    const partnerWinning = tr([0, 1, 0], [1, 8, 0])
    assert.equal(K.legalPlays(h, partnerWinning, T, "amsterdam").length, 4)
    const opponentWinning = tr([1, 1, 0])      // seat 1 leads, seat 2 plays next; seat 1 is an opponent
    assert.ok(same(K.legalPlays(h, opponentWinning, T, "amsterdam"), cardsOf([7, T], [12, T])))
})

test("legal: you must overtrump when an opponent has trumped (Rotterdam and Amsterdam)", () => {
    const h = cardsOf([7, T], [9, T], [10, T], [1, 2])
    // seat 3 leads spades, seat 0 trumped with the king, seat 1 (an opponent of seat 0... partner of 3) to play
    const t = tr([3, 8, 0], [0, 13, T])
    for (const v of ["rotterdam", "amsterdam"])
        assert.ok(same(K.legalPlays(h, t, T, v), cardsOf([9, T], [10, T])), v)
})

test("legal: when you can't overtrump you play another suit rather than undertrump", () => {
    const h = cardsOf([7, T], [8, T], [1, 2], [9, 3])
    const t = tr([3, 8, 0], [0, 11, T])
    assert.ok(same(K.legalPlays(h, t, T, "rotterdam"), cardsOf([1, 2], [9, 3])))
    const onlyTrumps = cardsOf([7, T], [8, T])
    assert.ok(same(K.legalPlays(onlyTrumps, t, T, "rotterdam"), onlyTrumps), "with only trumps you must undertrump")
})

test("legal (Amsterdam): partner winning with a trump, you may discard instead of overtrumping", () => {
    const h = cardsOf([9, T], [1, 2])
    const t = tr([3, 8, 0], [0, 7, T], [1, 9, 0])    // seat 0 trumped with the 7, seat 1 followed; seat 2's partner is 0
    assert.equal(K.legalPlays(h, t, T, "amsterdam").length, 2)
    assert.ok(same(K.legalPlays(h, t, T, "rotterdam"), cardsOf([9, T])), "Rotterdam: overtrump your partner")
})

test("legal: trump led and your partner is winning - Amsterdam needs no overtrump but you must still follow", () => {
    const h = cardsOf([13, T], [12, T], [1, 0])
    const t = tr([0, 10, T], [1, 7, T])               // seat 0 (my partner as seat 2) leads the 10 and wins
    assert.ok(same(K.legalPlays(h, t, T, "amsterdam"), cardsOf([13, T], [12, T])))
    assert.ok(same(K.legalPlays(h, t, T, "rotterdam"), cardsOf([13, T], [12, T])), "nothing beats the 10 in this hand anyway")
    const strong = cardsOf([11, T], [7, T])
    assert.ok(same(K.legalPlays(strong, t, T, "rotterdam"), cardsOf([11, T])))
    assert.ok(same(K.legalPlays(strong, t, T, "amsterdam"), cardsOf([11, T])), "Amsterdam: trump led, you must overtrump even your partner")
})

test("legal (Amsterdam): can't follow, partner winning with a trump - no undertrumping unless only lower trumps are left", () => {
    const t = tr([3, 8, 0], [0, 9, T], [1, 9, 0])        // seat 0 trumped with the 9, seat 2 (partner) to play
    assert.ok(same(K.legalPlays(cardsOf([7, T], [1, 2], [8, 3]), t, T, "amsterdam"), cardsOf([1, 2], [8, 3])))
    assert.ok(same(K.legalPlays(cardsOf([7, T], [11, T], [1, 2]), t, T, "amsterdam"), cardsOf([11, T], [1, 2])))
    const only = cardsOf([7, T], [8, T])
    assert.ok(same(K.legalPlays(only, t, T, "amsterdam"), only))
})

test("roem: sequences of three (20) and four (50) in the order A K Q J 10 9 8 7", () => {
    assert.equal(K.roemOf(cardsOf([7, 0], [8, 0], [9, 0], [1, 2]), T).total, 20)
    assert.equal(K.roemOf(cardsOf([1, 0], [13, 0], [12, 0], [7, 2]), T).total, 20)
    assert.equal(K.roemOf(cardsOf([11, 0], [10, 0], [9, 0], [8, 0]), T).total, 50)
    assert.equal(K.roemOf(cardsOf([1, 0], [13, 0], [12, 0], [11, 0]), T).total, 50)
    assert.equal(K.roemOf(cardsOf([1, 0], [13, 0], [11, 0], [10, 0]), T).total, 0, "no sequence: Q is missing")
    assert.equal(K.roemOf(cardsOf([1, 0], [7, 0], [8, 0], [9, 0]), T).total, 20, "ace is not next to 7")
    assert.equal(K.roemOf(cardsOf([13, 0], [12, 1], [11, 2], [10, 3]), T).total, 0, "different suits")
})

test("roem: stuk (king and queen of trump) is 20 and adds to a sequence", () => {
    assert.equal(K.roemOf(cardsOf([13, T], [12, T], [7, 0], [8, 2]), T).total, 20)
    assert.equal(K.roemOf(cardsOf([13, 0], [12, 0], [7, 2], [8, 3]), T).total, 0, "king and queen of a plain suit")
    assert.equal(K.roemOf(cardsOf([13, T], [12, T], [11, T], [7, 0]), T).total, 40, "Q K J of trump: 20 + 20")
    assert.equal(K.roemOf(cardsOf([13, T], [12, T], [11, T], [1, T]), T).total, 70, "A K Q J of trump: 50 + 20")
})

test("roem: four of a kind is 100, four jacks 200, low fours count nothing", () => {
    assert.equal(K.roemOf(cardsOf([13, 0], [13, 1], [13, 2], [13, 3]), T).total, 100)
    assert.equal(K.roemOf(cardsOf([1, 0], [1, 1], [1, 2], [1, 3]), T).total, 100)
    assert.equal(K.roemOf(cardsOf([10, 0], [10, 1], [10, 2], [10, 3]), T).total, 100)
    assert.equal(K.roemOf(cardsOf([11, 0], [11, 1], [11, 2], [11, 3]), T).total, 200)
    for (const r of [7, 8, 9]) assert.equal(K.roemOf(cardsOf([r, 0], [r, 1], [r, 2], [r, 3]), T).total, 0)
})

test("score: the playing team needs more than the other team, the 162 points include the last trick", () => {
    const ok = K.scoreDeal(0, [90, 72], [20, 0], [5, 3])
    assert.deepEqual(ok.score, [110, 72]); assert.equal(ok.nat, false)
    const tie = K.scoreDeal(0, [81, 81], [0, 0], [4, 4])
    assert.equal(tie.nat, true, "exactly half is nat")
    assert.deepEqual(tie.score, [0, 162])
    const natT1 = K.scoreDeal(1, [100, 62], [0, 0], [5, 3])
    assert.deepEqual(natT1.score, [162, 0].map((v, i) => i === 0 ? 162 : v), "team 1 plays with 62: nat, team 0 gets everything")
})

test("score: roem of both teams is added before deciding, and goes to the opponents on nat", () => {
    const r = K.scoreDeal(0, [82, 80], [0, 40], [4, 4])
    assert.equal(r.nat, true, "82 against 80 + 40")
    assert.deepEqual(r.score, [0, 162 + 40])
})

test("score: pit (all eight tricks) is worth 100 extra, also for the defenders who then make the playing team nat", () => {
    const pit = K.scoreDeal(0, [162, 0], [20, 0], [8, 0])
    assert.equal(pit.pit, 0); assert.deepEqual(pit.score, [282, 0])
    const defPit = K.scoreDeal(0, [0, 162], [0, 20], [0, 8])
    assert.equal(defPit.pit, 1); assert.equal(defPit.nat, true); assert.deepEqual(defPit.score, [0, 282])
})

function freshState(variant, trump, playTeam, dealer) {
    const d = K.deal(dealer || 0)
    const st = K.newState(d.hands, dealer || 0, variant)
    st.trump = trump; st.playTeam = playTeam
    return st
}

test("a deal: the player left of the dealer leads; trick winner leads next and takes the points", () => {
    const st = freshState("rotterdam", T, 0, 3)
    assert.equal(st.turn, 0)
    st.hands = [cardsOf([1, 0], [7, 2]), cardsOf([7, 0], [8, 2]), cardsOf([10, 0], [9, 2]), cardsOf([8, 0], [10, 2])]
    st.count = 0
    assert.equal(K.playCard(st, c(1, 0)), false)
    assert.equal(st.turn, 1)
    K.playCard(st, c(7, 0)); K.playCard(st, c(10, 0))
    assert.equal(K.playCard(st, c(8, 0)), true)
    const rec = K.resolveTrick(st)
    assert.equal(rec.winner, 0)
    assert.equal(rec.pts, 11 + 0 + 10 + 0)
    assert.equal(st.turn, 0); assert.deepEqual(st.pts, [21, 0]); assert.deepEqual(st.nTricks, [1, 0]); assert.equal(st.count, 1)
})

test("a deal: the last trick is worth 10 and a forgotten roem claim is lost", () => {
    const st = freshState("rotterdam", T, 0)
    st.hands = [cardsOf([7, 0]), cardsOf([8, 0]), cardsOf([9, 0]), cardsOf([13, 2])]
    st.count = 7; st.nTricks = [4, 3]; st.turn = 0
    K.playCard(st, c(7, 0)); K.playCard(st, c(8, 0)); K.playCard(st, c(9, 0)); K.playCard(st, c(13, 2))
    const rec = K.resolveTrick(st, false)
    assert.equal(rec.winner, 2)
    assert.equal(rec.pts, 4 + K.LAST_TRICK)
    assert.equal(rec.avail, 20, "7 8 9 of spades is a sequence")
    assert.equal(rec.roem, 0, "not claimed")
    assert.deepEqual(st.roem, [0, 0])
    assert.equal(st.count, 8)
})

test("a full game of random legal cards: 162 points always handed out, 8 tricks", () => {
    for (let g = 0; g < 200; g++) {
        const st = freshState(g % 2 ? "amsterdam" : "rotterdam", g % 4, g % 2, g % 4)
        while (st.count < 8) {
            const lg = K.legal(st)
            assert.ok(lg.length >= 1)
            if (K.playCard(st, lg[Math.floor(Math.random() * lg.length)])) K.resolveTrick(st)
        }
        assert.equal(st.pts[0] + st.pts[1], K.ALL_POINTS)
        assert.equal(st.nTricks[0] + st.nTricks[1], 8)
        const r = K.result(st)
        assert.equal(r.score[0] + r.score[1] >= (r.nat ? 162 : 0), true)
    }
})

test("bidding values: a strong trump hand is wanted, a weak one is not", () => {
    const strong = cardsOf([11, T], [9, T], [1, T], [7, T], [1, 0], [8, 2], [9, 3], [7, 3])
    const weak = cardsOf([7, T], [8, 0], [9, 0], [7, 2], [8, 2], [7, 3], [9, 3], [10, 3])
    for (const lvl of ["normal", "hard"]) {
        assert.equal(K.wantsToPlay(strong, T, lvl), true)
        assert.equal(K.wantsToPlay(weak, T, lvl), false)
    }
    assert.equal(K.chooseSuit(strong, "normal"), T)
    assert.ok(K.suitValue(cardsOf([13, T], [12, T], [7, 0]), T) > K.suitValue(cardsOf([13, T], [12, 2], [7, 0]), T), "stuk bonus")
})

test("normal play: wins with the cheapest winning card", () => {
    const st = freshState("rotterdam", T, 0)
    st.hands = [cardsOf([7, 2]), cardsOf([1, 0], [10, 0], [7, 3]), cardsOf([8, 2]), cardsOf([9, 2])]
    st.trick = tr([0, 13, 0]); st.turn = 1
    assert.deepEqual(K.heuristic(st).c, c(10, 0), "the 10 already beats the king; keep the ace")
})

test("normal play: gives up a low card when it can't win, smears a ten onto its partner's master card", () => {
    // seat 1 (an opponent) leads the ace of spades; seat 2 can't beat it and dumps the 7
    const lost = freshState("rotterdam", T, 0)
    lost.hands = [cardsOf([7, 2]), cardsOf([8, 2]), cardsOf([10, 0], [7, 0]), cardsOf([9, 2])]
    lost.trick = tr([1, 1, 0]); lost.turn = 2
    assert.deepEqual(K.heuristic(lost).c, c(7, 0))
    // seat 1 leads the ace of spades, seat 2 plays low, seat 3 (partner of seat 1) is last: the 10 is safe
    const smear = freshState("rotterdam", T, 0)
    smear.hands = [cardsOf([7, 2]), cardsOf([8, 2]), cardsOf([9, 2]), cardsOf([10, 0], [7, 0])]
    smear.trick = tr([1, 1, 0], [2, 8, 3]); smear.turn = 3
    assert.deepEqual(K.heuristic(smear).c, c(10, 0))
    assert.equal(K.heuristic(smear).why, "smear")
})

test("normal play: leads the jack of trump when the team plays", () => {
    const st = freshState("rotterdam", T, 0)
    st.turn = 0
    st.hands[0] = cardsOf([11, T], [7, T], [1, 0], [8, 2])
    assert.deepEqual(K.heuristic(st).c, c(11, T))
    st.hands[0] = cardsOf([9, T], [7, T], [8, 0], [8, 2])
    assert.notDeepEqual(K.heuristic(st).c, c(9, T), "the 9 is not master while the jack is out")
})

test("the computer never plays an illegal card (all levels, both variants, many random games)", () => {
    const levels = ["easy", "normal", "hard"]
    for (let g = 0; g < 90; g++) {
        const rng = lcg(g + 1)
        const level = levels[g % 3], variant = g % 2 ? "amsterdam" : "rotterdam"
        const st = K.newState(K.deal(g % 4, rng).hands, g % 4, variant)
        st.trump = g % 4; st.playTeam = g % 2
        while (st.count < 8) {
            const lg = K.legal(st)
            const pick = K.choosePlay(st, level, { rng, samples: 3, ms: 50 })
            assert.ok(lg.some((x) => K.same(x, pick)), `${level} ${variant} game ${g}: ${JSON.stringify(pick)} not in ${JSON.stringify(lg)}`)
            if (K.playCard(st, pick)) K.resolveTrick(st)
        }
    }
})

test("hard play does not read the other players' cards", () => {
    const rng = lcg(7)
    const st = K.newState(K.deal(0, rng).hands, 0, "rotterdam")
    st.trump = 0; st.playTeam = 0
    const before = K.choosePlay(st, "hard", { rng: lcg(3), samples: 6, ms: 500 })
    // shuffle everything the others hold: the view of seat 1 is unchanged, so the choice with the same seed must be too
    const alt = K.newState(st.hands.map((h) => h.slice()), 0, "rotterdam")
    alt.trump = 0; alt.playTeam = 0
    const pool = [alt.hands[0], alt.hands[2], alt.hands[3]].flat().reverse()
    alt.hands[0] = pool.slice(0, 8); alt.hands[2] = pool.slice(8, 16); alt.hands[3] = pool.slice(16)
    const st1 = K.newState(st.hands, 0, "rotterdam"); st1.trump = 0; st1.playTeam = 0
    st1.turn = 1; alt.turn = 1
    const a = K.choosePlay(st1, "hard", { rng: lcg(3), samples: 6, ms: 500 })
    const b = K.choosePlay(alt, "hard", { rng: lcg(3), samples: 6, ms: 500 })
    assert.ok(before)
    assert.deepEqual(a, b)
})

test("hard play answers within the time budget", () => {
    const st = K.newState(K.deal(3).hands, 3, "rotterdam")
    st.trump = 2; st.playTeam = 0
    const t0 = Date.now()
    K.choosePlay(st, "hard", { ms: 700 })
    assert.ok(Date.now() - t0 < 1500)
})

test("hard beats easy: the same deals played with the sides swapped", () => {
    let hard = 0, easy = 0
    for (let g = 0; g < 24; g++) for (const hardSeats of [0, 1]) {
        const rng = lcg(100 + g)
        const st = K.newState(K.deal(g % 4, rng).hands, g % 4, "rotterdam")
        st.trump = g % 4; st.playTeam = g % 2
        while (st.count < 8) {
            const lvl = st.turn % 2 === hardSeats ? "hard" : "easy"
            if (K.playCard(st, K.choosePlay(st, lvl, { rng, samples: 8, ms: 200 }))) K.resolveTrick(st)
        }
        const r = K.result(st)
        hard += r.score[hardSeats]; easy += r.score[1 - hardSeats]
    }
    assert.ok(hard > easy, `hard ${hard} easy ${easy}`)
})

// ---- saving ----
function savedGame() {
    const rng = lcg(5)
    const d = K.deal(1, rng), st = K.newState(d.hands, 1, "rotterdam")
    st.trump = 2; st.playTeam = 1
    for (let i = 0; i < 9; i++) if (K.playCard(st, K.legal(st)[0])) K.resolveTrick(st)
    return { dealer: 1, stage: "choose", bidSeat: 2, passes: 0, turned: d.turned, gameLen: 16, trumpMode: "verplicht", phase: "play", sheet: [], st: K.dump(st) }
}

test("saved game: a real game in progress validates, survives JSON and keeps playing", () => {
    const g = JSON.parse(JSON.stringify(savedGame()))
    assert.equal(K.validGame(g), true)
    const st = K.restore(g.st)
    assert.equal(st.count, 2)
    assert.equal(st.gone.reduce((a, b) => a + b, 0), 32 - st.hands.flat().length, "played cards are known again")
    while (st.count < 8) if (K.playCard(st, K.legal(st)[0])) K.resolveTrick(st)
    assert.equal(st.pts[0] + st.pts[1], 162)
})

test("saved game: a trick waiting to be collected validates, a half trick does not", () => {
    const g = JSON.parse(JSON.stringify(savedGame()))
    const st = K.restore(g.st)
    while (st.trick.length < 3) K.playCard(st, K.legal(st)[0])
    assert.equal(K.playCard(st, K.legal(st)[0]), true)
    g.st = JSON.parse(JSON.stringify(K.dump(st)))
    g.phase = "collect"
    assert.equal(K.validGame(g), true)
    g.phase = "claim"
    assert.equal(K.validGame(g), true)
    g.phase = "play"
    assert.equal(K.validGame(g), false, "play needs room for the next card")
})

test("saved game: junk is rejected", () => {
    const base = () => JSON.parse(JSON.stringify(savedGame()))
    assert.equal(K.validGame(null), false)
    assert.equal(K.validGame({}), false)
    const bad = (f) => { const g = base(); f(g); return K.validGame(g) }
    assert.equal(bad((g) => { g.phase = "nope" }), false)
    assert.equal(bad((g) => { g.gameLen = 12 }), false)
    assert.equal(bad((g) => { g.st.hands[0][0] = { r: 5, s: 0 } }), false, "no five in this deck")
    assert.equal(bad((g) => { g.st.hands[0].push(g.st.hands[1][0]) }), false, "a card twice")
    assert.equal(bad((g) => { g.st.hands[0].pop() }), false, "a card missing")
    assert.equal(bad((g) => { g.st.count = 5 }), false, "history does not match")
    assert.equal(bad((g) => { g.st.turn = 4 }), false)
    assert.equal(bad((g) => { g.st.variant = "x" }), false)
    assert.equal(bad((g) => { g.phase = "claim" }), false, "claim needs a full trick")
    assert.equal(bad((g) => { g.phase = "collect" }), false, "collecting needs a full trick")
    assert.equal(bad((g) => { g.phase = "bid" }), false, "bidding needs no trump and no tricks")
    assert.equal(bad((g) => { g.sheet = new Array(16).fill(0) }), false)
    assert.equal(bad((g) => { g.turned = null }), false)
    assert.equal(bad((g) => { g.passes = 9 }), false)
    assert.equal(base() && K.validGame(base()), true)
})
