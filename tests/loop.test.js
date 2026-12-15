const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const L = load("Loop")

function rng(seed) {                       // small deterministic generator, so a failure can be repeated
    return function () { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296 }
}
const zeros = n => new Array(L.topo(n).E).fill(0)
// edge index of the horizontal / vertical edge next to dot (r, c)
const hE = (n, r, c) => r * n + c
const vE = (n, r, c) => (n + 1) * n + r * (n + 1) + c
function boxLoop(n, r0, c0, r1, c1) {      // the rectangle of cells r0..r1, c0..c1 as a loop
    const e = zeros(n)
    for (let c = c0; c <= c1; c++) { e[hE(n, r0, c)] = 1; e[hE(n, r1 + 1, c)] = 1 }
    for (let r = r0; r <= r1; r++) { e[vE(n, r, c0)] = 1; e[vE(n, r, c1 + 1)] = 1 }
    return e
}

test("topology: every edge has two dots, every cell four edges", () => {
    const t = L.topo(5)
    assert.equal(t.E, 60)
    assert.equal(t.nd, 36)
    t.cellE.forEach(s => assert.equal(new Set(s).size, 4))
    assert.equal(t.dotE[0].length, 2)             // corner
    assert.equal(t.dotE[1].length, 3)             // side
    assert.equal(t.dotE[7].length, 4)             // inside
})

test("isSolved accepts one loop that matches the numbers and nothing else", () => {
    const n = 4, e = boxLoop(n, 1, 1, 2, 2)
    const clues = L.counts(n, e)
    assert.equal(L.isSolved(n, clues, e), true)
    const wrong = clues.slice(); wrong[5] = (wrong[5] + 1) % 4
    assert.equal(L.isSolved(n, wrong, e), false)               // a number is off
    const two = boxLoop(n, 0, 0, 0, 0).map((v, i) => v || boxLoop(n, 2, 2, 3, 3)[i])
    assert.equal(L.isSolved(n, L.counts(n, two), two), false)  // two loops
    const open = e.slice(); open[hE(n, 1, 1)] = 0
    assert.equal(L.isSolved(n, clues.map(() => -1), open), false) // a gap
    assert.equal(L.isSolved(n, clues.map(() => -1), zeros(n)), false) // nothing drawn
    const branch = e.slice(); branch[hE(n, 1, 0)] = 1; branch[hE(n, 1, 3)] = 1
    assert.equal(L.isSolved(n, clues.map(() => -1), branch), false)
})

test("randomLoop makes a single loop with no spots where it touches itself", () => {
    const r = rng(7)
    for (const n of [5, 7, 10]) for (let k = 0; k < 40; k++) {
        const e = L.randomLoop(n, r)
        assert.equal(L.isSolved(n, new Array(n * n).fill(-1), e), true)
        const lines = e.reduce((a, b) => a + b, 0)
        assert.ok(lines >= 8)
    }
})

test("solver counts solutions: an empty 2x2 grid has several, a numbered one exactly one", () => {
    assert.ok(L.solve(2, [-1, -1, -1, -1], 2, true).count === 2)
    assert.equal(L.solve(2, [2, 2, 2, 2], 2, true).count, 1)
    assert.equal(L.solve(2, [3, 3, 3, 3], 2, true).count, 0)    // impossible numbers
    const guess = L.solve(2, [-1, -1, -1, -1], 2, false)         // forced rules alone cannot decide it
    assert.equal(guess.count, 0)
    assert.equal(guess.stuck, true)
})

test("propagate only ever sets edges the solution has (sound), and detects contradictions", () => {
    const r = rng(11)
    for (let k = 0; k < 30; k++) {
        const n = [5, 7][k % 2], sol = L.randomLoop(n, r), clues = L.counts(n, sol)
        const e = zeros(n)
        assert.equal(L.propagate(L.topo(n), clues, e), true)
        e.forEach((v, i) => { if (v) assert.equal(v === 1, sol[i] === 1) })
    }
    const n = 3, bad = [0, -1, -1, -1, -1, -1, -1, -1, 3]       // a 3 in the corner with a 0 beside it is fine, two 0s around a 3 is not
    bad[1] = 0; bad[3] = 0; bad[0] = 3
    assert.equal(L.propagate(L.topo(n), bad, zeros(n)), false)
})

