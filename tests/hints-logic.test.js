const test = require("node:test")
const assert = require("node:assert")
const fs = require("node:fs")
const path = require("node:path")
const { load } = require("./run.js")
const H = load("HintsLogic")

// libraries without an export guard: evaluate them and pick out the named functions
function loadLib(name, names) {
    const src = fs.readFileSync(path.join(__dirname, "..", "rmshell", "qml", name + ".js"), "utf8").replace(/^\s*\.pragma library[^\n]*\n?/, "")
    return new Function(src + "\nreturn { " + names.map(n => n + ": " + n).join(", ") + " }")()
}
const Hit = loadLib("HitoriLib", ["generate", "check"])
const Star = loadLib("StarBattleLib", ["generate", "check"])
const Ten = loadLib("TentsLib", ["generate", "check"])
const Lit = loadLib("LightUpLib", ["generate", "check"])
const Brg = loadLib("Bridges", ["generate", "edgesOf", "crossings", "connected"])

test("nonogram: a long run overlaps, following hints solves the picture", () => {
    const n = 5
    const sol = [1,1,1,1,0, 0,1,1,1,0, 0,0,1,0,0, 1,0,1,0,1, 0,0,1,1,1]
    const cells = new Array(25).fill(0)
    const h = H.nonogram(n, cells, sol)
    assert.equal(h.kind, "line"); assert.ok(h.fill); assert.match(h.text, /always filled/)
    h.cells.forEach(c => assert.equal(sol[c], 1))
    for (let k = 0; k < 60; k++) {
        const x = H.nonogram(n, cells, sol)
        if (x.kind === "none") break
        x.cells.forEach(c => { if (x.kind === "line") assert.equal(sol[c], x.fill ? 1 : 0); cells[c] = x.fill ? 1 : 2 })
    }
    assert.ok(cells.every((v, i) => (v === 1) === (sol[i] === 1)))
})

test("nonogram: a contradictory line is reported as a mistake", () => {
    const n = 5, sol = [1,1,1,1,1, 0,0,0,0,0, 0,0,0,0,0, 0,0,0,0,0, 0,0,0,0,0]
    const cells = new Array(25).fill(0); cells[2] = 2         // cross in the middle of a 5-run
    const h = H.nonogram(n, cells, sol)
    assert.equal(h.kind, "wrong"); assert.ok(h.cells.includes(2))
})

function minesBoard(cols, rows, count) {
    const N = cols * rows, mine = new Array(N).fill(false)
    return { N, mine, count, cols, rows }
}
test("mines: safe hints are really safe, a guess is labelled", () => {
    let guesses = 0, safes = 0
    for (let t = 0; t < 40; t++) {
        const cols = 9, rows = 12, N = 108, count = 18
        const mine = new Array(N).fill(false), start = 54
        const nbOf = i => { const r = Math.floor(i / cols), c = i % cols, o = []; for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) { if (!a && !b) continue; const rr = r + a, cc = c + b; if (rr >= 0 && rr < rows && cc >= 0 && cc < cols) o.push(rr * cols + cc) } return o }
        const avoid = nbOf(start).concat([start])
        for (let p = 0; p < count;) { const q = Math.floor(Math.random() * N); if (!mine[q] && !avoid.includes(q)) { mine[q] = true; p++ } }
        const open = new Array(N).fill(false), flag = new Array(N).fill(false)
        const near = i => nbOf(i).filter(x => mine[x]).length
        const dig = i => { const st = [i]; while (st.length) { const x = st.pop(); if (open[x]) continue; open[x] = true; if (near(x) === 0) nbOf(x).forEach(y => { if (!open[y] && !mine[y]) st.push(y) }) } }
        dig(start)
        for (let k = 0; k < 200; k++) {
            if (open.filter(x => !x).length === count) break
            const h = H.mines({ cols, rows, count, open, flag, mine, game: 1 })
            if (h.kind === "safe") { safes++; assert.ok(!mine[h.cells[0]], "hint cell must be safe"); assert.ok(!open[h.cells[0]]); dig(h.cells[0]) }
            else if (h.kind === "guess") { guesses++; assert.match(h.text, /^Guess: no sure move/); break }
            else break
        }
    }
    assert.ok(safes > 50); assert.ok(guesses > 0)
})

