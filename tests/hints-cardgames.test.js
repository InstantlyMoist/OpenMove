const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const { loadAll } = require("./hints-load.js")
const H = load("HintsCards"), P = load("HintsPoker")
const C = loadAll("Cards"), GR = loadAll("GinRummy")

const card = (r, s) => ({ r, s })                       // s: 0 spades, 1 hearts, 2 diamonds, 3 clubs
const hand = (...a) => a.map(([r, s]) => card(r, s))
const hasPoint = (c) => c.s === 1 || (c.s === 0 && c.r === 12)

// ---------- Hearts ----------
test("Hearts pass: gives away the queen of spades and high hearts, never low safe cards", () => {
    const h = hand([12, 0], [2, 0], [3, 0], [1, 1], [13, 1], [4, 2], [5, 2], [6, 2], [7, 2], [9, 3], [10, 3], [4, 3], [5, 3])
    const r = H.heartsPass(h, "left")
    assert.equal(r.cards.length, 3)
    assert.ok(r.cards.every((c) => h.includes(c)))
    assert.ok(r.cards.some((c) => c.s === 0 && c.r === 12), "Q♠ is passed")
    assert.ok(r.cards.some((c) => c.s === 1 && c.r === 1), "A♥ is passed")
    assert.match(r.reason, /Q♠/)
})
test("Hearts pass: passes ace and king of spades when you have no low spades to protect them", () => {
    const h = hand([1, 0], [13, 0], [2, 0], [3, 1], [4, 2], [5, 2], [6, 2], [7, 2], [8, 3], [9, 3], [10, 3], [4, 3], [5, 3])
    const r = H.heartsPass(h)
    assert.ok(r.cards.some((c) => c.s === 0 && c.r === 1) && r.cards.some((c) => c.s === 0 && c.r === 13))
})
test("Hearts play: ducks under the winning card, with the highest card that still loses", () => {
    const h = hand([9, 0], [3, 0], [13, 0], [5, 1])
    const trick = [{ p: 1, c: card(10, 0) }, { p: 2, c: card(2, 0) }]
    const legal = h.filter((c) => c.s === 0)
    const r = H.heartsPlay(h, legal, trick, { tricksPlayed: 3 })
    assert.equal(r.card.r, 9)
    assert.ok(legal.includes(r.card))
})
test("Hearts play: dumps the queen of spades when void in the led suit", () => {
    const h = hand([12, 0], [5, 1], [8, 2])
    const trick = [{ p: 1, c: card(7, 3) }]
    const r = H.heartsPlay(h, h, trick, { tricksPlayed: 2 })
    assert.equal(r.card.r, 12); assert.equal(r.card.s, 0)
})
test("Hearts play: with no queen, dumps the highest heart when void", () => {
    const h = hand([3, 1], [11, 1], [8, 2])
    const r = H.heartsPlay(h, h, [{ p: 1, c: card(7, 3) }], { tricksPlayed: 2 })
    assert.equal(r.card.r, 11); assert.equal(r.card.s, 1)
})
test("Hearts play: last to play on a point-free trick wins safely with its highest card, not the queen", () => {
    const h = hand([12, 0], [13, 0], [2, 0])
    const trick = [{ p: 0, c: card(5, 0) }, { p: 1, c: card(6, 0) }, { p: 2, c: card(7, 0) }]
    const r = H.heartsPlay(h, h, trick, { tricksPlayed: 4 })
    assert.equal(r.card.r, 13)
})
test("Hearts play: leads a low non-heart and obeys a one-card legal list", () => {
    const h = hand([2, 3], [9, 2], [4, 1], [13, 0])
    const r = H.heartsPlay(h, h, [], { tricksPlayed: 2 })
    assert.equal(r.card.r, 2)
    const only = H.heartsPlay(h, [h[0]], [], { tricksPlayed: 0 })
    assert.equal(only.card, h[0])
})
test("Hearts play: forced to win a trick with points, plays the lowest winning card", () => {
    const h = hand([13, 0], [12, 0], [1, 0], [3, 1])
    const trick = [{ p: 1, c: card(10, 0) }, { p: 2, c: card(5, 1) }]    // 1 point so far, 2 to play after us
    const r = H.heartsPlay(h, h.filter((c) => c.s === 0), trick, { tricksPlayed: 3 })
    assert.ok(r.card.r === 12 || r.card.r === 13)          // Q♠ is the lowest card that beats the 10
})

