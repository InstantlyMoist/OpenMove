const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const I = load("Islands")

function rng(seed) {                       // small deterministic generator, so a failure can be repeated
    return function () { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296 }
}
// a picture (L island, S sea) as a solution array, 0 island and 1 sea
const pic = rows => rows.join("").split("").map(ch => ch === "S" ? 1 : 0)
const GOOD = pic(["LLSLS", "SSSSS", "LSLLS", "SSSSS", "LSLSL"])
const GOOD_CLUES = [2, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 0, 2, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 1]
const sizes = [5, 7, 9]

test("valid accepts a correct sea and rejects each broken rule", () => {
    assert.equal(I.valid(5, GOOD_CLUES, GOOD), true)
    const flip = (i) => GOOD.map((v, k) => k === i ? 1 - v : v)
    assert.equal(I.valid(5, GOOD_CLUES, flip(2)), false)       // sea turned island: the 2 grew a size
    assert.equal(I.valid(5, GOOD_CLUES, flip(7)), false)       // an island square with no number
    const touch = pic(["LLSLS", "SSSSS", "LSLLS", "SSSSS", "LLSSL"])
    assert.equal(I.valid(5, GOOD_CLUES, touch), false)         // the 1 at (4,0) grew to two squares
    // two numbers in one island
    const two = GOOD_CLUES.slice(); two[1] = 2
    assert.equal(I.valid(5, two, GOOD), false)
    // a pool of sea: remove the island at (2,2)-(2,3)
    const noIsland = GOOD.map((v, k) => k === 12 || k === 13 ? 1 : v)
    assert.equal(I.valid(5, GOOD_CLUES.map((c, k) => k === 12 ? 0 : c), noIsland), false)
    // sea cut in two by a wall of island squares
    const cut = pic(["LLSLS", "SSLSS", "LLSLS", "SSLSS", "LSLSL"])
    assert.equal(I.valid(5, [2, 0, 0, 1, 0, 0, 0, 3, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 1], cut), false)
})

test("islands that touch along a side are one island", () => {
    // (0,1) and (0,2) are both island and carry numbers 1 and 1: joined, so two numbers in one island
    const sol = pic(["SLLSS", "SSSSS", "SSSSS", "SSSSS", "SSSSS"])
    assert.equal(I.valid(5, [0, 1, 1, ...new Array(22).fill(0)], sol), false)
})

// every way to shade a 4 x 4 board, to count solutions by brute force
function bruteCount(n, clues) {
    let count = 0
    for (let m = 0; m < 1 << (n * n); m++) {
        const v = []
        for (let i = 0; i < n * n; i++) v.push((m >> i) & 1)
        if (clues.every((c, i) => !c || v[i] === 0) && I.valid(n, clues, v)) count++
    }
    return count
}

test("solve counts the same solutions as brute force on random 4 x 4 puzzles", () => {
    const rnd = rng(11)
    let seen = 0, multi = 0
    for (let t = 0; t < 400 && seen < 60; t++) {
        const lay = I.layout(4, 5, rnd)
        if (!lay) continue
        const clues = I.numbers(4, lay, rnd)
        const want = bruteCount(4, clues)
        const got = I.solve(4, clues, 3, true, 2, 5000)
        assert.equal(got.aborted, false)
        assert.equal(got.count, Math.min(want, 2), "clues " + clues.join(","))
        if (want > 1) multi++
        seen++
    }
    assert.ok(seen >= 20 && multi > 0, "the test needs both unique and ambiguous puzzles")
})

test("propagation never contradicts a real solution", () => {
    const rnd = rng(5)
    for (let t = 0; t < 60; t++) {
        const n = [5, 7, 9][t % 3], lay = I.layout(n, 5, rnd)
        if (!lay) continue
        const clues = I.numbers(n, lay, rnd)
        // a random part of the solution is already known; the rules may only ever add true values
        const v = I.startV(n, clues).map((x, i) => x === -1 && rnd() < 0.4 ? lay.sol[i] : x)
        const s = I.step(n, clues, v, 3)
        assert.ok(!s.bad, "a correct partial position was called a contradiction")
        s.forEach(d => assert.equal(d.v, lay.sol[d.c], "rule " + d.why + " is wrong at " + d.c))
    }
})

