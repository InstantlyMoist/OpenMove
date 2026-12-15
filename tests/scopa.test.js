const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const S = load("Scopa")

// s: 0 cups, 1 coins, 2 clubs, 3 swords; r: 1..7, 8 Fante, 9 Cavallo, 10 Re
const c = (r, s) => ({ r, s })
function lcg(seed) { let s = seed >>> 0; return () => ((s = (Math.imul(s, 1664525) + 1013904223) >>> 0) / 4294967296) }
// a hand-made deal: everything else is spread into the stock so all 40 cards exist
function make(mode, n, { hands, table, stock = [], cap, scopas, turn = 0, last = -1 }) {
    const used = new Set([...hands.flat(), ...table, ...(cap || []).flat()].map(S.id))
    const rest = S.deck().filter((x) => !used.has(S.id(x)))
    const st = { mode, n, dealer: n - 1, turn, stock: stock.length ? stock : [], hands, table, cap: cap || hands.map(() => []), scopas: scopas || hands.map(() => 0), last, over: false }
    if (!stock.length) st.cap[0] = st.cap[0].concat(rest)         // park the unused cards in a pile so the deal is complete
    return st
}

test("deck: 40 unique cards, ranks 1..10, four suits of ten", () => {
    const d = S.deck()
    assert.equal(d.length, 40)
    assert.equal(new Set(d.map(S.id)).size, 40)
    for (let s = 0; s < 4; s++) assert.equal(d.filter((x) => x.s === s).length, 10)
    assert.ok(d.every((x) => x.r >= 1 && x.r <= 10))
})

test("deal: 3 cards each, 4 on the table, 2 players deal 5 more times, 4 players twice", () => {
    for (const [n, deals] of [[2, 5], [4, 2]]) {
        const st = S.newDeal("scopa", n, 0)
        assert.ok(st.hands.every((h) => h.length === 3))
        assert.equal(st.table.length, 4)
        assert.equal(st.stock.length, 40 - 4 - 3 * n)
        assert.equal(st.stock.length / (3 * n), deals)
        assert.equal(st.turn, 1 % n)
        assert.ok(S.okDeal(st))
    }
})

test("scopa: an equal card must be taken, a sum only when there is no equal card", () => {
    const table = [c(3, 0), c(4, 2), c(7, 3), c(7, 0)]
    assert.deepEqual(S.options(table, c(7, 1), "scopa"), [[2], [3]])                // two sevens: take one, not 3+4
    assert.deepEqual(S.options([c(3, 0), c(4, 2), c(2, 1), c(5, 3)], c(7, 1), "scopa"), [[0, 1], [2, 3]])
    assert.deepEqual(S.options([c(1, 0), c(2, 1), c(4, 2)], c(7, 1), "scopa"), [[0, 1, 2]])
    assert.deepEqual(S.options([c(8, 0), c(2, 2)], c(5, 1), "scopa"), [])
    assert.deepEqual(S.options([c(8, 0), c(8, 2), c(1, 2)], c(9, 1), "scopa"), [[0, 2], [1, 2]])
})

test("scopa: face cards are worth 8, 9 and 10 and capture their own rank", () => {
    assert.deepEqual(S.options([c(8, 0), c(3, 2), c(5, 1)], c(8, 2), "scopa"), [[0]])
    assert.deepEqual(S.options([c(3, 0), c(5, 2)], c(8, 2), "scopa"), [[0, 1]])
    assert.deepEqual(S.options([c(1, 0), c(9, 2)], c(10, 3), "scopa"), [[0, 1]])
})

test("escoba: any set that makes 15 with the played card, equal cards are not forced", () => {
    const table = [c(5, 0), c(7, 1), c(8, 2), c(2, 3), c(10, 0)]
    const o = S.options(table, c(7, 2), "escoba")           // need 8 from the table
    assert.deepEqual(o, [[2]])                              // only the Fante (8) works; 5+2 = 7 does not, and the 7 of coins is not forced
    const o2 = S.options([c(5, 0), c(1, 1), c(2, 2), c(7, 3)], c(7, 0), "escoba")   // need 8: 5+1+2, 1+7
    assert.deepEqual(o2, [[0, 1, 2], [1, 3]])
    assert.deepEqual(S.options([c(2, 0), c(2, 1)], c(1, 0), "escoba"), [])
})