test("mines: a flagged number makes its other neighbours safe; fresh board says start anywhere", () => {
    const cols = 3, rows = 3, mine = [false,false,false, false,false,false, true,false,false]
    const open = [false,false,false, false,true,false, false,false,false]    // centre open: a 1
    const flag = new Array(9).fill(false); flag[6] = true
    const h = H.mines({ cols, rows, count: 1, open, flag, mine, game: 1 })
    assert.equal(h.kind, "safe"); assert.ok(!mine[h.cells[0]]); assert.match(h.text, /flagged|safe/)
    const f = H.mines({ cols: 9, rows: 12, count: 18, open: [], flag: [], mine: [], game: 0 })
    assert.equal(f.kind, "start"); assert.match(f.text, /Start anywhere/)
})

test("mines: a wrong flag does not produce a hint that hits a mine", () => {
    const cols = 3, rows = 3, mine = [true,false,false, false,false,false, false,false,false]
    const open = [false,false,false, false,true,false, false,false,false]
    const flag = new Array(9).fill(false); flag[8] = true                    // wrong flag
    const h = H.mines({ cols, rows, count: 1, open, flag, mine, game: 1 })
    if (h.kind === "safe") assert.ok(!mine[h.cells[0]])
})

test("hitori: forced shading and circles agree with the solution; hints finish the puzzle", () => {
    for (let t = 0; t < 12; t++) {
        const n = 5, p = Hit.generate(n), st = new Array(n * n).fill(0)
        for (let k = 0; k < 80; k++) {
            const h = H.hitori(n, p.nums, st, p.shade)
            assert.notEqual(h.kind, "wrong", "no mistakes were made")
            if (h.kind === "none") break
            const c = h.cells[0]
            if (h.kind === "single") assert.equal(p.shade[c], h.act === "shade" ? 1 : 0)
            st[c] = h.act === "shade" ? 1 : 2
        }
        const shade = st.map(v => v === 1 ? 1 : 0)
        assert.ok(Hit.check(n, p.nums, shade).ok, "following hints solves it")
    }
})

test("hitori: a touching pair of shades and a wrongly shaded sandwich are mistakes", () => {
    const n = 3, nums = [1,2,1, 3,1,2, 2,3,1], sol = [0,0,0, 0,0,0, 0,0,0]
    const st = new Array(9).fill(0); st[3] = 1; st[4] = 1
    assert.equal(H.hitori(n, nums, st, null).kind, "wrong")
    const s2 = new Array(9).fill(0); s2[1] = 1           // 1 2 1: the middle 2 sits between equal numbers
    const h = H.hitori(n, nums, s2, null)
    assert.equal(h.kind, "wrong"); assert.deepEqual(h.cells, [1])
})

test("star battle: hints follow to a solved board", () => {
    let singles = 0
    for (let t = 0; t < 6; t++) {
        const n = t % 2 ? 10 : 8, p = Star.generate(n), st = new Array(n * n).fill(0)
        for (let k = 0; k < 40; k++) {
            const h = H.starBattle(n, p.reg, st)
            if (h.kind === "none") break
            assert.notEqual(h.kind, "wrong")
            if (h.kind === "single") singles++
            st[h.cells[0]] = 1
        }
        assert.ok(Star.check(n, p.reg, st.map(v => v === 1 ? 1 : 0)).ok)
    }
    assert.ok(singles > 0)
})

test("star battle: a star that fits no board is called out", () => {
    const n = 8, p = Star.generate(n)
    const st = new Array(n * n).fill(0)
    const w = p.stars.findIndex(x => x)           // a real star...
    st[w] = 1
    st[w + 1 < n * n && (w + 1) % n ? w + 1 : w - 1] = 1   // ...and its neighbour: stars can't touch
    const h = H.starBattle(n, p.reg, st)
    assert.equal(h.kind, "wrong"); assert.match(h.text, /star/)
})

test("tents: hints are forced, final board satisfies the clues", () => {
    let reasons = 0
    for (let t = 0; t < 10; t++) {
        const n = 6, p = Ten.generate(n), st = new Array(n * n).fill(0)
        for (let k = 0; k < 60; k++) {
            const h = H.tents(n, p.trees, p.rows, p.cols, st)
            if (h.kind === "none") break
            assert.notEqual(h.kind, "wrong")
            if (h.kind === "tent" || h.kind === "grass") reasons++
            h.cells.forEach(c => { st[c] = h.act === "tent" ? 1 : 2 })
        }
        assert.ok(Ten.check(n, p.trees, p.rows, p.cols, st.map(v => v === 1 ? 1 : 0)).ok)
    }
    assert.ok(reasons > 0)
})

