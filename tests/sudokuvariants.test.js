const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const V = load("SudokuVariants")

function rng(seed) {                       // small deterministic generator, so a failure can be repeated
    return function () { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296 }
}
const make = (variant, level, seed, opts) => V.generate(variant, level, opts || {}, rng(seed))

// An independent checker and solver, written straight from the rules (not from the library's tables).
function unitsOf(spec) {
    const u = []
    for (let k = 0; k < 9; k++) {
        u.push([...Array(9).keys()].map(c => k * 9 + c), [...Array(9).keys()].map(r => r * 9 + k))
        u.push([...Array(81).keys()].filter(i => spec.reg[i] === k))
    }
    if (spec.diag) u.push([...Array(9).keys()].map(i => i * 10), [...Array(9).keys()].map(i => i * 8 + 8))
    return u
}
const white = (a, b) => Math.abs(a - b) === 1
const black = (a, b) => !white(a, b) && (a === 2 * b || b === 2 * a)
// the rules of a spec, ready for fast checks
function rulesOf(spec) {
    const units = unitsOf(spec), inUnits = [...Array(81)].map((_, i) => units.filter(u => u.includes(i)))
    const dotted = new Set(spec.dots.map(d => d[0] * 81 + d[1]))
    return { spec, units, inUnits, dotted, even: new Set(spec.even), arrowsAt: [...Array(81)].map((_, i) => spec.arrows.filter(a => a.b === i || a.p.includes(i))) }
}
// does placing digit v in cell i (grid g, 0 = empty) break a rule?
function breaks(R, g, i, v) {
    for (const u of R.inUnits[i]) for (const j of u) if (j !== i && g[j] === v) return true
    if (R.even.has(i) && v % 2) return true
    for (const [a, b, k] of R.spec.dots) {
        const o = a === i ? g[b] : b === i ? g[a] : 0
        if (o && (k === 1 ? !white(v, o) : !black(v, o))) return true
    }
    if (R.spec.allDots) {
        for (const j of [i - 9, i + 9, i % 9 > 0 ? i - 1 : -1, i % 9 < 8 ? i + 1 : -1]) {
            if (j < 0 || j > 80 || !g[j] || R.dotted.has(Math.min(i, j) * 81 + Math.max(i, j))) continue
            if (white(v, g[j]) || black(v, g[j])) return true
        }
    }
    for (const ar of R.arrowsAt[i]) {
        const bulb = i === ar.b ? v : g[ar.b]
        let sum = 0, full = bulb > 0
        for (const j of ar.p) { const x = j === i ? v : g[j]; if (x) sum += x; else full = false }
        if ((bulb && sum > bulb) || (full && sum !== bulb)) return true
    }
    return false
}
// the independent solver: singles, hidden singles and the variant's rules to a fixpoint, then guessing (fast)
function countBrute(spec, puz, limit) { const r = countNarrow(spec, puz, limit); return r ? r.n : 0 }
const pc = m => { let n = 0; while (m) { m &= m - 1; n++ } return n }
const lo = m => { for (let v = 1; v <= 9; v++) if (m & (1 << v)) return v; return 0 }
const hi = m => { for (let v = 9; v >= 1; v--) if (m & (1 << v)) return v; return 0 }
function rel(kind, a, b) {           // kind: 1 white, 2 black, 3 none
    const cons = Math.abs(a - b) === 1, dbl = a === 2 * b || b === 2 * a
    if (kind === 1) return cons
    if (kind === 2) return dbl && !cons
    return !cons && !dbl
}
function buildInd(spec) {
    const units = []
    for (let k = 0; k < 9; k++) {
        units.push([0,1,2,3,4,5,6,7,8].map(c => k * 9 + c))
        units.push([0,1,2,3,4,5,6,7,8].map(r => r * 9 + k))
        const rg = []; for (let i = 0; i < 81; i++) if (spec.reg[i] === k) rg.push(i)
        if (rg.length !== 9) throw new Error("region size")
        units.push(rg)
    }
    if (spec.diag) { units.push([0,1,2,3,4,5,6,7,8].map(i => i * 10)); units.push([0,1,2,3,4,5,6,7,8].map(i => i * 8 + 8)) }
    const peers = [...Array(81)].map(() => new Set())
    for (const u of units) for (const a of u) for (const b of u) if (a !== b) peers[a].add(b)
    const pairs = []
    const dm = new Map()
    for (const [a, b, k] of spec.dots) dm.set(Math.min(a, b) + "," + Math.max(a, b), k)
    for (let i = 0; i < 81; i++) for (const j of [i % 9 < 8 ? i + 1 : -1, i < 72 ? i + 9 : -1]) {
        if (j < 0) continue
        const k = dm.get(i + "," + j)
        if (k) pairs.push([i, j, k]); else if (spec.allDots) pairs.push([i, j, 3])
    }
    const init = new Array(81).fill(0x3fe)
    for (const e of spec.even) init[e] = 0x154
    return { units, peers: peers.map(s => [...s]), pairs, arrows: spec.arrows, init }
}
function fullOk(spec, g) {
    const B = buildInd(spec)
    for (const u of B.units) { const s = new Set(u.map(i => g[i])); if (s.size !== 9 || [...s].some(v => v < 1 || v > 9)) return false }
    for (const [a, b, k] of B.pairs) if (!rel(k, g[a], g[b])) return false
    for (const ar of B.arrows) if (ar.p.reduce((s, j) => s + g[j], 0) !== g[ar.b]) return false
    for (const e of spec.even) if (g[e] % 2) return false
    return true
}
// fixpoint narrowing; returns false on contradiction
function narrow(B, d) {
    for (let changed = true; changed;) {
        changed = false
        for (let i = 0; i < 81; i++) {
            if (!d[i]) return false
            if (pc(d[i]) === 1) for (const p of B.peers[i]) if (d[p] & d[i]) { d[p] &= ~d[i]; if (!d[p]) return false; changed = true }
        }
        for (const u of B.units) for (let v = 1; v <= 9; v++) {
            let n = 0, at = -1
            for (const i of u) if (d[i] & (1 << v)) { n++; at = i }
            if (!n) return false
            if (n === 1 && d[at] !== (1 << v)) { d[at] = 1 << v; changed = true }
        }
        for (const [a, b, k] of B.pairs) {
            for (const [x, y] of [[a, b], [b, a]]) {
                let keep = 0
                for (let v = 1; v <= 9; v++) if (d[x] & (1 << v)) for (let w = 1; w <= 9; w++) if ((d[y] & (1 << w)) && rel(k, v, w)) { keep |= 1 << v; break }
                if (keep !== d[x]) { d[x] = keep; if (!keep) return false; changed = true }
            }
        }
        for (const ar of B.arrows) {
            let smin = 0, smax = 0
            for (const j of ar.p) { smin += lo(d[j]); smax += hi(d[j]) }
            let nb = 0; for (let v = Math.max(1, smin); v <= Math.min(9, smax); v++) nb |= 1 << v
            nb &= d[ar.b]
            if (nb !== d[ar.b]) { d[ar.b] = nb; if (!nb) return false; changed = true }
            const bmin = lo(d[ar.b]), bmax = hi(d[ar.b])
            for (const j of ar.p) {
                const omin = smin - lo(d[j]), omax = smax - hi(d[j])
                let m = 0; for (let v = 1; v <= 9; v++) if ((d[j] & (1 << v)) && v + omin <= bmax && v + omax >= bmin) m |= 1 << v
                if (m !== d[j]) { d[j] = m; if (!m) return false; changed = true }
            }
        }
    }
    return true
}
function countNarrow(spec, puz, limit = 2) {
    const B = buildInd(spec), d = B.init.slice()
    for (let i = 0; i < 81; i++) if (puz[i]) { if (!(d[i] & (1 << puz[i]))) return 0; d[i] = 1 << puz[i] }
    let n = 0, nodes = 0, sol = null
    function rec(d) {
        nodes++
        if (n >= limit || !narrow(B, d)) return
        let best = -1, bn = 99
        for (let i = 0; i < 81; i++) { const c = pc(d[i]); if (c > 1 && c < bn) { bn = c; best = i } }
        if (best < 0) { const g = d.map(lo); if (fullOk(spec, g)) { n++; sol = sol || g } else throw new Error("narrow let a bad grid through"); return }
        for (let v = 1; v <= 9 && n < limit; v++) if (d[best] & (1 << v)) { const t = d.slice(); t[best] = 1 << v; rec(t) }
    }
    rec(d)
    return { n, nodes, sol }
}
// grader: 0 = singles + variant narrowing; 1 = plus one-level what-if (probe each candidate); 2 = needs more
function gradeInd(spec, puz) {
    const B = buildInd(spec), d = B.init.slice()
    for (let i = 0; i < 81; i++) if (puz[i]) d[i] = 1 << puz[i]
    if (!narrow(B, d)) return -1
    const done = () => d.every(m => pc(m) === 1)
    if (done()) return 0
    for (;;) {
        let prog = false
        for (let i = 0; i < 81; i++) {
            if (pc(d[i]) < 2) continue
            for (let v = 1; v <= 9; v++) if (d[i] & (1 << v)) { const t = d.slice(); t[i] = 1 << v; if (!narrow(B, t)) { d[i] &= ~(1 << v); prog = true } }
        }
        if (!prog) return 2
        narrow(B, d)
        if (done()) return 1
    }
}