test("options are exactly the subsets that add up: brute force over random tables", () => {
    const rng = lcg(7)
    for (let k = 0; k < 400; k++) {
        const n = 1 + Math.floor(rng() * 9)
        const table = S.deck(rng).slice(0, n)
        const card = S.deck(rng)[39]
        for (const mode of ["scopa", "escoba"]) {
            const want = []
            const eq = table.map((x, i) => (x.r === card.r ? i : -1)).filter((i) => i >= 0)
            if (mode === "scopa" && eq.length) eq.forEach((i) => want.push([i]))
            else for (let m = 1; m < 1 << n; m++) {
                const idx = [...Array(n).keys()].filter((i) => m >> i & 1)
                const sum = idx.reduce((a, i) => a + table[i].r, 0)
                if (sum === (mode === "scopa" ? card.r : 15 - card.r)) want.push(idx)
            }
            const key = (a) => a.map((x) => x.join(",")).sort().join("|")
            assert.equal(key(S.options(table, card, mode)), key(want))
        }
    }
})

test("play: a capture moves the card and the taken cards to the player's pile", () => {
    const st = make("scopa", 2, { hands: [[c(7, 1), c(2, 0), c(9, 3)], [c(1, 0), c(4, 1), c(6, 2)]], table: [c(3, 0), c(4, 2), c(7, 3)], stock: S.deck().slice(0, 1) })
    const ev = S.play(st, 0, 0, [2])
    assert.deepEqual(ev.taken, [c(7, 3)])
    assert.equal(st.cap[0].length, 2)
    assert.equal(st.table.length, 2)
    assert.equal(st.last, 0)
    assert.equal(st.turn, 1)
    assert.equal(ev.scopa, false)
})

test("play: illegal moves are refused and change nothing", () => {
    const st = make("scopa", 2, { hands: [[c(7, 1), c(2, 0), c(9, 3)], [c(1, 0), c(4, 1), c(6, 2)]], table: [c(3, 0), c(4, 2), c(7, 3)], stock: S.deck().slice(0, 1) })
    const before = JSON.stringify(st)
    assert.equal(S.play(st, 0, 0, [0, 1]), null)             // 3+4 although a seven is on the table
    assert.equal(S.play(st, 0, 0, []), null)                 // laying down a card that can capture
    assert.equal(S.play(st, 1, 0, []), null)                 // not your turn
    assert.equal(S.play(st, 0, 5, []), null)
    assert.equal(S.play(st, 0, 1, [0]), null)                // a 2 cannot take the 3
    assert.equal(JSON.stringify(st), before)
})

test("play: a card that captures nothing goes onto the table", () => {
    const st = make("scopa", 2, { hands: [[c(9, 1)], [c(1, 0)]], table: [c(3, 0), c(4, 2)], stock: [] })
    const ev = S.play(st, 0, 0, [])
    assert.equal(st.table.length, 3)
    assert.deepEqual(ev.taken, [])
})

test("scopa: clearing the table scores one, but not on the last play of the deal", () => {
    const stock = S.deck().slice(0, 3)
    const st = make("scopa", 2, { hands: [[c(7, 1), c(2, 0), c(9, 3)], [c(1, 0), c(4, 1), c(6, 2)]], table: [c(7, 3)], stock })
    const ev = S.play(st, 0, 0, [0])
    assert.equal(ev.scopa, true)
    assert.equal(st.scopas[0], 1)
    // the last card of the deal
    const last = make("scopa", 2, { hands: [[c(7, 1)], []], table: [c(7, 3)], stock: [] })
    const ev2 = S.play(last, 0, 0, [0])
    assert.equal(ev2.scopa, false)
    assert.equal(last.scopas[0], 0)
    assert.equal(ev2.over, true)
})

test("escoba: clearing the table with a 15 is an escoba", () => {
    const st = make("escoba", 2, { hands: [[c(7, 1), c(2, 0)], [c(1, 0), c(4, 1)]], table: [c(5, 0), c(3, 2)], stock: S.deck().slice(0, 1) })
    const ev = S.play(st, 0, 0, [0, 1])
    assert.equal(ev.scopa, true)
    assert.equal(st.scopas[0], 1)
})