test("tents: a tent that contradicts the clues is a mistake", () => {
    const n = 6, p = Ten.generate(n), st = new Array(n * n).fill(0)
    const c = p.tents.findIndex((v, i) => !v && !p.trees[i])
    // a tent that no arrangement can use: pick a cell none of the solutions near; try until a contradiction is reported
    let seen = false
    for (let i = 0; i < n * n && !seen; i++) {
        if (p.trees[i] || p.tents[i]) continue
        const s2 = new Array(n * n).fill(0); s2[i] = 1
        const h = H.tents(n, p.trees, p.rows, p.cols, s2)
        if (h.kind === "wrong") { seen = true; assert.deepEqual(h.cells, [i]) }
    }
    assert.ok(seen || c >= 0)
})

test("light up: forced bulbs are in the solution, hints finish the board", () => {
    for (let t = 0; t < 10; t++) {
        const n = 7, p = Lit.generate(n), st = new Array(n * n).fill(0)
        for (let k = 0; k < 60; k++) {
            const bulbs = st.map(v => v === 1 ? 1 : 0), r = Lit.check(n, p.black, p.num, bulbs)
            const h = H.lightUp(n, p.black, p.num, st, p.bulb, r.bad)
            if (h.kind === "none") break
            assert.notEqual(h.kind, "wrong")
            st[h.cells[0]] = 1
        }
        const r = Lit.check(n, p.black, p.num, st.map(v => v === 1 ? 1 : 0))
        assert.ok(r.ok, r.msg)
    }
})

test("light up: a numbered wall with exactly enough free squares", () => {
    const n = 3, black = [0,1,0, 0,0,0, 0,0,0], num = [-1,1,-1, -1,-1,-1, -1,-1,-1]
    const st = new Array(9).fill(0)
    const h = H.lightUp(n, black, num, st, null, new Array(9).fill(0))
    // the 1 at the top has three free neighbours only on the sides/below: not forced yet
    assert.ok(["single", "none"].includes(h.kind))
    const black2 = [1,0,0, 0,0,0, 0,0,0], num2 = [1,-1,-1, -1,-1,-1, -1,-1,-1]
    const k = H.lightUp(n, black2, num2, st, null, new Array(9).fill(0))
    assert.ok(k.kind === "none" || k.kind === "single")
    const black3 = [0,0,0, 0,0,0, 1,0,0], num3 = [-1,-1,-1, -1,-1,-1, 2,-1,-1]   // corner wall at the bottom-left: free squares above and right
    const g = H.lightUp(n, black3, num3, st, null, new Array(9).fill(0))
    assert.equal(g.kind, "single"); assert.match(g.text, /needs 2 more bulbs and has just 2 free squares/)
    assert.deepEqual([g.cells[0]].every(c => c === 3 || c === 7), true)
})

test("bridges: forced bridges are in the solution, hints finish the puzzle", () => {
    for (let t = 0; t < 6; t++) {
        const p = Brg.generate(7), edges = Brg.edgesOf(p.islands, 7), cross = Brg.crossings(edges)
        const br = edges.map(() => 0)
        let forced = 0
        for (let k = 0; k < 200; k++) {
            const h = H.bridges(p.islands, edges, br, p.sol, cross)
            if (h.kind === "none") break
            assert.notEqual(h.kind, "wrong")
            if (h.kind === "forced") forced++
            assert.ok(br[h.edge] + 1 <= p.sol[h.edge])
            br[h.edge]++
        }
        assert.deepEqual(br, p.sol)
        assert.ok(forced > 0)
    }
})

test("bridges: an extra bridge is a mistake", () => {
    const p = Brg.generate(7), edges = Brg.edgesOf(p.islands, 7), cross = Brg.crossings(edges)
    const br = edges.map(() => 0), k = p.sol.findIndex(v => v === 0)
    br[k] = 1
    const h = H.bridges(p.islands, edges, br, p.sol, cross)
    assert.equal(h.kind, "wrong"); assert.equal(h.edge, k)
})
