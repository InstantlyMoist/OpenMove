const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const L = load("LogicGrid")
const GS = load("GameSave")

function rng(seed) {                       // small deterministic generator, so a failure can be repeated
    return function () { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296 }
}
function make(level, seed, theme) {
    const g = L.generator(level, theme || "random", rng(seed))
    while (!g.step(50));
    return g.puzzle
}
function perms(n) {
    const out = []
    ;(function f(a, rest) { if (!rest.length) { out.push(a); return } rest.forEach((x, i) => f(a.concat(x), rest.filter((_, j) => j !== i))) })([], [...Array(n).keys()])
    return out
}
const sat = (cl, sol) => { const e = cl.v.map(x => sol[x]); return L.holds(cl.k, e[0], e[1], e[2], e[3]) }
// every assignment of places to the items that satisfies the clues, found by plain enumeration (no propagation)
function bruteCount(K, N, clues) {
    const P = perms(N), sol = [], n = { v: 0 }
    for (let i = 0; i < N; i++) sol[i] = i
    ;(function rec(c) {
        if (c === K) { if (clues.every(cl => sat(cl, sol))) n.v++; return }
        for (const p of P) { for (let i = 0; i < N; i++) sol[c * N + i] = p[i]; rec(c + 1) }
    })(1)
    return n.v
}

test("clue relations", () => {
    assert.ok(L.holds(L.SAME, 2, 2) && !L.holds(L.SAME, 2, 3))
    assert.ok(L.holds(L.DIFF, 2, 3) && !L.holds(L.DIFF, 2, 2))
    assert.ok(L.holds(L.EITHER, 1, 4, 1) && L.holds(L.EITHER, 1, 1, 4) && !L.holds(L.EITHER, 1, 2, 3))
    assert.ok(L.holds(L.SPLIT, 0, 1, 1, 0) && L.holds(L.SPLIT, 0, 1, 0, 1) && !L.holds(L.SPLIT, 0, 1, 0, 0) && !L.holds(L.SPLIT, 0, 1, 2, 3))
    assert.ok(L.holds(L.NEITHER, 0, 1, 2) && !L.holds(L.NEITHER, 0, 1, 1) && !L.holds(L.NEITHER, 2, 1, 2))
    assert.ok(L.holds(L.LEFT, 2, 3) && !L.holds(L.LEFT, 3, 2) && !L.holds(L.LEFT, 2, 4))
    assert.ok(L.holds(L.BEFORE, 0, 4) && !L.holds(L.BEFORE, 3, 3) && !L.holds(L.BEFORE, 4, 0))
    assert.ok(L.holds(L.NEXT, 2, 3) && L.holds(L.NEXT, 3, 2) && !L.holds(L.NEXT, 2, 2) && !L.holds(L.NEXT, 0, 2))
})

test("propagation: LEFT keeps the first place off the right item and the last off the left one", () => {
    const dom = L.startDom(3, 4)
    assert.ok(L.propagate(dom, [{ k: L.LEFT, v: [4, 8], d: 0 }], 3, 4))
    assert.equal(dom[4], 0b0111)             // item 4 can't be in the last place
    assert.equal(dom[8], 0b1110)             // item 8 can't be in the first place
})

test("propagation: a settled item frees its place, and a place only one item can take is theirs", () => {
    const dom = L.startDom(3, 4)
    assert.ok(L.propagate(dom, [{ k: L.SAME, v: [0, 4], d: 0 }], 3, 4))
    assert.equal(dom[4], 1)                  // same as place 0
    assert.equal(dom[5] & 1, 0)              // the others of that category lost place 0
    assert.equal(dom[7] & 1, 0)
    const d2 = L.startDom(3, 4)
    d2[5] &= ~2; d2[6] &= ~2; d2[7] &= ~2     // only item 4 can still take place 1
    assert.ok(L.propagate(d2, [], 3, 4))
    assert.equal(d2[4], 2)
})

test("propagation finds contradictions", () => {
    const dom = L.startDom(3, 4)
    assert.equal(L.propagate(dom, [{ k: L.SAME, v: [0, 4], d: 0 }, { k: L.DIFF, v: [0, 4], d: 0 }], 3, 4), false)
})

test("generated puzzles have exactly one solution (checked by plain enumeration)", () => {
    for (const [level, runs] of [["easy", 12], ["medium", 12], ["hard", 3]]) {
        for (let s = 1; s <= runs; s++) {
            const p = make(level, s * 7919)
            assert.equal(bruteCount(p.K, p.N, p.clues), 1, level + " " + s)
            assert.ok(p.clues.every(cl => sat(cl, p.sol)), "every clue is true in the solution")
        }
    }
})