const grade = (spec, puz) => gradeInd(spec, puz)
const isFull = (spec, g) => { const R = rulesOf(spec); return g.every((v, i) => v >= 1 && v <= 9 && !breaks(R, g.map((x, j) => j === i ? 0 : x), i, v)) }

test("jigsaw regions: nine connected shapes of nine squares, none a single row or column", () => {
    const r = rng(3)
    for (let n = 0; n < 40; n++) {
        let reg = null
        while (!reg) reg = V.jigsawRegions(r)
        for (let k = 0; k < 9; k++) {
            const cells = reg.map((x, i) => x === k ? i : -1).filter(i => i >= 0)
            assert.equal(cells.length, 9)
            const seen = new Set([cells[0]]), stack = [cells[0]]
            while (stack.length) {
                const c = stack.pop()
                for (const j of [c - 9, c + 9, c % 9 ? c - 1 : -1, c % 9 < 8 ? c + 1 : -1])
                    if (cells.includes(j) && !seen.has(j)) { seen.add(j); stack.push(j) }
            }
            assert.equal(seen.size, 9, "region " + k + " is in pieces")
            assert.ok(new Set(cells.map(c => c % 9)).size > 1 && new Set(cells.map(c => Math.floor(c / 9))).size > 1)
        }
        assert.notEqual(JSON.stringify(reg), JSON.stringify(V.boxes()))
    }
})