test("end of the deal: the table goes to the last player who captured, and a new hand is dealt before that", () => {
    const st = make("scopa", 2, { hands: [[c(7, 1)], [c(2, 0)]], table: [c(3, 0), c(5, 2)], stock: [], last: 1 })
    st.cap[1] = [c(1, 3)]
    const e1 = S.play(st, 0, 0, [])
    assert.equal(e1.over, false)
    const e2 = S.play(st, 1, 0, [])
    assert.equal(e2.over, true)
    assert.equal(st.table.length, 0)
    assert.equal(st.cap[1].length, 1 + 4)                    // the leftover table, 4 cards, went to seat 1
    assert.equal(e2.swept.length, 4)

    const mid = S.newDeal("scopa", 2, 0)
    let dealt = 0
    for (let k = 0; k < 6; k++) {
        const seat = mid.turn
        const mv = S.moves(mid, seat)[0]
        const ev = S.play(mid, seat, mv.i, mv.idxs)
        if (ev.dealt) { dealt++; assert.ok(mid.hands.every((h) => h.length === 3)) }
    }
    assert.equal(dealt, 1)
})

test("primiera uses 7=21 6=18 A=16 5=15 4=14 3=13 2=12 face=10 and the best card of each suit", () => {
    const st = { mode: "scopa", n: 2, cap: [[c(7, 0), c(6, 0), c(1, 1), c(8, 2), c(5, 3)], []], scopas: [0, 0] }
    const t = S.tally(st)
    assert.equal(t[0].prim, 21 + 16 + 10 + 15)
    assert.equal(t[0].coins, 1)
    assert.equal(t[0].sevenCoins, 0)
})

function finished(mode, n, caps, scopas) {
    const used = new Set(caps.flat().map(S.id))
    const rest = S.deck().filter((x) => !used.has(S.id(x)))
    const cap = caps.map((p) => p.slice())
    cap[caps.length - 1] = cap[caps.length - 1].concat(rest)
    return { mode, n, dealer: 0, turn: 0, stock: [], hands: caps.map(() => []), table: [], cap, scopas: scopas || caps.map(() => 0), last: 0, over: true }
}

test("scoring: exact points on a hand-built deal", () => {
    // team 0 holds 21 cards, 5 coins, the settebello, and the best primiera; team 1 holds 19 cards and 5 coins; scopas 1 vs 2
    const seven = c(7, 1)
    const t0coins = [seven, c(1, 1), c(2, 1), c(3, 1), c(4, 1)]
    const t1coins = [c(5, 1), c(6, 1), c(8, 1), c(9, 1), c(10, 1)]
    const rest = S.deck().filter((x) => x.s !== 1)
    const sevens = rest.filter((x) => x.r === 7)
    const p0 = t0coins.concat(sevens.slice(0, 3), rest.filter((x) => x.r === 6).slice(0, 3), rest.filter((x) => x.r === 1).slice(0, 3), rest.filter((x) => x.r === 5).slice(0, 3), rest.filter((x) => x.r === 10).slice(0, 3), rest.filter((x) => x.r === 4).slice(0, 1))
    assert.equal(p0.length, 21)
    const st = finished("scopa", 2, [p0, t1coins], [1, 2])
    const r = S.scoreDeal(st)
    const win = Object.fromEntries(r.lines.map((l) => [l.key, l.win]))
    assert.equal(win.cards, 0)          // 21 vs 19
    assert.equal(win.coins, -1)         // 5 each: nobody
    assert.equal(win.seven, 0)
    assert.equal(win.prim, 0)
    assert.deepEqual(r.pts, [1 + 1 + 1 + 1, 2 + 0])
})

test("a tie scores for nobody (20 cards each)", () => {
    const d = S.deck()
    const a = d.slice(0, 20), b = d.slice(20)
    const r = S.scoreDeal({ mode: "scopa", n: 2, cap: [a, b], scopas: [0, 0], over: true })
    assert.equal(r.lines[0].win, -1)
})

test("four players: seats 0 and 2 are one team, 1 and 3 the other, piles and scopas add up", () => {
    const d = S.deck()
    const st = { mode: "scopa", n: 4, cap: [d.slice(0, 6), d.slice(6, 12), d.slice(12, 20), d.slice(20, 40)], scopas: [1, 0, 2, 3], over: true }
    const t = S.tally(st)
    assert.equal(t[0].cards, 14)
    assert.equal(t[1].cards, 26)
    assert.equal(t[0].scopas, 3)
    assert.equal(t[1].scopas, 3)
    assert.equal(S.team(st, 2), 0)
    assert.equal(S.team(st, 3), 1)
})