test("generator: unique, valid, one number per island, for every size and level", () => {
    const rnd = rng(21)
    for (const n of sizes) for (const level of ["easy", "medium", "hard"]) {
        const p = I.generate(n, level, rnd)
        assert.equal(p.n, n)
        assert.equal(I.valid(n, p.clues, p.sol), true, n + " " + level)
        const r = I.solve(n, p.clues, 3, true, 2, 5000)
        assert.equal(r.count, 1, "not unique " + n + " " + level)
        assert.deepEqual(r.sol, p.sol)
        // the numbers add up to the island squares
        assert.equal(p.clues.reduce((a, b) => a + b, 0), p.sol.filter(x => x === 0).length)
        // no pool
        assert.deepEqual(I.pools(n, p.sol), [])
    }
})

test("generator: the level is what the solver needs (7 x 7)", () => {
    const rnd = rng(8)
    for (const level of ["easy", "medium", "hard"]) for (let t = 0; t < 2; t++) {
        const p = I.generate(7, level, rnd)
        const got = I.rate(7, p.clues)
        assert.equal(got, level, level + " rated " + got)
    }
})

test("rate: easy puzzles fall to the simple rules, hard ones do not", () => {
    const p = I.generate(7, "easy", rng(1))
    assert.equal(I.solve(7, p.clues, 1, false, 1, 0).count, 1)
    const h = I.generate(7, "hard", rng(2))
    assert.equal(I.solve(7, h.clues, 2, false, 1, 0).count, -1)   // propagation alone can't finish
    assert.equal(I.solve(7, h.clues, 3, true, 2, 120).count, 1)   // trying a value can
})

test("no generator slice takes longer than 60 ms", () => {
    const rnd = rng(77)
    let worst = 0
    for (const n of sizes) for (const level of ["easy", "medium", "hard"]) {
        const g = I.generator(n, level, rnd)
        for (;;) {
            const s = Date.now(), done = g.step(0), took = Date.now() - s
            worst = Math.max(worst, took)
            if (done) break
        }
    }
    assert.ok(worst < 60, "slowest slice " + worst + " ms")
})

test("isSolved: sea marks decide, dots are optional", () => {
    const st = GOOD.map(v => v === 1 ? 1 : 0)
    assert.equal(I.isSolved(5, GOOD_CLUES, st), true)
    const dotted = st.map((m, i) => m === 0 && !GOOD_CLUES[i] ? 2 : m)
    assert.equal(I.isSolved(5, GOOD_CLUES, dotted), true)
    const missing = st.slice(); missing[1 * 5 + 1] = 0
    assert.equal(I.isSolved(5, GOOD_CLUES, missing), false)
    const extra = st.slice(); extra[1] = 1                      // sea on an island square
    assert.equal(I.isSolved(5, GOOD_CLUES, extra), false)
    assert.equal(I.isSolved(5, GOOD_CLUES, new Array(25).fill(0)), false)
})

test("pools lists the squares of every 2 x 2 block of sea marks", () => {
    const st = new Array(16).fill(0)
    ;[5, 6, 9, 10, 3].forEach(i => st[i] = 1)
    assert.deepEqual(I.pools(4, st).sort((a, b) => a - b), [5, 6, 9, 10])
    st[2] = 1                                                    // three of a block only
    assert.deepEqual(I.pools(4, st).sort((a, b) => a - b), [5, 6, 9, 10])
    st[10] = 2
    assert.deepEqual(I.pools(4, st), [])
})

test("islandSizes counts the squares joined to each number, numbers and dots alike", () => {
    const clues = [3, 0, 0, 0, 0, 0, 0, 0, 2]
    assert.deepEqual(I.islandSizes(3, clues, [0, 2, 2, 0, 0, 0, 0, 0, 0]), [3, 0, 0, 0, 0, 0, 0, 0, 1])
    // a dot at (1,2) joins the two numbers into one piece of five squares
    assert.deepEqual(I.islandSizes(3, clues, [0, 2, 2, 0, 0, 2, 0, 0, 0]), [5, 0, 0, 0, 0, 0, 0, 0, 5])
    // sea marks and unmarked squares break a piece
    assert.deepEqual(I.islandSizes(3, clues, [0, 1, 2, 0, 0, 2, 0, 0, 0]), [1, 0, 0, 0, 0, 0, 0, 0, 3])
})