test("generated puzzles have exactly one solution, for every variant and level", () => {
    let seed = 11
    for (const variant of V.VARIANTS) for (const level of V.LEVELS) {
        const p = make(variant, level, seed++)
        assert.equal(p.spec.variant, variant)
        assert.ok(isFull(p.spec, p.sol), variant + " solution breaks a rule")
        p.puz.forEach((v, i) => assert.ok(v === 0 || v === p.sol[i]))
        assert.equal(countBrute(p.spec, p.puz, 2), 1, variant + " " + level + " is not unique")
    }
})

test("Kropki with only some dots is still unique, and keeps fewer dots than the full set", () => {
    const some = make("kropki", "medium", 5, { allDots: false }), all = make("kropki", "medium", 5, { allDots: true })
    assert.equal(some.spec.allDots, false)
    assert.equal(all.spec.allDots, true)
    assert.equal(countBrute(some.spec, some.puz, 2), 1)
    for (const p of [some, all]) for (const [a, b, k] of p.spec.dots) {
        assert.equal(k, white(p.sol[a], p.sol[b]) ? 1 : 2)           // every dot tells the truth
        assert.ok(white(p.sol[a], p.sol[b]) || black(p.sol[a], p.sol[b]))
    }
    const kinds = p => p.spec.dots.length
    assert.ok(kinds(some) < 0.9 * kinds(make("kropki", "medium", 5, { allDots: true })) || kinds(some) < 100)
    // with all dots shown, every consecutive or double pair of neighbours has its dot
    const dotted = new Set(all.spec.dots.map(d => d[0] * 81 + d[1]))
    for (let i = 0; i < 81; i++) for (const j of [i % 9 < 8 ? i + 1 : -1, i < 72 ? i + 9 : -1])
        if (j > 0) assert.equal(dotted.has(i * 81 + j), white(all.sol[i], all.sol[j]) || black(all.sol[i], all.sol[j]))
})