// ---------- Crazy Eights ----------
test("Crazy Eights: plays a legal non-8 that keeps the longest suit, saves the 8", () => {
    const h = hand([8, 1], [5, 0], [9, 2], [2, 2], [7, 2], [1, 3])
    const r = H.eightsPlay(h, card(5, 2), 2)            // diamonds in force, top is 5♦
    assert.ok(r.card && r.card.r !== 8)
    assert.ok(r.card.s === 2 || r.card.r === 5)
    assert.equal(r.card.s, 2)
})
test("Crazy Eights: no match means draw; only an 8 means call the best suit", () => {
    assert.equal(H.eightsPlay(hand([2, 0], [3, 1]), card(9, 2), 2).draw, true)
    const r = H.eightsPlay(hand([8, 0], [2, 1], [3, 1], [4, 3]), card(9, 2), 2)
    assert.equal(r.card.r, 8); assert.equal(r.suit, 1)
})

// ---------- Gin Rummy ----------
const g = (r, s) => ({ r, s, id: s * 13 + r - 1 })
const ghand = (...a) => a.map(([r, s]) => g(r, s))
test("Gin: with a ready knock it discards the loose card and says to knock", () => {
    // 5-6-7 spades, 9-9-9, 3-3-3 hearts... plus a lone K: knock with 3? build 10 melded + K
    const h = ghand([5, 0], [6, 0], [7, 0], [9, 0], [9, 1], [9, 2], [3, 1], [3, 2], [3, 3], [4, 1], [13, 3])
    const r = H.ginHint(GR, { phase: "discard", hand: h, takenId: -1, stockLeft: 20 })
    assert.equal(r.target, "discard")
    assert.equal(r.cardId, g(13, 3).id)
    assert.equal(r.knock, true)
    assert.match(r.reason, /knock/)
})
test("Gin: discard never picks the card just taken and goes gin when possible", () => {
    const h = ghand([4, 0], [5, 0], [6, 0], [7, 0], [9, 0], [9, 1], [9, 2], [3, 1], [3, 2], [3, 3], [13, 3])
    const r = H.ginHint(GR, { phase: "discard", hand: h, takenId: g(3, 3).id, stockLeft: 20 })
    assert.equal(r.gin, true)
    assert.notEqual(r.cardId, g(3, 3).id)
    const rest = h.filter((c) => c.id !== r.cardId)
    assert.equal(GR.deadwood(rest), 0)
})
test("Gin: takes an upcard that completes a meld, passes one that does not", () => {
    const h = ghand([5, 0], [6, 0], [9, 1], [9, 2], [2, 3], [13, 1], [11, 2], [8, 3], [12, 0], [1, 2])
    const take = H.ginHint(GR, { phase: "draw", hand: h, up: g(7, 0), takenId: -1, stockLeft: 20, stockOnly: false })
    assert.equal(take.target, "up")
    const skip = H.ginHint(GR, { phase: "offer", hand: h, up: g(13, 0), takenId: -1, stockLeft: 20 })
    assert.equal(skip.target, "pass")
    const forced = H.ginHint(GR, { phase: "draw", hand: h, up: g(7, 0), takenId: -1, stockLeft: 20, stockOnly: true })
    assert.equal(forced.target, "stock")
})
test("Gin: with high deadwood it discards the highest loose card and does not knock", () => {
    const h = ghand([1, 0], [13, 1], [11, 2], [8, 3], [9, 0], [5, 1], [3, 2], [2, 3], [12, 0], [6, 2], [10, 3])
    const r = H.ginHint(GR, { phase: "discard", hand: h, takenId: -1, stockLeft: 20 })
    assert.equal(r.knock, false)
    assert.ok(h.some((c) => c.id === r.cardId))
})