test("autoMark walls finished islands and dots forced squares, and respects the options", () => {
    const clues = [1, 0, 0, 0, 0, 0, 0, 0, 0]
    const walled = I.autoMark(3, clues, new Array(9).fill(0), false, true, {})
    assert.deepEqual(walled, [0, 1, 0, 1, 0, 0, 0, 0, 0])
    assert.deepEqual(I.autoMark(3, clues, new Array(9).fill(0), true, false, {}), new Array(9).fill(0))
    assert.deepEqual(I.autoMark(3, clues, new Array(9).fill(0), false, false, {}), new Array(9).fill(0))
    // a 2 in the corner with one sea neighbour: the other square is the island's
    const two = I.autoMark(3, [2, 0, 0, 0, 0, 0, 0, 0, 0], [0, 1, 0, 0, 0, 0, 0, 0, 0], true, false, {})
    assert.equal(two[3], 2)
    // squares the player just changed are left alone
    assert.equal(I.autoMark(3, clues, new Array(9).fill(0), false, true, { 1: true })[1], 0)
    // a marked square is never overwritten
    const marked = new Array(9).fill(0); marked[1] = 2
    assert.equal(I.autoMark(3, clues, marked, false, true, {})[1], 2)
})

test("autoMark on a real puzzle only marks what the solution says", () => {
    const rnd = rng(31)
    for (let t = 0; t < 20; t++) {
        const p = I.generate(7, "easy", rnd)
        const out = I.autoMark(7, p.clues, I.zeros(7), true, true, {})
        out.forEach((m, i) => { if (m === 1) assert.equal(p.sol[i], 1); if (m === 2) assert.equal(p.sol[i], 0) })
    }
})

test("hint: flags a wrong mark first, then a forced square that matches the solution", () => {
    const rnd = rng(17)
    for (let t = 0; t < 9; t++) {
        const n = [5, 7, 9][t % 3], p = I.generate(n, ["easy", "medium", "hard"][t % 3], rnd)
        const st = I.zeros(n)
        const h0 = I.hint(n, p.clues, p.sol, st)
        assert.ok(h0.kind === "deduce" || h0.kind === "reveal")
        assert.equal(h0.val, p.sol[h0.cell], "hint " + h0.why)
        assert.equal(st[h0.cell], 0)
        // mark a square wrongly
        const bad = st.slice(), i = p.sol.findIndex((v, k) => v === 1 && !p.clues[k])
        bad[i] = 2
        assert.deepEqual(I.hint(n, p.clues, p.sol, bad), { kind: "wrong", cell: i })
        // a fully marked board has nothing left
        const full = p.sol.map((v, k) => v === 1 ? 1 : p.clues[k] ? 0 : 2)
        assert.equal(I.hint(n, p.clues, p.sol, full).kind, "done")
    }
})

test("hints alone, followed one after another, solve every puzzle", () => {
    const rnd = rng(41)
    for (const level of ["easy", "medium", "hard"]) {
        const p = I.generate(7, level, rnd), n = 7, st = I.zeros(n)
        for (let guard = 0; guard < 80 && !I.isSolved(n, p.clues, st); guard++) {
            const h = I.hint(n, p.clues, p.sol, st)
            assert.notEqual(h.kind, "wrong")
            if (h.kind === "done") break
            st[h.cell] = h.val === 1 ? 1 : 2
        }
        assert.equal(I.isSolved(n, p.clues, st), true, level)
    }
})

test("encode and decode round-trip", () => {
    const st = [0, 1, 2, 2, 1, 0]
    assert.deepEqual(I.decode(I.encode(st)), st)
    assert.equal(I.encode(st), "012210")
})

test("validGame accepts a saved game and rejects junk", () => {
    const p = I.generate(5, "easy", rng(9))
    const good = { n: 5, diff: "easy", clues: p.clues, sol: p.sol, st: "0".repeat(25), hist: ["0".repeat(25)], hints: 0, el: 12 }
    assert.equal(I.validGame(good, sizes), true)
    const bad = (patch) => I.validGame(Object.assign({}, good, patch), sizes)
    assert.equal(bad({ n: 6 }), false)
    assert.equal(bad({ diff: "insane" }), false)
    assert.equal(bad({ clues: p.clues.slice(1) }), false)
    assert.equal(bad({ sol: p.sol.map(() => 1) }), false)
    assert.equal(bad({ sol: p.sol.map(v => 1 - v) }), false)
    assert.equal(bad({ st: "4".repeat(25) }), false)
    assert.equal(bad({ st: "0".repeat(24) }), false)
    assert.equal(bad({ st: "x".repeat(25) }), false)
    assert.equal(bad({ hist: "012" }), false)
    assert.equal(bad({ hist: ["01"] }), false)
    assert.equal(bad({ clues: p.clues.map((c, i) => i === 0 ? -1 : c) }), false)
    const onNumber = good.clues.findIndex(c => c > 0)
    assert.equal(bad({ st: "0".repeat(onNumber) + "1" + "0".repeat(24 - onNumber) }), false)   // a mark on a number
})