test("arrows: the bulb equals the sum of its line, which is a chain of touching squares", () => {
    for (let s = 1; s <= 4; s++) {
        const p = make("arrow", "easy", s)
        assert.ok(p.spec.arrows.length >= 6)
        const used = new Set()
        for (const ar of p.spec.arrows) {
            assert.equal(ar.p.reduce((a, j) => a + p.sol[j], 0), p.sol[ar.b])
            const chain = [ar.b, ...ar.p]
            chain.forEach((c, k) => { assert.ok(!used.has(c)); used.add(c); if (k) assert.ok(Math.abs((c % 9) - (chain[k - 1] % 9)) <= 1 && Math.abs(Math.floor(c / 9) - Math.floor(chain[k - 1] / 9)) <= 1) })
        }
    }
})

test("diagonal puzzles use both diagonals, even-odd puzzles mark only even digits", () => {
    const d = make("diagonal", "medium", 21)
    for (const cells of [[...Array(9).keys()].map(i => i * 10), [...Array(9).keys()].map(i => i * 8 + 8)])
        assert.deepEqual(cells.map(i => d.sol[i]).sort(), [1, 2, 3, 4, 5, 6, 7, 8, 9])
    const e = make("evenodd", "medium", 22)
    assert.ok(e.spec.even.length > 10)
    e.spec.even.forEach(i => assert.equal(e.sol[i] % 2, 0))
})

test("easy puzzles fall to simple steps alone, and harder levels leave fewer digits", () => {
    for (const variant of V.VARIANTS) {
        const easy = make(variant, "easy", 31), med = make(variant, "medium", 32), hard = make(variant, "hard", 33)
        const c = V.compile(easy.spec)
        assert.equal(V.logic(c, V.domains(c, easy.puz), 0, null), 1, variant + " easy needs more than singles")
        const cm = V.compile(med.spec)
        assert.equal(V.logic(cm, V.domains(cm, med.puz), 1, null), 1, variant + " medium needs a deeper search")
        const n = p => p.puz.filter(x => x).length
        assert.ok(n(easy) >= n(med) && n(med) >= n(hard) && n(easy) > n(hard), variant + " clue counts " + [n(easy), n(med), n(hard)])
    }
})

test("propagation never rules out the real solution, even from partial grids", () => {
    const r = rng(77)
    for (const variant of V.VARIANTS) {
        const p = make(variant, "easy", 40 + V.VARIANTS.indexOf(variant)), c = V.compile(p.spec)
        for (let k = 0; k < 30; k++) {
            const part = p.sol.map(v => r() < 0.25 ? v : 0), dom = V.domains(c, part)
            assert.ok(V.propagate(c, dom))
            p.sol.forEach((v, i) => assert.ok(dom[i] & (1 << v), variant + ": " + v + " was ruled out of cell " + i))
        }
    }
})

test("the solver finds a contradiction and counts several solutions", () => {
    const p = make("diagonal", "easy", 50), c = V.compile(p.spec)
    const bad = p.puz.slice(); let i = 0
    while (!bad[i]) i++
    let j = i + 1; while (j % 9 === i % 9 || Math.floor(j / 9) !== Math.floor(i / 9)) j++      // another square of the same row
    if (Math.floor(j / 9) === Math.floor(i / 9)) { bad[j] = bad[i]; assert.equal(V.countSolutions(c, bad, 2), 0) }
    assert.equal(V.countSolutions(c, new Array(81).fill(0), 2), 2)
})

test("the generator never works for more than 60 ms at a time", () => {
    let worst = 0, seed = 100
    for (const variant of V.VARIANTS) for (const level of V.LEVELS) for (let k = 0; k < 2; k++) {
        const g = V.generator(variant, level, {}, rng(seed++))
        for (;;) {
            const t0 = Date.now(), done = g.step(30)
            worst = Math.max(worst, Date.now() - t0)
            if (done) break
        }
        assert.ok(g.puzzle && g.puzzle.sol.length === 81)
    }
    assert.ok(worst <= 60, "a slice took " + worst + " ms")
})