test("brute-force counter counts all grids without clues, and fewer with a clue", () => {
    assert.equal(bruteCount(3, 4, []), 24 * 24)
    assert.equal(bruteCount(3, 4, [{ k: L.SAME, v: [0, 4], d: 0 }]), 24 * 6)
})

test("level shapes and who needs what", () => {
    for (let s = 1; s <= 10; s++) {
        const e = make("easy", s), m = make("medium", s), h = make("hard", s)
        assert.deepEqual([e.K, e.N, m.K, m.N, h.K, h.N], [3, 4, 4, 4, 4, 5])
        for (const p of [e, m]) {                              // propagation alone must solve Easy and Medium
            const dom = L.startDom(p.K, p.N)
            assert.ok(L.propagate(dom, p.clues, p.K, p.N) && L.allSettled(dom))
        }
        assert.ok(e.clues.every(c => [L.SAME, L.DIFF, L.EITHER, L.LEFT].includes(c.k)), "Easy uses only the simple kinds")
        assert.equal(L.count(L.startDom(4, 5), h.clues, 4, 5, 2, { n: 1e5 }), 1)
    }
})

test("no clue is redundant (Medium and Hard)", () => {
    for (const level of ["medium", "hard"]) for (let s = 1; s <= 6; s++) {
        const p = make(level, s * 31)
        p.clues.forEach((_, i) => {
            const rest = p.clues.filter((c, j) => j !== i)
            const dom = L.startDom(p.K, p.N)
            const prop = L.propagate(dom, rest, p.K, p.N) && L.allSettled(dom)
            if (level === "medium") assert.equal(prop, false, "medium clue " + i + " could be dropped")
            else assert.notEqual(L.count(L.startDom(p.K, p.N), rest, p.K, p.N, 2, { n: 1e5 }), 1, "hard clue " + i + " could be dropped")
        })
    }
})

test("every slice of the generator stays under 60 ms", () => {
    for (const level of ["easy", "medium", "hard"]) {
        let worst = 0
        for (let s = 1; s <= 25; s++) {
            const g = L.generator(level, "random", rng(s * 101))
            for (;;) { const t = Date.now(); const done = g.step(1); worst = Math.max(worst, Date.now() - t); if (done) break }
        }
        assert.ok(worst < 60, level + " slice took " + worst + " ms")
    }
})

test("themes: items are distinct within a theme and there are enough of them", () => {
    L.THEMES.forEach(th => {
        assert.ok(th.cats.length >= 4)
        const all = []
        th.cats.forEach(c => { assert.ok(c.items.length >= 5); all.push(...c.items) })
        assert.equal(new Set(all).size, all.length, th.key)
    })
    const p = make("hard", 3, "cafe")
    assert.equal(p.theme, "cafe")
    assert.equal(p.cats.length, 3)
    p.items.forEach(it => assert.equal(new Set(it).size, 5))
})

test("grid indexes: cellIndex and cellOf are inverses and cover every cell once", () => {
    for (const [K, N] of [[3, 4], [4, 4], [4, 5]]) {
        const seen = new Set()
        for (let c = 1; c < K; c++) for (let r = 0; r < c; r++) for (let i = 0; i < N; i++) for (let j = 0; j < N; j++) {
            const idx = L.cellIndex(K, N, r, i, c, j)
            seen.add(idx)
            assert.deepEqual(L.cellOf(K, N, idx), { r, i, c, j })
            assert.equal(L.cellBetween(K, N, c * N + j, r * N + i), idx)
        }
        assert.equal(seen.size, L.cellCount(K, N))
        assert.equal(Math.max(...seen), L.cellCount(K, N) - 1)
    }
})

// the ticks of the solution: a full, correct grid
function solvedMarks(p) {
    const st = []
    for (let i = 0; i < L.cellCount(p.K, p.N); i++) st.push(L.truth(p.sol, p.K, p.N, i) ? 1 : 2)
    return st
}