test("escoba scoring: most sevens, a tie goes to the sixes, the 7 of oros is its own point", () => {
    const sevensOf = (...s) => s.map((x) => c(7, x))
    const sixesOf = (...s) => s.map((x) => c(6, x))
    let r = S.scoreDeal({ mode: "escoba", n: 2, cap: [sevensOf(0, 1, 2), sevensOf(3)], scopas: [0, 0], over: true })
    assert.equal(r.lines[3].win, 0)
    assert.equal(r.lines[2].win, 0)
    r = S.scoreDeal({ mode: "escoba", n: 2, cap: [sevensOf(0, 2).concat(sixesOf(0)), sevensOf(1, 3).concat(sixesOf(1, 2))], scopas: [0, 0], over: true })
    assert.equal(r.lines[3].win, 1)          // 2-2 sevens, the sixes 1-2
    assert.equal(r.lines[2].win, 1)          // the 7 of oros is on side 1
    r = S.scoreDeal({ mode: "escoba", n: 2, cap: [sevensOf(0, 2), sevensOf(1, 3)], scopas: [0, 0], over: true })
    assert.equal(r.lines[3].win, -1)
})

test("game winner: reach the target and lead; level totals go on", () => {
    assert.equal(S.gameWinner([10, 9], 11), -1)
    assert.equal(S.gameWinner([11, 9], 11), 0)
    assert.equal(S.gameWinner([12, 13], 11), 1)
    assert.equal(S.gameWinner([12, 12], 11), -1)
    assert.equal(S.gameWinner([3, 21], 21), 1)
})

test("computer: never plays an illegal move, in every mode, level and player count (many random games)", () => {
    const rng = lcg(99)
    for (const mode of ["scopa", "escoba"]) for (const n of [2, 4]) for (const level of ["easy", "normal", "hard"]) {
        for (let g = 0; g < 12; g++) {
            const st = S.newDeal(mode, n, g % n, rng)
            let guard = 0
            while (!st.over) {
                assert.ok(guard++ < 100)
                const seat = st.turn, m = S.choose(st, seat, level, rng)
                const ev = S.play(st, seat, m.i, m.idxs)
                assert.ok(ev, `${mode} ${n} ${level}: illegal move`)
                assert.ok(S.okDeal(st))
            }
            assert.equal(st.cap.flat().length, 40)
            assert.equal(S.scoreDeal(st).lines[0].a + S.scoreDeal(st).lines[0].b, 40)
        }
    }
})

test("computer: takes a sweep and the settebello when it can, and does not lay down the settebello for free", () => {
    for (const level of ["normal", "hard"]) {
        const st = make("scopa", 2, { hands: [[c(2, 0), c(7, 3), c(9, 1)], [c(1, 0), c(4, 1), c(6, 2)]], table: [c(7, 1), c(5, 0)], stock: S.deck().slice(0, 1) })
        const m = S.choose(st, 0, level, () => 0)
        assert.equal(m.i, 1)                     // the 7 of swords takes the 7 of coins
        const sw = make("scopa", 2, { hands: [[c(1, 0), c(9, 3), c(4, 0)], [c(1, 1), c(4, 1), c(6, 2)]], table: [c(8, 3)], stock: S.deck().slice(0, 1) })
        sw.hands[0] = [c(9, 2), c(10, 3), c(8, 0)]
        const m2 = S.choose(sw, 0, level, () => 0)
        assert.deepEqual(m2.idxs, [0])           // the 8 sweeps the table
        assert.equal(m2.why, "scopa")
    }
})

test("the computer does not leave a table that one unseen card can sweep", () => {
    for (const level of ["normal", "hard"]) {
        // table 6; laying the 4 leaves 6+4 = 10, which any ten sweeps; laying the Re leaves 6 and 10
        const st = make("scopa", 2, { hands: [[c(4, 0), c(10, 0)], [c(1, 0), c(2, 0), c(3, 0)]], table: [c(6, 3)], stock: S.deck().slice(0, 1) })
        assert.equal(S.choose(st, 0, level, () => 0).i, 1)
    }
})