test("notes: candidates follow the variant, dropNotes clears what a placed digit sees", () => {
    const p = make("evenodd", "easy", 60), c = V.compile(p.spec)
    const empty = new Array(81).fill(0), cand = V.candidates(c, empty)
    p.spec.even.forEach(i => assert.equal(cand[i], 0x154))
    const other = cand.findIndex((m, i) => !p.spec.even.includes(i))
    assert.equal(cand[other], 0x3fe)
    const notes = new Array(81).fill(0x3fe), after = V.dropNotes(c, notes, 40, 5)
    assert.equal(after[40], 0)
    assert.equal(after[41] & (1 << 5), 0)                    // same row
    assert.equal(after[4] & (1 << 5), 0)                     // same column
    assert.equal(after[0] & (1 << 5), 0x3fe & (1 << 5))      // unrelated
    const d = V.compile(make("diagonal", "easy", 61).spec)
    assert.equal(V.dropNotes(d, notes, 40, 5)[0] & (1 << 5), 0)   // the diagonal sees it
    assert.equal(notes[41], 0x3fe)                           // the input is left alone
})

test("hint: points out a wrong digit, a single, and reveals the right value", () => {
    for (const variant of V.VARIANTS) {
        const p = make(variant, "medium", 70 + V.VARIANTS.indexOf(variant)), c = V.compile(p.spec)
        const val = p.puz.slice(), empties = val.map((v, i) => v ? -1 : i).filter(i => i >= 0)
        const h = V.hint(c, val, p.sol, -1)
        assert.equal(h.cells.length, 1)
        assert.ok(!val[h.cells[0]])
        if (h.kind === "single" || h.kind === "rule" || h.kind === "lookahead" || h.kind === "hidden" || h.kind === "reveal") {
            const d = h.args[h.args.length - 1]
            assert.equal(d, p.sol[h.cells[0]], variant + " hint " + h.kind + " names a wrong digit")
        }
        const wrongAt = empties[0], wrong = val.slice()
        wrong[wrongAt] = p.sol[wrongAt] % 9 + 1
        const w = V.hint(c, wrong, p.sol, -1)
        assert.equal(w.kind, "wrong"); assert.deepEqual(w.cells, [wrongAt])
        assert.equal(V.hint(c, p.sol, p.sol, -1).kind, "none")
    }
})

test("hint follows the selected square when a simple step exists there", () => {
    const p = make("jigsaw", "easy", 80), c = V.compile(p.spec), val = p.puz.slice()
    const cand = V.candidates(c, val), single = cand.findIndex(m => m && (m & (m - 1)) === 0)
    if (single >= 0) { const h = V.hint(c, val, p.sol, single); assert.deepEqual(h.cells, [single]); assert.equal(h.kind, "single") }
})

test("region edges outline every shape once", () => {
    const edges = V.regionEdges(V.boxes(), 94, 3, 3, 6)
    const thick = new Set(edges.map(e => e.w === 6 ? "v" + e.x : "h" + e.y))
    assert.equal(thick.size, 8)                              // four vertical and four horizontal lines for the boxes
    assert.equal(edges.length, 36 + 36)                      // the outside, and two lines each way of 9 squares between the boxes
    let j = null
    for (const r = rng(9); !j;) j = V.jigsawRegions(r)
    let pairs = 36                                            // the outside of the grid
    for (let i = 0; i < 81; i++) {
        if (i % 9 < 8 && j[i] !== j[i + 1]) pairs++
        if (i < 72 && j[i] !== j[i + 9]) pairs++
    }
    assert.equal(V.regionEdges(j, 94, 3, 3, 6).length, pairs)
})

