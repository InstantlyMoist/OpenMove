const test = require("node:test")
const assert = require("node:assert")
const { load } = require("./run.js")
const H = load("HintsGrid")
const Sudoku = load("Sudoku")
const fs = require("node:fs")
const path = require("node:path")
// libraries without an export guard: evaluate them and pick out generate()
function loadGen(name) {
    const src = fs.readFileSync(path.join(__dirname, "..", "rmshell", "qml", name + ".js"), "utf8").replace(/^\s*\.pragma library[^\n]*\n?/, "")
    return new Function(src + "\nreturn { generate: generate }")()
}
const Calc = loadGen("Calcudoku")
const Fut = loadGen("FutoshikiLib")
const Sky = loadGen("SkyscrapersLib")
const Kak = loadGen("Kakuro")

// follow hints to the end of a puzzle, applying each one; every hint must be correct
function follow(step, apply, maxSteps) {
    const kinds = {}
    for (let k = 0; k < maxSteps; k++) {
        const h = step()
        kinds[h.kind] = (kinds[h.kind] || 0) + 1
        if (h.kind === "none") break
        apply(h)
    }
    return kinds
}

test("sudoku: naked single on a hand-built grid with its reason", () => {
    const sol = Sudoku.generate(40).sol
    const vals = sol.slice(); const given = vals.map(() => 1)
    vals[40] = 0; given[40] = 0
    const h = H.sudoku(vals, sol, given, -1)
    assert.equal(h.kind, "single"); assert.deepEqual(h.cells, [40]); assert.equal(h.v, sol[40])
    assert.match(h.text, /^Only \d fits here: 1-9 minus its row, column and box$/)
})

test("sudoku: following hints solves the puzzle, every hint is correct", () => {
    for (let t = 0; t < 5; t++) {
        const g = Sudoku.generate(30)
        const vals = g.puz.slice(), sol = g.sol
        const kinds = follow(() => H.sudoku(vals, sol, g.puz, -1), h => { assert.equal(sol[h.cells[0]], h.v); vals[h.cells[0]] = h.v }, 90)
        assert.deepEqual(vals, sol)
        assert.ok(kinds.single > 0)
    }
})

test("sudoku: wrong entry is reported once nothing else is forced", () => {
    const g = Sudoku.generate(36)
    const e = g.puz.findIndex(x => !x), wrong = (g.sol[e] % 9) + 1
    const full = g.sol.slice(); full[e] = wrong
    const w = H.sudoku(full, g.sol, g.puz, -1)
    // the wrong cell is the only unsolved one: it is "single" with a wrong-prefix, or "wrong"
    assert.deepEqual(w.cells, [e]); assert.match(w.text, /wrong/)
    const part = g.puz.slice(); part[e] = wrong
    const h = H.sudoku(part, g.sol, g.puz, -1)
    assert.ok(h.v === undefined || h.v === g.sol[h.cells[0]])
})

test("sudoku: hidden singles are found", () => {
    let seen = false
    for (let t = 0; t < 8 && !seen; t++) {
        const g = Sudoku.generate(24), vals = g.puz.slice()
        for (let k = 0; k < 90; k++) {
            const h = H.sudoku(vals, g.sol, g.puz, -1)
            if (h.kind === "hidden") { seen = true; assert.equal(h.v, g.sol[h.cells[0]]); assert.match(h.text, /Only this square in its (row|column|box) can be/); break }
            if (h.kind === "none") break
            vals[h.cells[0]] = h.v
        }
    }
    assert.ok(seen)
})

test("killer: cage sum single and full follow", () => {
    const s = Sudoku.generate(81).sol
    const cages = [], cage = []
    for (let r = 0; r < 9; r++) for (let c = 0; c < 9; c += 2) {
        const cells = c < 8 ? [r * 9 + c, r * 9 + c + 1] : [r * 9 + c]
        cells.forEach(x => cage[x] = cages.length)
        cages.push({ cells, sum: cells.reduce((a, x) => a + s[x], 0) })
    }
    const none = s.map(() => false)
    const vals = s.slice(); vals[10] = 0
    const h = H.killer(vals, s, none, cages, cage, -1)
    assert.equal(h.cells[0], 10); assert.equal(h.v, s[10]); assert.match(h.text, /cage/)
    const v2 = s.map((x, i) => i % 3 === 0 ? 0 : x)
    follow(() => H.killer(v2, s, none, cages, cage, -1), hh => { assert.equal(hh.v, s[hh.cells[0]]); v2[hh.cells[0]] = hh.v }, 90)
    assert.deepEqual(v2, s)
})