test("display: only the player's marks count, so a tap passing through sea leaves no automatic mark behind", () => {
    const rnd = rng(31)
    let seen = 0
    for (let t = 0; t < 200 && seen < 5; t++) {
        const n = 7, p = I.generate(n, "easy", rnd), nb = I.nbrs(n)
        const start = I.display(n, p.clues, I.zeros(n), true, true)
        const c = p.clues.findIndex((k, i) => k === 2 && nb[i].filter(y => start[y] === 0 && !p.clues[y]).length === 2)
        if (c < 0) continue
        const open = nb[c].filter(y => start[y] === 0 && !p.clues[y]), partner = open.find(y => p.sol[y] === 0)
        const pm = I.zeros(n)
        pm[partner] = 1                                          // first tap: sea (wrong, on the way to a dot)
        const mid = I.display(n, p.clues, pm, true, true)
        assert.equal(mid[open.find(y => y !== partner)], 2)      // the other square is the only way to grow: auto dot
        pm[partner] = 2                                          // second tap: the dot
        const shown = I.display(n, p.clues, pm, true, true)
        shown.forEach((m, i) => assert.ok(!(m === 1 && p.sol[i] === 0) && !(m === 2 && p.sol[i] === 1), "wrong mark at " + i))
        assert.equal(I.islandSizes(n, p.clues, shown)[c], 2)
        seen++
    }
    assert.ok(seen > 0, "no puzzle with a 2 and two open neighbours found")
})

test("display: a square the player cleared (3) stays empty, and 3 shows as empty", () => {
    const clues = [1, 0, 0, 0, 0, 0, 0, 0, 0]
    const pm = [0, 3, 0, 0, 0, 0, 0, 0, 0]
    assert.equal(I.display(3, clues, pm, false, true)[1], 0)
    assert.equal(I.display(3, clues, [0, 0, 0, 0, 0, 0, 0, 0, 0], false, true)[1], 1)
    assert.equal(I.display(3, clues, [0, 0, 0, 0, 0, 0, 0, 0, 0], false, true)[3], 1)
})

test("the far rule counts a loose island piece an island can join as growth", () => {
    // found by the reviewer: a correct position that the far rule called a contradiction
    const n = 7, c = "0,3,0,1,0,2,0,0,0,0,0,0,0,0,0,0,0,4,0,0,0,0,0,0,0,0,0,0,0,0,4,0,0,0,0,0,0,0,3,0,0,0,0,0,0,0,0,0,0".split(",").map(Number)
    const v = "101010110111011010.11111.001000111110100011111111".split("").map(x => x === "." ? -1 : +x)
    assert.ok(!I.step(n, c, v, 2).bad)
    const r = I.solve(n, c, 2, true, 2, 5000)
    assert.equal(r.count, 2)
    assert.equal(I.solve(n, c, 1, true, 2, 5000).count, 2)
})

test("generator: the island sizes are mixed, with few islands of 1", () => {
    const rnd = rng(55)
    for (const [n, level, big] of [[7, "easy", 3], [7, "medium", 4], [7, "hard", 4], [9, "medium", 4]]) {
        const sizesSeen = {}
        for (let t = 0; t < 3; t++) I.generate(n, level, rnd).clues.forEach(k => { if (k) sizesSeen[k] = (sizesSeen[k] || 0) + 1 })
        const total = Object.values(sizesSeen).reduce((a, b) => a + b, 0), bigger = Object.keys(sizesSeen).filter(k => +k >= 3).reduce((a, k) => a + sizesSeen[k], 0)
        assert.ok(Math.max(...Object.keys(sizesSeen).map(Number)) >= big, n + " " + level + " " + JSON.stringify(sizesSeen))
        assert.ok(bigger / total >= 0.25, n + " " + level + " " + JSON.stringify(sizesSeen))
        assert.ok((sizesSeen[1] || 0) / total <= 0.25, n + " " + level + " too many 1s " + JSON.stringify(sizesSeen))
    }
})

test("generator: always ends, even with an odd random source", () => {
    for (const rnd of [() => 0, () => 0.999999, () => 0.5]) for (const level of ["easy", "hard"]) {
        const p = I.generate(5, level, rnd)
        assert.equal(p.n, 5)
    }
})