for (const level of ["easy", "medium", "hard"]) {
    test("generated " + level + " puzzles have exactly one solution, found by the full solver", () => {
        const r = rng(level.length * 101)
        for (const n of [5, 7, 10]) for (let k = 0; k < (n === 10 ? 3 : 6); k++) {
            const p = L.generate(n, level, r)
            assert.equal(p.clues.length, n * n)
            assert.equal(L.isSolved(n, p.clues, p.sol), true)
            const s = L.solve(n, p.clues, 2, true, 1e6)
            assert.equal(s.count, 1)
            assert.deepEqual(s.sol.map(v => v === 1 ? 1 : 0), p.sol)
            if (level !== "hard") {                                // easy and medium need no guessing
                const f = L.solve(n, p.clues, 2, false)
                assert.equal(f.count, 1)
                assert.deepEqual(f.sol.map(v => v === 1 ? 1 : 0), p.sol)
            }
        }
    })
}

test("easy keeps more numbers than medium, hard fewer than easy", () => {
    const avg = level => { const r = rng(5); let t = 0; for (let k = 0; k < 8; k++) t += L.generate(7, level, r).clues.filter(v => v >= 0).length; return t / 8 }
    const e = avg("easy"), m = avg("medium"), h = avg("hard")
    assert.ok(e > m, e + " " + m)
    assert.ok(h < e, h + " " + e)
    assert.ok(e >= 0.65 * 49 - 1)
})

test("a 10x10 puzzle is made within a second on this machine, even on hard", () => {
    const r = rng(3)
    for (const level of ["easy", "medium", "hard"]) {
        const t0 = Date.now()
        L.generate(10, level, r)
        assert.ok(Date.now() - t0 < 1000, level)
    }
})

test("the sliced generator gives the same kind of puzzle as generate", () => {
    const g = L.generator(5, "medium", rng(9))
    while (!g.step(0)) { /* a zero budget works one number at a time */ }
    assert.equal(L.solve(5, g.puzzle.clues, 2, true).count, 1)
})

test("autoMark crosses around full numbers and zeros, and at dead ends and full dots", () => {
    const n = 3, clues = [-1, 0, -1, -1, -1, -1, -1, -1, -1]
    const e = L.autoMark(n, clues, zeros(n), true, false)
    assert.deepEqual(L.topo(n).cellE[1].map(i => e[i]), [2, 2, 2, 2])
    assert.equal(e.filter(v => v).length, 4)
    const off = L.autoMark(n, clues, zeros(n), false, false)
    assert.equal(off.filter(v => v).length, 0)
    // a full number: 1 has its line, so the rest is crossed
    const one = zeros(n); one[hE(n, 1, 1)] = 1
    const full = L.autoMark(n, [-1, -1, -1, -1, 1, -1, -1, -1, -1], one, true, false)
    assert.deepEqual(L.topo(n).cellE[4].map(i => full[i]), [1, 2, 2, 2])
    // a dot with two lines: the others are crossed; a corner whose one edge is crossed loses the other
    const d = zeros(n); d[hE(n, 1, 1)] = 1; d[vE(n, 1, 1)] = 1
    const dd = L.autoMark(n, clues.map(() => -1), d, false, true)
    assert.equal(dd[hE(n, 1, 0)], 2)
    assert.equal(dd[vE(n, 0, 1)], 2)
    const corner = zeros(n); corner[hE(n, 0, 0)] = 2
    assert.equal(L.autoMark(n, clues.map(() => -1), corner, false, true)[vE(n, 0, 0)], 2)
    // it never touches a mark that is already there
    const mark = zeros(n); mark[hE(n, 1, 1)] = 2; mark[hE(n, 2, 1)] = 1
    const kept = L.autoMark(n, [-1, -1, -1, -1, 0, -1, -1, -1, -1], mark, true, false)
    assert.equal(kept[hE(n, 2, 1)], 1)
})