test("win detection: only the exact set of ticks wins; crosses don't matter", () => {
    const p = make("medium", 11), st = solvedMarks(p)
    assert.ok(L.isSolved(st, p.sol, p.K, p.N))
    const noCrosses = st.map(v => v === 1 ? 1 : 0)
    assert.ok(L.isSolved(noCrosses, p.sol, p.K, p.N))
    const tick = st.indexOf(1), crossed = st.slice(); crossed[tick] = 2
    assert.equal(L.isSolved(crossed, p.sol, p.K, p.N), false)
    const extra = noCrosses.slice(); extra[noCrosses.indexOf(0)] = 1
    assert.equal(L.isSolved(extra, p.sol, p.K, p.N), false)
})

test("wrongCells lists ticks on false cells and crosses on true ones", () => {
    const p = make("easy", 4), st = new Array(L.cellCount(p.K, p.N)).fill(0)
    const yes = st.findIndex((_, i) => L.truth(p.sol, p.K, p.N, i)), no = st.findIndex((_, i) => !L.truth(p.sol, p.K, p.N, i))
    st[yes] = 2; st[no] = 1
    assert.deepEqual(L.wrongCells(st, p.sol, p.K, p.N).sort((a, b) => a - b), [yes, no].sort((a, b) => a - b))
    st[yes] = 1; st[no] = 2
    assert.deepEqual(L.wrongCells(st, p.sol, p.K, p.N), [])
})

test("autoFix: a tick crosses the open cells of its row and column, in its block only", () => {
    const K = 3, N = 4, st = new Array(L.cellCount(K, N)).fill(0)
    const c = L.cellIndex(K, N, 0, 1, 1, 2)
    st[c] = 1
    const out = L.autoFix(st, K, N, [c], { cross: true, tick: false })
    L.lineOf(N, c, true).concat(L.lineOf(N, c, false)).forEach(m => assert.equal(out[m], m === c ? 1 : 2))
    assert.equal(out.filter(v => v === 2).length, 6)
    assert.equal(out[L.cellIndex(K, N, 0, 1, 2, 2)], 0)       // another block
    const user = st.slice(); user[L.lineOf(N, c, true)[0]] = 1   // a player's own tick stays
    assert.equal(L.autoFix(user, K, N, [c], { cross: true, tick: false })[L.lineOf(N, c, true)[0]], 1)
    assert.deepEqual(L.autoFix(st, K, N, [c], { cross: false, tick: false }), st)
})

test("autoFix: the last open cell of a line is ticked, a cell just emptied is not", () => {
    const K = 3, N = 4, st = new Array(L.cellCount(K, N)).fill(0), row = L.lineOf(N, 0, true)
    row.slice(0, 3).forEach(m => { st[m] = 2 })
    const out = L.autoFix(st, K, N, [row[0]], { cross: false, tick: true })
    assert.equal(out[row[3]], 1)
    assert.equal(L.autoFix(st, K, N, [], { cross: false, tick: false })[row[3]], 0)
    const keep = st.slice(); keep[row[3]] = 0
    assert.equal(L.autoFix(keep, K, N, [row[3]], { cross: false, tick: true })[row[3]], 0)
    // a tick placed this way crosses its column when both options are on, which can tick the next cell
    const both = L.autoFix(st, K, N, [], { cross: true, tick: true })
    assert.equal(both[row[3]], 1)
    L.lineOf(N, row[3], false).forEach(m => { if (m !== row[3]) assert.equal(both[m], 2) })
})

test("hints: following them solves the puzzle without a single wrong step", () => {
    for (const [level, seed] of [["easy", 2], ["medium", 3], ["hard", 4], ["medium", 9]]) {
        const p = make(level, seed * 13), st = new Array(L.cellCount(p.K, p.N)).fill(0)
        let steps = 0
        while (!L.isSolved(st, p.sol, p.K, p.N)) {
            const t0 = Date.now(), h = L.hint(p, st)
            assert.ok(Date.now() - t0 < 60, "a hint took " + (Date.now() - t0) + " ms")
            assert.notEqual(h.kind, "wrong"); assert.notEqual(h.kind, "done")
            assert.equal(st[h.cell], 0)
            assert.equal(h.val === 1, L.truth(p.sol, p.K, p.N, h.cell), "hint says the truth")
            if (h.kind === "clue" || h.kind === "combo") assert.ok(h.clue >= 0 && h.clue < p.clues.length)
            st[h.cell] = h.val
            assert.ok(++steps < 400)
        }
        assert.deepEqual(L.wrongCells(st, p.sol, p.K, p.N), [])
    }
})

