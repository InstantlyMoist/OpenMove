const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const { loadAll } = require("./hints-load.js")
const D = load("HintsDice")
const LL = loadAll("LiarsLib")

// ---------- Liar's Dice ----------
test("Liar's Dice: calls liar on an absurd bid and bids on an easy one", () => {
    const calm = D.liars(LL, { q: 12, f: 6, by: 1 }, [1, 2, 3, 4, 5], 20)
    assert.equal(calm.act, "liar")
    assert.match(calm.reason, /^Call Liar: 12 sixes is true only about \d+%/)
    const easy = D.liars(LL, { q: 2, f: 3, by: 1 }, [3, 3, 3, 5, 6], 20)
    assert.equal(easy.act, "bid")
    assert.ok(LL.legal(easy.q, easy.f, { q: 2, f: 3 }), "the hinted bid is a legal raise")
    assert.match(easy.reason, /^Bid \d \w+: about \d+% likely/)
})
test("Liar's Dice: opening bid is on the face you hold most", () => {
    const r = D.liars(LL, null, [4, 4, 4, 2, 1], 15)
    assert.equal(r.act, "bid"); assert.equal(r.f, 4)
    assert.ok(r.q >= 3)
})

// ---------- Yacht ----------
const none = new Array(13).fill(false)
const usedOnly = (...cats) => { const u = new Array(13).fill(false); cats.forEach((c) => u[c] = true); return u }
test("Yacht: keeps the three of a kind and rolls the rest", () => {
    const r = D.yacht([5, 5, 5, 2, 3], 1, none)
    assert.equal(r.act, "keep")
    assert.deepEqual(r.keep, [true, true, true, false, false])
})
test("Yacht: a made large straight is scored, not rerolled", () => {
    const r = D.yacht([2, 3, 4, 5, 6], 1, none)
    assert.equal(r.act, "score"); assert.equal(r.cat, 10)
    assert.match(r.reason, /Large straight/)
})
test("Yacht: a yacht goes in Yacht, and the last roll just picks the best open category", () => {
    assert.equal(D.yacht([4, 4, 4, 4, 4], 1, none).cat, 11)
    const r = D.yacht([1, 2, 4, 4, 6], 3, usedOnly(3, 12))
    assert.equal(r.act, "score")
    assert.ok(![3, 12].includes(r.cat))
})
test("Yacht: never suggests a used category and aims at open straights", () => {
    const r = D.yacht([1, 2, 3, 4, 6], 1, usedOnly(9))
    assert.equal(r.act, "keep")                                            // small straight is taken: go for large
    assert.deepEqual(r.keep.map((v, i) => v ? [1, 2, 3, 4, 6][i] : 0).filter(Boolean).sort().join(""), "1234")
    assert.equal(D.yacht([1, 1, 2, 3, 4], 0, none), null)                  // nothing to say before the first roll
    assert.equal(D.yacht([1, 1, 2, 3, 4], 1, new Array(13).fill(true)), null)
})
test("Yacht: outcome tables are proper distributions and scoring matches the game", () => {
    for (let k = 0; k <= 5; k++) assert.ok(Math.abs(D.outcomes(k).reduce((a, o) => a + o.p, 0) - 1) < 1e-9)
    const c = (...d) => { const x = [0, 0, 0, 0, 0, 0, 0]; d.forEach((v) => x[v]++); return x }
    assert.equal(D.yvalue(8, c(2, 2, 3, 3, 3)), 25)
    assert.equal(D.yvalue(8, c(2, 2, 2, 2, 2)), 0)
    assert.equal(D.yvalue(9, c(1, 2, 3, 4, 4)), 30)
    assert.equal(D.yvalue(6, c(6, 6, 6, 1, 2)), 21)
    assert.equal(D.yvalue(0, c(1, 1, 3, 4, 5)), 2)
})
test("Yacht: hint is fast", () => {
    const t = Date.now()
    D.yacht([1, 3, 3, 5, 6], 1, none)
    assert.ok(Date.now() - t < 50)
})

