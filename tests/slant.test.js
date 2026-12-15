const test = require("node:test")
const assert = require("node:assert")
const L = require("./run.js").load("Slant")
const GS = require("./run.js").load("GameSave")

function seeded(seed) { let s = seed >>> 0; return () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296 } }
function nodesOf(n) { return Array.from({ length: n * n }, (_, i) => i) }

test("random fills are loop free and every clue counts the touching diagonals", () => {
    for (const n of L.SIZES) for (let k = 0; k < 20; k++) {
        const cells = L.randomFill(n, seeded(k * 7 + n))
        const a = L.analyze(n, L.cluesOf(n, cells), cells)
        assert.ok(a.solved, "full fill meets all its own clues")
        assert.ok(a.loop.every(x => !x))
        a.cnt.forEach((c, p) => assert.ok(c >= 0 && c <= 4))
    }
})

test("analyze finds a loop: a diamond of four diagonals", () => {
    // 2 x 2 block: / \ over \ /  forms a diamond around the middle point
    const n = 5, cells = L.zeros(n * n)
    cells[0] = 2; cells[1] = 1; cells[n] = 1; cells[n + 1] = 2
    const a = L.analyze(n, new Array((n + 1) * (n + 1)).fill(-1), cells)
    assert.deepStrictEqual([0, 1, n, n + 1].map(i => a.loop[i]), [true, true, true, true])
    cells[n + 1] = 1
    const b = L.analyze(n, new Array((n + 1) * (n + 1)).fill(-1), cells)
    assert.ok(b.loop.every(x => !x))
})

test("analyze: a full board with a loop is not solved even if the numbers match", () => {
    const n = 5, sol = L.randomFill(n, seeded(3)), clues = L.cluesOf(n, sol)
    assert.ok(L.analyze(n, clues, sol).solved)
    const wrong = sol.slice(); wrong[0] = 3 - wrong[0]
    assert.ok(!L.analyze(n, clues, wrong).solved)
    const half = sol.slice(); half[7] = 0
    assert.ok(!L.analyze(n, clues, half).solved)
})

test("generated puzzles have exactly one solution, and it is the stored one", () => {
    for (const [n, diff] of [[5, "easy"], [5, "medium"], [5, "hard"], [8, "easy"], [8, "medium"], [8, "hard"], [10, "easy"], [10, "hard"]]) {
        for (let k = 0; k < 3; k++) {
            const p = L.generate(n, diff, seeded(k * 31 + n))
            const r = L.countSolutions(n, p.clues, 1e6)
            assert.strictEqual(r.count, 1, `${n} ${diff} unique`)
            assert.deepStrictEqual(r.sol, p.sol)
            assert.ok(L.validSolution(n, p.clues, p.sol))
            assert.ok(p.clues.some(c => c < 0), "some clues were removed")
        }
    }
})

test("difficulty means the solver it needs: easy by counting, medium needs the loop rule", () => {
    let mediumNeedsLoop = 0
    for (let k = 0; k < 6; k++) {
        const e = L.generate(8, "easy", seeded(k + 100)), m = L.generate(8, "medium", seeded(k + 200))
        assert.ok(L.solvable(8, e.clues, 1))
        assert.ok(L.solvable(8, m.clues, 2))
        if (!L.solvable(8, m.clues, 1)) mediumNeedsLoop++
    }
    assert.ok(mediumNeedsLoop > 0)
    // harder puzzles keep fewer clues
    const count = p => p.clues.filter(c => c >= 0).length
    let easy = 0, hard = 0
    for (let k = 0; k < 4; k++) { easy += count(L.generate(8, "easy", seeded(k + 5))); hard += count(L.generate(8, "hard", seeded(k + 5))) }
    assert.ok(hard < easy)
})

test("the solver rejects a puzzle with two solutions and one with none", () => {
    const n = 5, none = new Array(36).fill(-1)
    assert.strictEqual(L.countSolutions(n, none).count, 2)           // no clues: many solutions
    const bad = none.slice(); bad[0] = 2                              // a corner point touches at most one diagonal
    assert.strictEqual(L.countSolutions(n, bad).count, 0)
})

test("autoFill on an empty board fills 0s, 4s and edge/corner clues only", () => {
    const n = 5, P = 6, clues = new Array(P * P).fill(-1), cells = L.zeros(n * n)
    clues[2 * P + 2] = 4                         // inner 4: all four cells touch it
    const a = L.autoFill(n, clues, cells, -1)
    assert.deepStrictEqual([1 * n + 1, 1 * n + 2, 2 * n + 1, 2 * n + 2].map(i => a[i]), [1, 2, 2, 1])
    assert.strictEqual(a.filter(x => x).length, 4)
    const c2 = new Array(P * P).fill(-1); c2[0] = 0; c2[3] = 2       // corner 0, edge 2
    const b = L.autoFill(n, c2, cells, -1)
    assert.strictEqual(b[0], 2)                                       // corner 0: the cell points away ("/")
    assert.deepStrictEqual([b[2], b[3]], [2, 1])                      // edge point 3 touched by cell 2 ("/") and cell 3 ("\")
    const c3 = new Array(P * P).fill(-1); c3[2 * P + 2] = 2
    assert.ok(L.autoFill(n, c3, cells, -1).every(x => x === 0))      // a 2 in the middle forces nothing
    const skipped = L.autoFill(n, clues, cells, 1 * n + 1)
    assert.strictEqual(skipped[1 * n + 1], 0)
})