test("calcudoku: hints follow to a solved grid and are correct", () => {
    for (let t = 0; t < 5; t++) {
        const n = 5, p = Calc.generate(n), cageOf = []
        p.cages.forEach((cg, k) => cg.cells.forEach(c => cageOf[c] = k))
        const vals = new Array(n * n).fill(0)
        follow(() => H.calcudoku(n, p.cages, cageOf, vals, p.sol, -1), h => { assert.equal(p.sol[h.cells[0]], h.v); vals[h.cells[0]] = h.v }, 60)
        assert.deepEqual(vals, p.sol)
    }
})

test("futoshiki: hints follow to a solved grid and are correct", () => {
    for (let t = 0; t < 4; t++) {
        const p = Fut.generate(5)
        const vals = p.givens.slice()
        follow(() => H.futoshiki(5, p.givens, p.H, p.V, vals, p.sol, -1), h => { assert.equal(p.sol[h.cells[0]], h.v); vals[h.cells[0]] = h.v }, 40)
        assert.deepEqual(vals, p.sol)
    }
})

test("skyscrapers: hints are forced by the clues; mistake check", () => {
    for (let t = 0; t < 4; t++) {
        const p = Sky.generate(5)
        const vals = new Array(25).fill(0)
        follow(() => H.skyscrapers(5, p.clues, vals, p.sol, -1), h => { assert.equal(p.sol[h.cells[0]], h.v); vals[h.cells[0]] = h.v }, 40)
        assert.deepEqual(vals, p.sol)
    }
    const p = Sky.generate(4), vals = p.sol.slice(); vals[0] = (p.sol[0] % 4) + 1
    const h = H.skyscrapers(4, p.clues, vals, p.sol, -1)
    assert.deepEqual(h.cells, [0]); assert.match(h.text, /wrong/)
})

test("skyscrapers: a clue of 1 puts the tallest tower first", () => {
    const clues = new Array(16).fill(0); clues[2 * 4 + 1] = 1      // row 1 seen from the left: 1
    const sol = [1,2,3,4, 4,3,2,1, 2,1,4,3, 3,4,1,2]
    const h = H.skyscrapers(4, clues, new Array(16).fill(0), sol, 4)
    assert.equal(h.cells[0], 4); assert.equal(h.v, 4); assert.match(h.text, /clue of 1/)
})

test("kakuro: forced digits from run sums, reveal, mistake", () => {
    let puz = null
    for (let t = 0; t < 10 && !puz; t++) puz = Kak.generate(6)
    const vals = {}
    puz.cells.forEach((c, i) => { if (c.w) vals[i] = c.v })
    const first = puz.cells.findIndex(c => c.w)
    delete vals[first]
    const h = H.kakuro(puz, vals, [], -1)
    assert.equal(h.cells[0], first); assert.equal(h.v, puz.cells[first].v)
    const k = H.kakuro(puz, {}, [], -1)
    assert.ok(["single", "reveal"].includes(k.kind))
    assert.equal(puz.cells[k.cells[0]].v, k.v)
    const bad = H.kakuro(puz, vals, [first + 1], -1)
    assert.equal(bad.kind, "wrong")
})

test("binary: pair rule, quota rule, mistake, reveal", () => {
    const n = 6
    const sol = [0,1,0,1,1,0, 1,0,1,0,0,1, 0,1,1,0,1,0, 1,0,0,1,0,1, 0,1,1,0,0,1, 1,0,0,1,1,0]
    const given = new Array(36).fill(false)
    const cells = new Array(36).fill(-1)
    cells[3] = 1; cells[4] = 1                                   // row 0: _ _ _ 1 1 _ -> cell 2 and 5 are 0
    let h = H.binary(n, cells, sol, given)
    assert.equal(h.kind, "single"); assert.equal(h.v, sol[h.cells[0]]); assert.match(h.text, /Two 1s/)
    const q = new Array(36).fill(-1); q[0] = 0; q[2] = 0; q[5] = 0 // row 0 has three 0s: the rest are 1s
    h = H.binary(n, q, sol, given)
    assert.equal(h.kind, "single"); assert.equal(h.v, 1)
    const w = new Array(36).fill(-1); w[7] = 1                   // sol[7] is 0
    h = H.binary(n, w, sol, given)
    assert.ok(h.kind === "wrong" || h.v === sol[h.cells[0]])
    h = H.binary(n, new Array(36).fill(-1), sol, given)
    assert.equal(h.v, sol[h.cells[0]])
})