test("hints: a clue hint really is settled by that clue plus the marks", () => {
    const p = make("medium", 77), st = new Array(L.cellCount(p.K, p.N)).fill(0)
    let seen = 0
    for (let i = 0; i < 200; i++) {
        const h = L.hint(p, st)
        if (h.kind === "clue") {
            seen++
            const dom = L.startDom(p.K, p.N)
            assert.ok(L.propagate(dom, L.marksAsClues(st, p.K, p.N).concat([p.clues[h.clue]]), p.K, p.N))
            const it = L.cellItems(p.K, p.N, h.cell)
            assert.equal(L.cellState(dom, it[0], it[1]), h.val)
            // and without the clue it is not decided
            const d0 = L.startDom(p.K, p.N)
            L.propagate(d0, L.marksAsClues(st, p.K, p.N), p.K, p.N)
            assert.equal(L.cellState(d0, it[0], it[1]), 0)
        }
        if (h.kind === "done") break
        st[h.cell] = h.val
    }
    assert.ok(seen > 0, "some hint named a clue")
})

test("hints: a wrong mark is reported first", () => {
    const p = make("easy", 6), st = new Array(L.cellCount(p.K, p.N)).fill(0)
    const no = st.findIndex((_, i) => !L.truth(p.sol, p.K, p.N, i))
    st[no] = 1
    assert.deepEqual(L.hint(p, st), { kind: "wrong", cell: no })
})

test("saved games: a good one loads, junk is rejected", () => {
    const p = make("medium", 21), st = solvedMarks(p).map(() => 0)
    const good = () => JSON.parse(JSON.stringify({ level: p.level, K: p.K, N: p.N, theme: p.theme, cats: p.cats, items: p.items, base: p.base,
        sol: p.sol, clues: p.clues, done: p.clues.map(() => false), st: L.encode(st), hist: [L.encode(st)], hints: 0, el: 5 }))
    assert.ok(GS.parse(JSON.stringify(good()), L.validGame))
    const bad = [
        o => { o.level = "expert" }, o => { o.K = 5 }, o => { o.theme = "nope" }, o => { o.cats = [0, 0, 1] }, o => { o.cats = [0, 1] },
        o => { o.items[0][0] = 99 }, o => { o.items[1][1] = o.items[1][0] }, o => { o.sol[5] = o.sol[6] }, o => { o.sol[0] = 1; o.sol[1] = 0 },
        o => { o.sol = o.sol.slice(1) }, o => { o.clues = [] }, o => { o.clues[0].k = 12 }, o => { o.clues[0].v = [0] }, o => { o.clues[0].v[0] = 99 },
        o => { o.done = [] }, o => { o.st = o.st.slice(1) }, o => { o.st = "x".repeat(o.st.length) }, o => { o.hist = ["0"] }, o => { o.hist = "no" }
    ]
    bad.forEach((f, i) => { const o = good(); f(o); assert.equal(GS.parse(JSON.stringify(o), L.validGame), null, "case " + i) })
    // a clue that is false in the saved solution
    const o = good()
    const cl = o.clues.find(c => c.k === L.DIFF || c.k === L.SAME)
    cl.k = cl.k === L.SAME ? L.DIFF : L.SAME
    assert.equal(GS.parse(JSON.stringify(o), L.validGame), null)
    assert.equal(GS.parse("{not json", L.validGame), null)
    assert.equal(GS.parse("", L.validGame), null)
})

test("review fixes: no plural or ambiguous names, club is a place theme", () => {
    const names = []
    for (const th of L.THEMES) for (const c of th.cats) for (const it of c.items) names.push(it)
    for (const bad of ["Candles", "Orange"]) assert.ok(!names.includes(bad), bad)
    assert.equal(L.themeByKey("club").time, false)
    assert.equal(L.themeByKey("holiday").time, true)
})

test("page layout: every cell is at least 80 px and every block is on some page", () => {
    for (const [K, N] of [[3, 4], [4, 4], [4, 5]]) {
        const lay = L.pageLayout(K, N, 746, 1080, 80, 96)
        assert.ok(lay.cs >= 80, K + "x" + N + " cs " + lay.cs)
        for (const q of lay.list) {
            assert.ok((q.c1 - q.c0 + 1) * N * lay.cs <= 746)
            assert.ok((q.r1 - q.r0 + 1) * N * lay.cs <= 1080)
        }
        for (let c = 1; c < K; c++) for (let r = 0; r < c; r++)
            assert.equal(lay.list.filter(q => c >= q.c0 && c <= q.c1 && r >= q.r0 && r <= q.r1).length, 1, `block ${r},${c}`)
    }
})