test("autoFill never contradicts the solution of a real puzzle", () => {
    for (let k = 0; k < 10; k++) {
        const p = L.generate(8, "medium", seeded(k + 40))
        let cells = L.zeros(64)
        for (let r = 0; r < 4; r++) cells = L.autoFill(8, p.clues, cells, -1)
        cells.forEach((v, i) => { if (v) assert.strictEqual(v, p.sol[i]) })
    }
})

test("hints: wrong marks first, then forced cells that match the solution, finally a reveal", () => {
    const n = 5, p = L.generate(n, "easy", seeded(9))
    let cells = L.zeros(25)
    const h0 = L.hint(n, p.clues, p.sol, cells)
    assert.ok(["met", "needs", "loop", "reveal"].includes(h0.kind))
    assert.strictEqual(h0.v, p.sol[h0.cell])
    cells[3] = 3 - p.sol[3]
    const w = L.hint(n, p.clues, p.sol, cells)
    assert.deepStrictEqual([w.kind, w.cell], ["wrong", 3])
    // following the hints solves the puzzle
    cells = L.zeros(25)
    for (let i = 0; i < 25; i++) {
        const h = L.hint(n, p.clues, p.sol, cells)
        assert.notStrictEqual(h.kind, "none")
        assert.strictEqual(cells[h.cell], 0)
        cells[h.cell] = h.v
    }
    assert.ok(L.analyze(n, p.clues, cells).solved)
    assert.strictEqual(L.hint(n, p.clues, p.sol, cells).kind, "none")
})

test("a loop hint names the cell that cannot take the closing diagonal", () => {
    const n = 5, clues = new Array(36).fill(-1), cells = L.zeros(25), sol = new Array(25).fill(1)
    cells[0] = 2; cells[1] = 1; cells[n] = 1                 // three sides of a diamond, the fourth cell (n+1) must be "\"
    sol[0] = 2; sol[1] = 1; sol[n] = 1
    const h = L.hint(n, clues, sol, cells)
    assert.deepStrictEqual([h.kind, h.cell, h.v], ["loop", n + 1, 1])
})

test("strokeDir reads the direction of a pen stroke", () => {
    const line = (x0, y0, x1, y1) => [[{ x: x0, y: y0 }, { x: (x0 + x1) / 2, y: (y0 + y1) / 2 }, { x: x1, y: y1 }]]
    assert.strictEqual(L.strokeDir(line(10, 10, 90, 90), 100), 1)
    assert.strictEqual(L.strokeDir(line(90, 90, 10, 10), 100), 1)
    assert.strictEqual(L.strokeDir(line(90, 10, 10, 90), 100), 2)
    assert.strictEqual(L.strokeDir(line(10, 90, 90, 10), 100), 2)
    assert.strictEqual(L.strokeDir(line(10, 50, 90, 55), 100), 0)       // flat
    assert.strictEqual(L.strokeDir(line(50, 10, 55, 90), 100), 0)       // upright
    assert.strictEqual(L.strokeDir(line(50, 50, 60, 60), 100), 0)       // too short
    assert.strictEqual(L.strokeDir([], 100), 0)
})

test("saved games: junk is rejected by validSolution and GameSave.parse", () => {
    const p = L.generate(5, "easy", seeded(1))
    assert.ok(L.validSolution(5, p.clues, p.sol))
    assert.ok(!L.validSolution(5, p.clues, p.sol.map((v, i) => i === 0 ? 3 - v : v)))
    assert.ok(!L.validSolution(5, p.clues, p.sol.slice(1)))
    assert.ok(!L.validSolution(5, p.clues.slice(1), p.sol))
    assert.ok(!L.validSolution(5, p.clues.map((c, i) => i === 0 ? 9 : c), p.sol))
    assert.ok(!L.validSolution(5, null, null))
    const loopy = new Array(25).fill(1); loopy[0] = 2; loopy[1] = 1; loopy[5] = 1; loopy[6] = 2
    assert.ok(!L.validSolution(5, L.cluesOf(5, loopy), loopy))
    const check = o => L.SIZES.includes(o.n) && L.validSolution(o.n, o.clues, o.sol) && GS.isArr(o.cells, o.n * o.n)
    assert.ok(GS.parse(JSON.stringify({ n: 5, clues: p.clues, sol: p.sol, cells: L.zeros(25) }), check))
    assert.strictEqual(GS.parse("{junk", check), null)
    assert.strictEqual(GS.parse(JSON.stringify({ n: 7, clues: p.clues, sol: p.sol, cells: L.zeros(25) }), check), null)
    assert.strictEqual(GS.parse(JSON.stringify({ n: 5, clues: p.clues, sol: p.sol, cells: [1] }), check), null)
    assert.strictEqual(GS.parse("", check), null)
})

test("step() works within a time budget and finishes the puzzle over several calls", () => {
    const st = L.start(10, "hard", seeded(77))
    let calls = 0
    while (!L.step(st, 1)) calls++
    assert.ok(L.countSolutions(10, st.clues, 1e6).count === 1)
    assert.ok(calls >= 1)
})