test("hard knows which cards are unseen: my hand, the table and every pile are not", () => {
    const st = make("scopa", 2, { hands: [[c(4, 0), c(10, 0)], [c(1, 0), c(2, 0), c(3, 0)]], table: [c(6, 3)], stock: S.deck().slice(0, 1), cap: [[c(9, 1)], [c(9, 2)]] })
    const u = S.unseen(st, 0)
    assert.equal(u.length, 40 - 2 - 1 - 2)
    for (const gone of [c(4, 0), c(10, 0), c(6, 3), c(9, 1), c(9, 2)]) assert.ok(!u.some((x) => S.same(x, gone)))
    assert.ok(u.some((x) => S.same(x, c(1, 0))))                 // the opponent's cards are unknown to me
})

test("a hint is legal and has a reason", () => {
    const rng = lcg(5)
    for (let k = 0; k < 60; k++) {
        const st = S.newDeal("scopa", 2, 1, rng)
        const m = S.hint(st, st.turn)
        assert.ok(["scopa", "seven_coins", "sevens", "coins", "many", "take", "place", "safe"].includes(m.why))
        assert.ok(S.play(st, st.turn, m.i, m.idxs))
    }
})

test("speed: one computer decision (and the hint) stays under 30 ms, even on a genuinely large escoba table", () => {
    const rng = lcg(11)
    let worst = 0
    const time = (f) => { const t0 = process.hrtime.bigint(); f(); return Number(process.hrtime.bigint() - t0) / 1e6 }
    for (const mode of ["scopa", "escoba"]) for (let g = 0; g < 30; g++) {
        const st = S.newDeal(mode, 2, 0, rng)
        let steps = 0
        while (!st.over && steps++ < 40) {
            let m
            worst = Math.max(worst, time(() => { m = S.choose(st, st.turn, "hard", rng) }))
            S.play(st, st.turn, m.i, m.idxs)
        }
    }
    // reachable worst case: escoba now lets every card be laid down, so the table grows; 24 low cards on it, a hand of mid cards
    const big = [1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 6, 6, 6, 6].map((r, i) => c(r, i % 4))
    const st = make("escoba", 2, { hands: [[c(10, 0), c(9, 0), c(8, 0)], [c(7, 0), c(7, 1), c(7, 2)]], table: big, stock: [] })
    for (const level of ["normal", "hard"]) for (let k = 0; k < 3; k++) {
        worst = Math.max(worst, time(() => S.choose(st, 0, level, rng)))
        worst = Math.max(worst, time(() => S.hint(st, 0)))
    }
    assert.ok(worst < 30, `slowest decision ${worst.toFixed(1)} ms`)
})

test("escoba: laying a card down is always allowed, even when it could capture; scopa still forces a capture", () => {
    const st = make("escoba", 2, { hands: [[c(7, 1), c(2, 0)], [c(1, 0), c(4, 1)]], table: [c(5, 0), c(3, 2), c(8, 3)], stock: S.deck().slice(0, 1) })
    assert.ok(S.canLay(st.table, c(7, 1), "escoba"))
    assert.ok(S.moves(st, 0).some((m) => m.i === 0 && m.idxs.length === 0))      // a lay-down of the 7 is a move
    assert.ok(S.moves(st, 0).some((m) => m.i === 0 && m.idxs.length > 0))
    const ev = S.play(st, 0, 0, [])
    assert.ok(ev)
    assert.equal(st.table.length, 4)
    const sc = make("scopa", 2, { hands: [[c(7, 1)], [c(1, 0)]], table: [c(7, 3)], stock: S.deck().slice(0, 1) })
    assert.ok(!S.canLay(sc.table, c(7, 1), "scopa"))
    assert.equal(S.play(sc, 0, 0, []), null)
})

test("sameSet compares the picked cards as a set, not by count (the Rey / 4+6 case)", () => {
    assert.ok(S.sameSet([1, 2], [2, 1]))
    assert.ok(!S.sameSet([0], [1, 2]))
    assert.ok(!S.sameSet([1], [0]))
    // the table Rey,4,6,Sota with a 5 in escoba: captures [[0],[1,2]]; choosing 4 then 6 must be [1,2], not the Rey
    const table = [c(10, 0), c(4, 1), c(6, 2), c(8, 3)]
    const o = S.options(table, c(5, 0), "escoba")
    assert.deepEqual(o, [[0], [1, 2]])
    const pick = (sel) => o.find((x) => S.sameSet(x, sel))
    assert.deepEqual(pick([1]), undefined)
    assert.deepEqual(pick([2, 1]), [1, 2])
})