test("mistakes finds lines that are not in the solution and crosses over ones that are", () => {
    const n = 3, sol = boxLoop(n, 0, 0, 0, 1), e = zeros(n)
    assert.deepEqual(L.mistakes(sol, e), [])
    e[hE(n, 0, 0)] = 2                                           // a cross over a solution line
    e[hE(n, 3, 0)] = 1                                           // a line the solution does not have
    e[hE(n, 2, 0)] = 2                                           // a correct cross
    assert.deepEqual(L.mistakes(sol, e), [hE(n, 0, 0), hE(n, 3, 0)])
})

test("hint: wrong marks first, then a forced step, then a reveal", () => {
    const n = 3, sol = boxLoop(n, 0, 0, 0, 1), clues = L.counts(n, sol), e = zeros(n)
    e[hE(n, 3, 2)] = 1
    let h = L.hint(n, clues, sol, e)
    assert.equal(h.kind, "wrong"); assert.deepEqual(h.edges, [hE(n, 3, 2)])
    h = L.hint(n, clues, sol, zeros(n))
    assert.ok(h.kind === "cell" || h.kind === "dot")
    h.edges.forEach(i => assert.equal(sol[i] === 1, h.value === 1))     // what it says to do agrees with the solution
    const hh = L.hint(n, clues.map(() => -1), sol, zeros(n))
    assert.equal(hh.kind, "reveal")
    assert.equal(hh.value === 1, sol[hh.edges[0]] === 1)
    assert.equal(L.hint(n, clues, sol, sol.map(v => v ? 1 : 2)).kind, "done")
})

test("hints on real puzzles never lie, and following them to the end solves it", () => {
    const r = rng(21)
    for (let k = 0; k < 6; k++) {
        const n = 7, p = L.generate(n, ["easy", "medium", "hard"][k % 3], r), e = zeros(n)
        for (let guard = 0; guard < 400; guard++) {
            const h = L.hint(n, p.clues, p.sol, e)
            if (h.kind === "done") break
            h.edges.forEach(i => { assert.equal(h.value === 1, p.sol[i] === 1); e[i] = h.value })
        }
        assert.equal(L.isSolved(n, p.clues, e), true)
    }
})

// a stroke along the grid line y = 0 of a board with cell size 100, from x0 to x1
const along = (x0, x1, y) => { const p = []; for (let k = 0; k <= 8; k++) p.push({ x: x0 + (x1 - x0) * k / 8, y: y + (k % 2 ? 6 : -6) }); return p }

test("readStroke: a drag along several dots covers exactly those edges", () => {
    const n = 5
    assert.deepEqual(L.readStroke(n, 100, along(0, 300, 0), false), { kind: "run", edges: [hE(n, 0, 0), hE(n, 0, 1), hE(n, 0, 2)] })
    assert.deepEqual(L.readStroke(n, 100, along(300, 0, 0), true).edges, [hE(n, 0, 2), hE(n, 0, 1), hE(n, 0, 0)])
    // a stroke that turns a corner
    const turn = along(100, 300, 100).concat([{ x: 306, y: 150 }, { x: 304, y: 200 }, { x: 302, y: 250 }, { x: 300, y: 300 }])
    assert.deepEqual(L.readStroke(n, 100, turn, true).edges, [hE(n, 1, 1), hE(n, 1, 2), vE(n, 1, 3), vE(n, 2, 3)])
    // starting in the middle of an edge and ending at a dot still draws the edges it covered half of
    assert.deepEqual(L.readStroke(n, 100, along(40, 200, 200), true).edges, [hE(n, 2, 0), hE(n, 2, 1)])
    // a fast stroke with few points does not skip edges
    assert.deepEqual(L.readStroke(n, 100, [{ x: 0, y: 3 }, { x: 400, y: -3 }], false).edges.length, 4)
})

test("readStroke: a diagonal or a short drag across an edge is not a run", () => {
    const n = 5
    assert.equal(L.readStroke(n, 100, [{ x: 0, y: 0 }, { x: 100, y: 100 }, { x: 200, y: 200 }], false).kind, "none")
    assert.notEqual(L.readStroke(n, 100, [{ x: 50, y: 40 }, { x: 50, y: 60 }], false).kind, "run")
})