// ---------- Blackjack ----------
test("Blackjack basic strategy table", () => {
    const b = (cards, up, dbl = true) => H.blackjack(hand(...cards), card(up, 0), dbl).act
    assert.equal(b([[10, 0], [3, 1]], 6), "stand")            // 13 vs 6
    assert.equal(b([[10, 0], [4, 1]], 10), "hit")             // 14 vs 10
    assert.equal(b([[10, 0], [2, 1]], 4), "stand")            // 12 vs 4
    assert.equal(b([[10, 0], [2, 1]], 3), "hit")              // 12 vs 3
    assert.equal(b([[6, 0], [5, 1]], 6), "double")            // 11 vs 6
    assert.equal(b([[6, 0], [5, 1]], 1), "hit")               // 11 vs ace (dealer stands on soft 17)
    assert.equal(b([[6, 0], [4, 1]], 9), "double")            // 10 vs 9
    assert.equal(b([[6, 0], [4, 1]], 10), "hit")
    assert.equal(b([[5, 0], [4, 1]], 5), "double")            // 9 vs 5
    assert.equal(b([[5, 0], [4, 1]], 2), "hit")
    assert.equal(b([[1, 0], [7, 1]], 6), "double")            // soft 18 vs 6
    assert.equal(b([[1, 0], [7, 1]], 8), "stand")
    assert.equal(b([[1, 0], [7, 1]], 10), "hit")
    assert.equal(b([[1, 0], [6, 1]], 4), "double")            // soft 17 vs 4
    assert.equal(b([[1, 0], [2, 1]], 4), "hit")
    assert.equal(b([[1, 0], [2, 1]], 5), "double")
    assert.equal(b([[1, 0], [9, 1]], 6), "stand")             // soft 20
    assert.equal(b([[10, 0], [7, 1]], 10), "stand")           // 17
    assert.equal(b([[8, 0], [8, 1]], 10), "hit")              // pair of 8s is 16 here: no splitting
    assert.equal(b([[6, 0], [5, 1]], 6, false), "hit")        // cannot double
    assert.equal(b([[1, 0], [7, 1]], 6, false), "stand")      // soft 18 stands when it cannot double
})
test("Blackjack reasons name the dealer card and the total", () => {
    const r = H.blackjack(hand([10, 0], [3, 1]), card(6, 0), true)
    assert.match(r.reason, /Dealer shows 6: stand on 13/)
    assert.match(H.blackjack(hand([10, 0], [6, 1]), card(1, 0), true).reason, /Dealer shows an ace: hit 16/)
    // multi-card hand still handled: 5+4+2 = 11 vs 6 without a double is a hit
    assert.equal(H.blackjack(hand([5, 0], [4, 1], [2, 2]), card(6, 0), false).act, "hit")
})

// ---------- Hold'em ----------
test("Hold'em: a monster raises, trash facing a big bet folds, free check stays free", () => {
    const monster = H.holdem(C, { hole: hand([1, 0], [1, 1]), board: hand([1, 2], [1, 3], [7, 0]), opp: 2, toCall: 40, pot: 100, canRaise: true, sims: 200 })
    assert.equal(monster.act, "raise")
    assert.match(monster.reason, /^Four of a kind\. About \d+% to win: raise\.$/)
    const trash = H.holdem(C, { hole: hand([7, 0], [2, 1]), board: hand([13, 2], [12, 3], [10, 0], [5, 1]), opp: 1, toCall: 300, pot: 200, canRaise: true, sims: 200 })
    assert.equal(trash.act, "fold")
    assert.ok(trash.eq < 0.5)
    const free = H.holdem(C, { hole: hand([7, 0], [2, 1]), board: hand([13, 2], [12, 3], [10, 0], [5, 1]), opp: 1, toCall: 0, pot: 200, canRaise: true, sims: 200 })
    assert.equal(free.act, "check")
})
test("Hold'em: cannot raise when all-in, and the sample count is capped", () => {
    const t = Date.now()
    const r = H.holdem(C, { hole: hand([1, 0], [1, 1]), board: [], opp: 3, toCall: 20, pot: 50, canRaise: false, sims: 99999 })
    assert.ok(r.act === "call" || r.act === "fold")
    assert.ok(Date.now() - t < 2000)
})