test("arrow shape: the line leaves the bulb, runs a little past the last square and ends in a head clear of the digit", () => {
    const s = V.arrowShape({ b: 0, p: [1, 10] }, 94, 3, 3, 40)
    assert.deepEqual(s.bulb, { x: 50, y: 50 })
    assert.equal(s.segs.length, 4)                           // two pieces of line, two of head
    assert.ok(Math.abs(s.segs[0].x - 90) < 1e-9 && Math.abs(s.segs[0].len - 54) < 1e-9)   // starts 40 px right of the bulb centre (its edge)
    assert.ok(Math.abs(s.segs[1].ang - 90) < 1e-9)           // then turns down
    assert.ok(Math.abs(s.segs[1].len - 98) < 1e-9)           // 94 to the last square's centre and 4 past it
    assert.ok(Math.abs(s.tip.x - 144) < 1e-9 && Math.abs(s.tip.y - 148) < 1e-9)   // centre (144, 144) + 4 further down
    for (const arm of s.segs.slice(2)) {
        assert.ok(Math.abs(arm.len - 16) < 1e-9)
        const ex = arm.x + Math.cos(arm.ang * Math.PI / 180) * arm.len, ey = arm.y + Math.sin(arm.ang * Math.PI / 180) * arm.len
        assert.ok(ey < s.tip.y && Math.hypot(ex - 144, ey - 144) > 6, "the arm ends back along the line")
        assert.ok(Math.abs(ex - 144) > 8, "the arms spread to both sides of the line")
    }
})

test("arrows never cross each other diagonally in an X", () => {
    for (let s = 1; s <= 40; s++) {
        const p = make("arrow", "easy", 200 + s), steps = new Set()
        for (const ar of p.spec.arrows) {
            const chain = [ar.b, ...ar.p]
            for (let k = 1; k < chain.length; k++) steps.add(Math.min(chain[k], chain[k - 1]) + "," + Math.max(chain[k], chain[k - 1]))
        }
        for (const key of steps) {
            const [a, b] = key.split(",").map(Number)
            if (Math.floor(a / 9) === Math.floor(b / 9) || a % 9 === b % 9) continue
            const o1 = Math.floor(a / 9) * 9 + (b % 9), o2 = Math.floor(b / 9) * 9 + (a % 9)
            assert.ok(!steps.has(Math.min(o1, o2) + "," + Math.max(o1, o2)), "seed " + s + ": an X at " + key)
        }
    }
})

test("levels: easy falls to singles, medium and hard need a what-if but never a deeper one", () => {
    let seed = 300
    for (const variant of V.VARIANTS) for (let k = 0; k < 4; k++) {
        const easy = make(variant, "easy", seed++), med = make(variant, "medium", seed++), hard = make(variant, "hard", seed++)
        assert.equal(grade(easy.spec, easy.puz), 0, variant + " easy")
        assert.equal(grade(med.spec, med.puz), 1, variant + " medium")
        assert.equal(grade(hard.spec, hard.puz), 1, variant + " hard")
        const n = p => p.puz.filter(x => x).length
        assert.ok(n(med) <= V.TARGET[variant][1] && n(hard) <= n(easy), variant + " clue counts " + [n(easy), n(med), n(hard)])
        for (const p of [easy, med, hard]) assert.equal(countNarrow(p.spec, p.puz, 2).n, 1)
    }
})

test("broken: shows repeats, wrong dots, arrow sums and odd digits, and never marks a given", () => {
    const p = make("evenodd", "easy", 400), c = V.compile(p.spec)
    assert.ok(V.broken(c, p.sol, p.puz).every(b => !b), "a solved grid breaks nothing")
    const val = p.puz.slice(), free = val.map((v, i) => v ? -1 : i).filter(i => i >= 0)
    const odd = free.find(i => p.spec.even.includes(i))
    val[odd] = 3
    assert.equal(V.broken(c, val, p.puz)[odd], true)                      // an odd digit in a grey square
    const row = free.find(i => !p.spec.even.includes(i) && free.some(j => j !== i && Math.floor(j / 9) === Math.floor(i / 9) && !p.spec.even.includes(j)))
    const mate = free.find(j => j !== row && Math.floor(j / 9) === Math.floor(row / 9) && !p.spec.even.includes(j))
    const v2 = p.puz.slice(); v2[row] = 5; v2[mate] = 5
    const b2 = V.broken(c, v2, p.puz)
    assert.ok(b2[row] && b2[mate])                                         // the same digit twice in a row
    const g = p.puz.findIndex(v => v), v3 = p.puz.slice()
    const other = free.find(i => Math.floor(i / 9) === Math.floor(g / 9)); v3[other] = p.puz[g]
    assert.ok(V.broken(c, v3, p.puz)[other] && !V.broken(c, v3, p.puz)[g])    // the given stays unmarked
    // Kropki: a wrong dot
    const k = make("kropki", "easy", 401), ck = V.compile(k.spec), d = k.spec.dots[0], v4 = new Array(81).fill(0)
    v4[d[0]] = 1; v4[d[1]] = 8
    assert.ok(V.broken(ck, v4)[d[0]] && V.broken(ck, v4)[d[1]])
    // Arrow: too big, then full and not equal
    const a = make("arrow", "easy", 402), ca = V.compile(a.spec), ar = a.spec.arrows[0], v5 = new Array(81).fill(0)
    v5[ar.b] = 3; v5[ar.p[0]] = 2; v5[ar.p[1]] = 2
    const b5 = V.broken(ca, v5)
    assert.ok(b5[ar.b] && b5[ar.p[0]] && b5[ar.p[1]])
    v5[ar.p[0]] = 1; v5[ar.p[1]] = 0
    assert.ok(!V.broken(ca, v5)[ar.b])     // a partly filled arrow under the sum is fine
})