// ---------- Farkle ----------
const L = (vals, extra = {}) => Object.assign({ vals, idx: vals.map((_, i) => i), turnPts: 0, score: 0, goal: 10000 }, extra)
test("Farkle: keeps only the scoring dice, and rolls on with plenty of dice left", () => {
    const r = D.farkle(L([1, 2, 3, 4, 6, 6]))
    assert.deepEqual(r.idx, [0]); assert.equal(r.pts, 100); assert.equal(r.bank, false)
    assert.match(r.reason, /^Keep 1 \(100\) and roll the other 5/)
})
test("Farkle: banks when few dice are left and the turn total is decent", () => {
    const r = D.farkle(L([1, 5, 2], { idx: [2, 4, 5], turnPts: 500 }))
    assert.equal(r.bank, true)
    assert.deepEqual(r.idx, [2, 4])
    assert.match(r.reason, /bank 650/)
})
test("Farkle: hot dice means roll again; a winning total means bank; three of a kind beats loose dice", () => {
    const hot = D.farkle(L([1, 1, 1, 5, 5, 5], { turnPts: 100 }))
    assert.equal(hot.bank, false); assert.match(hot.reason, /hot dice/)
    const win = D.farkle(L([1, 5], { turnPts: 9900, score: 0 }))
    assert.equal(win.bank, true); assert.match(win.reason, /10000/)
    const trip = D.farkle(L([3, 3, 3, 1, 2, 4]))
    assert.ok(trip.idx.includes(0) && trip.idx.includes(1) && trip.idx.includes(2))
    assert.equal(D.farkle(L([2, 3, 4, 6, 2, 3])), null)
})
test("Farkle: the farkle table agrees with exhaustive enumeration", () => {
    for (let n = 1; n <= 6; n++) {
        let f = 0, sum = 0; const N = 6 ** n
        for (let x = 0; x < N; x++) {
            const v = []; let y = x; for (let i = 0; i < n; i++) { v.push(1 + y % 6); y = Math.floor(y / 6) }
            let b = 0
            for (let m = 1; m < (1 << n); m++) { const s = v.filter((_, i) => m & (1 << i)); b = Math.max(b, D.fscore(s)) }
            if (!b) f++; else sum += b
        }
        assert.ok(Math.abs(f / N - D.FK_PFARKLE[n]) < 1e-3)
        assert.ok(Math.abs(sum / (N - f) - D.FK_EADD[n]) < 0.15)
    }
})

// ---------- Pig ----------
test("Pig: hold at 20 with one die, finish the game when you can, roll on an empty turn", () => {
    assert.equal(D.pig(19, 0, 0, 1).act, "roll")
    assert.equal(D.pig(20, 0, 0, 1).act, "hold")
    assert.equal(D.pig(8, 92, 40, 1).act, "hold")                          // 92 + 8 = 100
    assert.equal(D.pig(0, 50, 50, 1).act, "roll")
    assert.equal(D.pig(22, 0, 80, 1).act, "roll")                          // opponent close: take more risk
    assert.equal(D.pig(25, 0, 80, 1).act, "hold")
})
test("Pig: two dice hold earlier as your score grows", () => {
    assert.equal(D.pig(15, 0, 0, 2).act, "roll")
    assert.equal(D.pig(19, 0, 0, 2).act, "hold")
    assert.equal(D.pig(15, 80, 10, 2).act, "hold")
    assert.match(D.pig(25, 0, 0, 1).reason, /^Hold at 25/)
})
test("Yacht: four to a straight names the straight as the target", () => {
    const r = D.yacht([3, 1, 5, 1, 4], 1, none)
    assert.equal(r.act, "keep")
    assert.equal(r.cat, 10)
    assert.match(r.reason, /aiming for Large straight/)
})