test("escoba: four table cards that make 15 or 30 are an escoba (two) for the dealer; scopa gives nothing", () => {
    let seen = 0
    for (let sd = 1; sd < 4000 && seen < 3; sd++) {
        const st = S.newDeal("escoba", 2, 1, lcg(sd))
        const sum = st.table.concat(st.cap[1]).reduce((a, x) => a + x.r, 0)
        if (sum === 15 || sum === 30) {
            seen++
            assert.equal(st.scopas[1], sum / 15)
            assert.equal(st.scopas[0], 0)
            assert.equal(st.table.length, 0)
            assert.equal(st.cap[1].length, 4)
            assert.equal(S.tally({ mode: "escoba", n: 2, cap: st.cap, scopas: st.scopas })[1].cards, 4)
            assert.ok(S.okDeal(st))
        } else assert.deepEqual(st.scopas, [0, 0])
    }
    assert.ok(seen >= 1)
    for (let sd = 1; sd < 300; sd++) assert.deepEqual(S.newDeal("scopa", 2, 0, lcg(sd)).scopas, [0, 0])
})

test("scopa: three or four kings dealt to the table are dealt again", () => {
    for (let sd = 1; sd < 3000; sd++) {
        const st = S.newDeal("scopa", 2, 0, lcg(sd))
        assert.ok(st.table.filter((x) => x.r === 10).length < 3, `seed ${sd}`)
    }
})

test("primiera: a side missing a suit cannot win it", () => {
    // side 0: the 7 of three suits; side 1: a 2 of every suit; both are short of 21+... but side 1 has all four suits
    const a = [c(7, 0), c(7, 1), c(7, 2)], b = [c(2, 0), c(2, 1), c(2, 2), c(2, 3)]
    const r = S.scoreDeal({ mode: "scopa", n: 2, cap: [a, b], scopas: [0, 0], over: true })
    assert.equal(r.lines[3].win, 1)
    const none = S.scoreDeal({ mode: "scopa", n: 2, cap: [[c(7, 0), c(6, 1)], [c(2, 0), c(2, 1)]], scopas: [0, 0], over: true })
    assert.equal(none.lines[3].win, -1)
})

test("saved games: a real one loads, junk and broken ones are rejected", () => {
    const st = S.newDeal("scopa", 2, 0)
    const g = { mode: "scopa", n: 2, target: 11, phase: "play", totals: [3, 4], deals: 1, st }
    assert.equal(S.validGame(JSON.parse(JSON.stringify(g))), true)
    const bad = (f) => { const x = JSON.parse(JSON.stringify(g)); f(x); return S.validGame(x) }
    assert.equal(bad((x) => { x.st.table.push(x.st.table[0]) }), false)           // a duplicate card
    assert.equal(bad((x) => { x.st.table.pop() }), false)                         // a missing card
    assert.equal(bad((x) => { x.mode = "briscola" }), false)
    assert.equal(bad((x) => { x.st.mode = "escoba" }), false)
    assert.equal(bad((x) => { x.n = 3 }), false)
    assert.equal(bad((x) => { x.target = 12 }), false)
    assert.equal(bad((x) => { x.totals = [1] }), false)
    assert.equal(bad((x) => { x.phase = "dealover" }), false)                     // a deal still on, not finished
    assert.equal(bad((x) => { x.st.turn = 5 }), false)
    assert.equal(bad((x) => { x.st.hands[0][0] = { r: 11, s: 0 } }), false)
    assert.equal(bad((x) => { x.st.scopas = [0] }), false)
    assert.equal(S.validGame(null), false)
    assert.equal(S.validGame("x"), false)
    assert.equal(S.validGame({}), false)
})

test("a finished deal can be saved as dealover and a live one not as dealover", () => {
    const rng = lcg(3)
    const st = S.newDeal("escoba", 4, 2, rng)
    while (!st.over) { const m = S.choose(st, st.turn, "normal", rng); S.play(st, st.turn, m.i, m.idxs) }
    const g = { mode: "escoba", n: 4, target: 15, phase: "dealover", totals: [2, 1], deals: 1, st }
    assert.equal(S.validGame(JSON.parse(JSON.stringify(g))), true)
    g.phase = "play"
    assert.equal(S.validGame(JSON.parse(JSON.stringify(g))), false)
})