// ---------- Video Poker ----------
const hold = (r, h, bet = 5) => r.hold.map((v, i) => v ? h[i] : null).filter(Boolean).map((c) => c.r + "/" + c.s)
test("Video Poker: payout evaluator matches the game's Jacks or Better paytable", () => {
    const pay = (...a) => P.pay(a.map(([r]) => P.rk({ r })), a.map(([, s]) => s))
    assert.equal(pay([1, 0], [13, 0], [12, 0], [11, 0], [10, 0]), 1000)
    assert.equal(pay([9, 1], [13, 1], [12, 1], [11, 1], [10, 1]), 50)
    assert.equal(pay([5, 0], [5, 1], [5, 2], [5, 3], [9, 0]), 25)
    assert.equal(pay([5, 0], [5, 1], [5, 2], [9, 3], [9, 0]), 9)
    assert.equal(pay([2, 0], [5, 0], [7, 0], [9, 0], [13, 0]), 6)
    assert.equal(pay([1, 0], [2, 1], [3, 0], [4, 2], [5, 3]), 4)      // wheel
    assert.equal(pay([5, 0], [5, 1], [5, 2], [9, 3], [7, 0]), 3)
    assert.equal(pay([5, 0], [5, 1], [9, 2], [9, 3], [7, 0]), 2)
    assert.equal(pay([11, 0], [11, 1], [9, 2], [4, 3], [7, 0]), 1)
    assert.equal(pay([10, 0], [10, 1], [9, 2], [4, 3], [7, 0]), 0)
    assert.equal(pay([1, 0], [1, 1], [9, 2], [4, 3], [7, 0]), 1)
    assert.equal(pay([1, 0], [2, 0], [3, 0], [4, 0], [5, 0]), 50)
})
test("Video Poker: classic holds", () => {
    let h = hand([1, 0], [13, 0], [12, 0], [11, 0], [3, 2])
    assert.deepEqual(hold(P.hint(h, 5), h), ["1/0", "13/0", "12/0", "11/0"])      // four to a royal
    h = hand([11, 0], [11, 1], [5, 2], [7, 3], [9, 0])
    assert.deepEqual(hold(P.hint(h, 5), h), ["11/0", "11/1"])                       // high pair
    h = hand([5, 0], [5, 1], [5, 2], [7, 3], [9, 0])
    assert.deepEqual(hold(P.hint(h, 5), h), ["5/0", "5/1", "5/2"])                  // trips
    h = hand([2, 0], [7, 1], [9, 2], [4, 3], [13, 0])
    const r = P.hint(h, 5)
    assert.ok(r.ev > 0.2 && r.ev < 0.6)
    h = hand([9, 1], [10, 1], [11, 1], [12, 1], [2, 0])
    assert.deepEqual(hold(P.hint(h, 5), h), ["9/1", "10/1", "11/1", "12/1"])       // open-ended straight flush draw beats the straight draw
    h = hand([3, 0], [3, 1], [8, 2], [8, 3], [13, 0])
    assert.deepEqual(hold(P.hint(h, 5), h), ["3/0", "3/1", "8/2", "8/3"])           // two pair
    h = hand([4, 0], [5, 1], [6, 2], [7, 3], [8, 0])
    assert.deepEqual(hold(P.hint(h, 5), h), ["4/0", "5/1", "6/2", "7/3", "8/0"])    // made straight
})
test("Video Poker: the hold is within a hair of the true best on random hands, and fast", () => {
    const pool = []; for (let s = 0; s < 4; s++) for (let r = 1; r <= 13; r++) pool.push(card(r, s))
    let seed = 12345; const rnd = () => (seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff
    let worst = 0, total = 0
    for (let n = 0; n < 12; n++) {
        const d = pool.slice(); for (let i = 51; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [d[i], d[j]] = [d[j], d[i]] }
        const h = d.slice(0, 5)
        const t = Date.now(); const r = P.hint(h, 5); total += Date.now() - t
        // true best by brute force over every draw for every hold
        let best = -1, mine = 0
        for (let m = 0; m < 32; m++) {
            const mask = [0, 1, 2, 3, 4].map((i) => !!(m & (1 << i)))
            const k = mask.filter(Boolean).length
            let ev
            if (k >= 3) ev = P.exactEV(h, mask, 800)
            else {                                                // enumerate draws of 5 - k cards from the 47 unseen
                const seen = new Set(h.map((c) => P.rk(c) * 4 + c.s)), pr = [], ps = []
                for (let x = 0; x < 13; x++) for (let u = 0; u < 4; u++) if (!seen.has(x * 4 + u)) { pr.push(x); ps.push(u) }
                const rr = [], ss = []; h.forEach((c, i) => { if (mask[i]) { rr.push(P.rk(c)); ss.push(c.s) } })
                while (rr.length < 5) { rr.push(0); ss.push(0) }
                let t2 = 0
                const rec = (pos, from) => { if (pos === 5) { const v = P.pay(rr, ss); t2 += v === 1000 ? 800 : v; return } for (let i = from; i < pr.length; i++) { rr[pos] = pr[i]; ss[pos] = ps[i]; rec(pos + 1, i + 1) } }
                rec(k, 0); ev = t2 / P.choose(47, 5 - k)
            }
            if (ev > best) best = ev
            if (mask.every((v, i) => v === r.hold[i])) mine = ev
        }
        worst = Math.max(worst, best - mine)
    }
    assert.ok(worst < 1e-6, "worst EV shortfall " + worst)
    assert.ok(total / 12 < 50, "average ms " + total / 12)
})

// ---------- fast Hold'em evaluator ----------
test("Hold'em fast evaluator gives the same score as Cards.js on random 5-7 card hands", () => {
    let seed = 7; const rnd = () => (seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff
    const pool = []; for (let s = 0; s < 4; s++) for (let r = 1; r <= 13; r++) pool.push(card(r, s))
    for (let n = 0; n < 4000; n++) {
        const d = pool.slice(); for (let i = 51; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [d[i], d[j]] = [d[j], d[i]] }
        const k = 5 + (n % 3), h = d.slice(0, k)
        assert.equal(H.score7(h.map((c) => c.r === 1 ? 14 : c.r), h.map((c) => c.s), k), C.best(h), JSON.stringify(h))
    }
})
test("Hold'em fast evaluator: known hands and win shares", () => {
    const sc = (...a) => H.score7(a.map(([r]) => r === 1 ? 14 : r), a.map(([, s]) => s), a.length)
    assert.ok(sc([1, 0], [13, 0], [12, 0], [11, 0], [10, 0]) > sc([9, 0], [13, 0], [12, 0], [11, 0], [10, 0]))
    assert.ok(sc([1, 0], [2, 1], [3, 2], [4, 3], [5, 0]) < sc([2, 0], [3, 1], [4, 2], [5, 3], [6, 0]))      // wheel loses to 6-high
    const aa = H.equity(hand([1, 0], [1, 1]), [], 1, 2000), seven2 = H.equity(hand([7, 0], [2, 1]), [], 1, 2000)
    assert.ok(aa > 0.8 && aa < 0.9, "AA heads-up " + aa)
    assert.ok(seven2 > 0.3 && seven2 < 0.42, "72o heads-up " + seven2)
    assert.equal(H.equity(hand([1, 0], [1, 1]), hand([1, 2], [1, 3], [5, 0], [6, 1], [9, 2]), 2, 50), 1)
})

test("Video Poker: pattern-counting exact EV equals brute-force enumeration of every draw", () => {
    const hands = [hand([1, 0], [13, 0], [12, 0], [11, 0], [3, 2]), hand([9, 1], [10, 1], [11, 1], [2, 1], [3, 0]), hand([5, 0], [5, 1], [9, 2], [9, 3], [7, 0]), hand([6, 2], [7, 3], [8, 2], [4, 3], [1, 3])]
    for (const h of hands) for (const m of [1, 2, 3, 5, 6, 7, 12, 15, 21, 27, 31]) {
        const mask = [0, 1, 2, 3, 4].map((i) => !!(m & (1 << i)))
        const seen = new Set(h.map((c) => P.rk(c) * 4 + c.s)), pr = [], ps = []
        for (let x = 0; x < 13; x++) for (let u = 0; u < 4; u++) if (!seen.has(x * 4 + u)) { pr.push(x); ps.push(u) }
        const r = [], s = []; h.forEach((c, i) => { if (mask[i]) { r.push(P.rk(c)); s.push(c.s) } })
        const k = r.length; while (r.length < 5) { r.push(0); s.push(0) }
        let t = 0
        const rec = (pos, from) => { if (pos === 5) { const v = P.pay(r, s); t += v === 1000 ? 800 : v; return } for (let i = from; i < pr.length; i++) { r[pos] = pr[i]; s[pos] = ps[i]; rec(pos + 1, i + 1) } }
        rec(k, 0)
        assert.ok(Math.abs(t / P.choose(47, 5 - k) - P.exactEV(h, mask, 800)) < 1e-9, JSON.stringify(h) + " mask " + m)
    }
})