test("readStroke: taps pick the nearest edge and ignore the middle of a cell", () => {
    const n = 5
    assert.deepEqual(L.readStroke(n, 100, [{ x: 52, y: 8 }], false), { kind: "tap", edge: hE(n, 0, 0) })
    assert.deepEqual(L.readStroke(n, 100, [{ x: 192, y: 150 }, { x: 193, y: 151 }], true), { kind: "tap", edge: vE(n, 1, 2) })
    assert.deepEqual(L.readStroke(n, 100, [{ x: 250, y: 250 }], false), { kind: "none" })
    assert.deepEqual(L.readStroke(n, 100, [{ x: 900, y: 900 }], false), { kind: "none" })
    assert.deepEqual(L.readStroke(n, 100, [], false), { kind: "none" })
})

test("readStroke: a pen scribble clears, a short pen stroke across an edge crosses, a finger does neither", () => {
    const n = 5, scribble = []
    for (let k = 0; k < 14; k++) scribble.push({ x: 150 + (k % 2 ? 18 : -18), y: 300 + k * 3 })     // zigzag over the edge (1,3)-(2,3)... around x=150,y=300
    const s = L.readStroke(n, 100, scribble, true)
    assert.equal(s.kind, "clear")
    assert.equal(s.edge, hE(n, 3, 1))
    assert.notEqual(L.readStroke(n, 100, scribble, false).kind, "clear")
    const strike = L.readStroke(n, 100, [{ x: 150, y: 270 }, { x: 150, y: 330 }], true)
    assert.deepEqual(strike, { kind: "strike", edge: hE(n, 3, 1) })
    assert.equal(L.readStroke(n, 100, [{ x: 150, y: 270 }, { x: 150, y: 330 }], false).kind, "none")
})

test("saved games: encode/decode round trip, junk is rejected", () => {
    const e = [0, 1, 2, 1, 0]
    assert.deepEqual(L.decode(L.encode(e), 5), e)
    assert.equal(L.decode("0120", 5), null)
    assert.equal(L.decode("01a20", 5), null)
    assert.equal(L.decode(null, 5), null)
    const n = 5, p = L.generate(n, "easy", rng(1))
    const good = { n: n, diff: "easy", clues: p.clues, sol: p.sol, e: L.encode(zeros(n)), hist: [L.encode(zeros(n))], hints: 0 }
    const sizes = [5, 7, 10]
    assert.equal(L.validGame(good, sizes), true)
    assert.equal(L.validGame(null, sizes), false)
    assert.equal(L.validGame(Object.assign({}, good, { n: 6 }), sizes), false)
    assert.equal(L.validGame(Object.assign({}, good, { diff: "x" }), sizes), false)
    assert.equal(L.validGame(Object.assign({}, good, { clues: p.clues.slice(1) }), sizes), false)
    assert.equal(L.validGame(Object.assign({}, good, { clues: p.clues.map(() => 9) }), sizes), false)
    assert.equal(L.validGame(Object.assign({}, good, { sol: zeros(n) }), sizes), false)      // not a loop
    const off = p.clues.slice(); const i = off.findIndex(v => v >= 0); off[i] = (off[i] + 1) % 4
    assert.equal(L.validGame(Object.assign({}, good, { clues: off }), sizes), false)        // numbers do not fit the solution
    assert.equal(L.validGame(Object.assign({}, good, { e: "012" }), sizes), false)
    assert.equal(L.validGame(Object.assign({}, good, { hist: ["x"] }), sizes), false)
    assert.equal(L.validGame(Object.assign({}, good, { hist: "no" }), sizes), false)
})

test("readStroke: a tap 36% of a cell off an edge still hits it, 45% does not", () => {
    const n = 5
    assert.deepEqual(L.readStroke(n, 100, [{ x: 50, y: 36 }], false), { kind: "tap", edge: hE(n, 0, 0) })
    assert.deepEqual(L.readStroke(n, 100, [{ x: 150, y: 50 }, { x: 150, y: 50 }], true).kind, "none")
})