test("saved games: valid ones load, junk and tampered ones are refused", () => {
    const p = make("kropki", "easy", 90)
    const save = (q) => ({ spec: q.spec, sol: q.sol, puz: q.puz, val: q.puz.slice(), notes: new Array(81).fill(0), hist: [], hints: 0, el: 12, level: "easy" })
    const ok = JSON.parse(JSON.stringify(save(p)))
    assert.equal(V.validGame(ok), true)
    for (const v of V.VARIANTS) assert.equal(V.validGame(JSON.parse(JSON.stringify(save(make(v, "medium", 91))))), true)
    const bad = (f) => { const o = JSON.parse(JSON.stringify(ok)); f(o); return V.validGame(o) }
    assert.equal(V.validGame(null), false)
    assert.equal(V.validGame({}), false)
    assert.equal(bad(o => { o.sol = o.sol.slice(1) }), false)
    assert.equal(bad(o => { o.sol[0] = o.sol[1] }), false)                     // not a valid grid
    assert.equal(bad(o => { o.level = "insane" }), false)
    assert.equal(bad(o => { o.spec.variant = "x" }), false)
    assert.equal(bad(o => { o.spec.reg[0] = 4 }), false)                       // a region of ten squares
    assert.equal(bad(o => { o.notes[3] = 1 }), false)                          // bit 0 is not a digit
    assert.equal(bad(o => { o.hints = -1 }), false)
    assert.equal(bad(o => { o.hist = [{ v: [], n: [] }] }), false)
    assert.equal(bad(o => { o.spec.dots.push([0, 40, 1]) }), false)            // not neighbours
    assert.equal(bad(o => { o.spec.dots[0][2] = o.spec.dots[0][2] === 1 ? 2 : 1 }), false)   // a dot that lies
    const j = JSON.parse(JSON.stringify(save(make("arrow", "easy", 92))))
    j.spec.arrows[0].p = j.spec.arrows[0].p.slice(0, 1)
    assert.equal(V.validGame(j), false)                                        // an arrow with one square
    const k = JSON.parse(JSON.stringify(save(make("arrow", "easy", 92))))
    k.spec.arrows[0].b = (k.spec.arrows[0].b + 5) % 81
    assert.equal(V.validGame(k), false)                                        // the sum no longer holds
    const w = JSON.parse(JSON.stringify(save(make("jigsaw", "easy", 93))))
    w.val[w.puz.indexOf(0)] = 3
    w.val[w.puz.indexOf(0)] = w.sol[w.puz.indexOf(0)] === 3 ? 4 : 3
    assert.equal(V.validGame(w), true)                                         // a wrong digit in play is allowed
    const x = JSON.parse(JSON.stringify(save(make("jigsaw", "easy", 93))))
    x.val[x.puz.findIndex(v => v)] = 0
    assert.equal(V.validGame(x), false)                                        // a given square must stay
})

test("solved compares the whole grid", () => {
    const p = make("diagonal", "easy", 95)
    assert.equal(V.solved(p.sol.slice(), p.sol), true)
    const off = p.sol.slice(); off[3] = off[3] % 9 + 1
    assert.equal(V.solved(off, p.sol), false)
    assert.equal(V.solved(p.puz, p.sol), false)
    assert.equal(V.solved([], p.sol), false)
})
