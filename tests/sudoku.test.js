const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const S = load("Sudoku")

// Seeded random source so the generated puzzles are reproducible.
function rng(seed) {
    let s = seed >>> 0
    return () => (s = (s * 1664525 + 1013904223) >>> 0) / 4294967296
}

function givens(puz) { return puz.filter(v => v !== 0).length }

function isValidGrid(g) {
    const ok = arr => arr.slice().sort().join() === "1,2,3,4,5,6,7,8,9"
    for (let i = 0; i < 9; i++) {
        const row = [], col = [], box = []
        for (let k = 0; k < 9; k++) {
            row.push(g[i * 9 + k])
            col.push(g[k * 9 + i])
            box.push(g[(Math.floor(i / 3) * 3 + Math.floor(k / 3)) * 9 + (i % 3) * 3 + k % 3])
        }
        if (!ok(row) || !ok(col) || !ok(box)) return false
    }
    return true
}

test("count: a solved grid has exactly one solution", () => {
    const { sol } = S.generate(40, rng(7))
    assert.equal(S.count(sol.slice(), 2), 1)
})

test("count: an empty grid has many solutions, capped by the limit", () => {
    assert.equal(S.count(new Array(81).fill(0), 2), 2)
})

test("count: a blank cell with no legal digit makes the grid unsolvable", () => {
    // Row 0 holds 1-8 in columns 1-8 and column 0 holds a 9 lower down, so cell 0 has no candidate left.
    const g = new Array(81).fill(0)
    for (let c = 1; c <= 8; c++) g[c] = c
    g[9] = 9
    assert.equal(S.count(g, 2), 0)
})

test("generate: full solution is a valid sudoku and the puzzle is a subset of it", () => {
    const { sol, puz } = S.generate(32, rng(11))
    assert.equal(sol.length, 81)
    assert.ok(isValidGrid(sol), "solution rows, columns and boxes each hold 1-9")
    for (let i = 0; i < 81; i++) if (puz[i] !== 0) assert.equal(puz[i], sol[i], `given ${i} matches the solution`)
})

test("generate: the puzzle has a unique solution", () => {
    for (const seed of [1, 2, 5, 8]) {
        const { puz } = S.generate(32, rng(seed))
        assert.equal(S.count(puz.slice(), 2), 1, `seed ${seed}`)
    }
})

test("generate: givens per level (easy 40, medium 32, hard 27) are at or just above the target", () => {
    const levels = { easy: 40, medium: 32, hard: 27 }
    for (const [name, target] of Object.entries(levels)) {
        for (const seed of [21, 22, 23]) {
            const { puz } = S.generate(target, rng(seed))
            const g = givens(puz)
            assert.ok(g >= target, `${name}: ${g} givens, expected at least ${target}`)
            assert.ok(g <= target + 6, `${name}: ${g} givens, expected at most ${target + 6}`)
        }
    }
})

test("generate: runs without a random source (Math.random fallback)", () => {
    const { sol, puz } = S.generate(40)
    assert.ok(isValidGrid(sol))
    assert.equal(S.count(puz.slice(), 2), 1)
})

test("generate: a few independent runs all give unique puzzles", () => {
    for (let i = 0; i < 3; i++) {
        const { puz } = S.generate(36)
        assert.equal(S.count(puz.slice(), 2), 1)
    }
})

test("solved: true for the solution, false for a broken grid", () => {
    const { sol, puz } = S.generate(32, rng(31))
    assert.equal(S.solved(sol.slice(), sol), true)
    const broken = sol.slice()
    broken[40] = broken[40] === 1 ? 2 : 1
    assert.equal(S.solved(broken, sol), false)
    assert.equal(S.solved(puz.slice(), sol), false, "a puzzle with blanks is not solved")
    assert.equal(S.solved(sol.slice(0, 80), sol), false, "wrong length is not solved")
})

test("dropNotes clears the cell and removes the digit from its row, column and box only", () => {
    const S = load("Sudoku")
    const n = S.dropNotes(new Array(81).fill(0x3fe), 10, 5)
    assert.equal(n[10], 0)
    for (const i of [9, 11, 1, 19, 73, 0, 2, 18, 20]) assert.equal(n[i] & 32, 0)
    for (const i of [30, 40, 22]) assert.equal(n[i] & 32, 32)
})

test("candidates lists every digit that fits an empty cell and nothing for filled cells", () => {
    const { puz } = S.generate(40, rng(7))
    const c = S.candidates(puz)
    assert.equal(c.length, 81)
    for (let i = 0; i < 81; i++) {
        if (puz[i]) { assert.equal(c[i], 0); continue }
        for (let v = 1; v <= 9; v++) {
            const g = puz.slice(); g[i] = v
            const r = Math.floor(i / 9), col = i % 9
            let clash = false
            for (let j = 0; j < 81; j++) if (j !== i && g[j] === v && (Math.floor(j / 9) === r || j % 9 === col || (Math.floor(j / 27) === Math.floor(r / 3) && Math.floor((j % 9) / 3) === Math.floor(col / 3)))) clash = true
            assert.equal(!!(c[i] & (1 << v)), !clash)
        }
    }
})

test("candidates of an empty grid is all nine digits everywhere", () => {
    assert.ok(S.candidates(new Array(81).fill(0)).every(m => m === 0x3fe))
})
