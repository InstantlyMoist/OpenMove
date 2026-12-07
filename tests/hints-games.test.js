// Hints for the board and puzzle games (BoxPusher .. Memory): each hint must be legal and sensible on a hand-built position.
const test = require("node:test")
const assert = require("node:assert")
const { load } = require("./run.js")

const BP = load("BoxPusher"), TJ = load("TrafficJam"), PF = load("PipeFlow"), WS = load("WaterSort"), MW = load("MazeWalk")
const LO = load("LightsOut"), M2 = load("Merge2048"), CC = load("ColourClearLib"), FF = load("FloodFillLib"), KT = load("KnightsTour")
const EQ = load("EightQueens"), HG = load("HintsGames"), PS = load("PegSolitaire"), MJ = load("Mahjong")

test("BoxPusher: the hint pushes the box towards the goal and solving by hints works", () => {
    const lvl = BP.parse(0)
    const h = BP.hint(lvl, lvl.boxes, lvl.player)
    assert.deepStrictEqual([h.dx, h.dy, h.left], [1, 0, 1])
    for (let i = 0; i < 12; i++) {
        const l = BP.parse(i)
        let boxes = l.boxes.slice(), player = l.player, n = 0, hh
        while ((hh = BP.hint(l, boxes, player)) && n++ < 100) {
            assert.ok(boxes.indexOf(hh.box) >= 0)
            boxes = boxes.map((b) => b === hh.box ? hh.to : b)
            player = hh.box
            assert.deepStrictEqual(BP.deadBoxes(l, boxes), [])
        }
        assert.ok(boxes.every((b) => l.goals[b]), "level " + i + " solved by following hints")
    }
})
test("BoxPusher: no hint when a box is already dead", () => {
    const l = BP.parse(2)
    const corner = 3 * l.w + 1            // bottom-left floor corner of the room, no goal there
    assert.strictEqual(BP.hint(l, [corner, l.boxes[1]], l.player), null)
})

test("TrafficJam: solveSlides gives a legal first slide", () => {
    const cars = TJ.parse(TJ.LEVELS[0][0])
    const plan = TJ.solveSlides(cars)
    assert.strictEqual(plan.length, TJ.LEVELS[0][1])
    let cur = cars
    for (let s = 0; s < plan[0].k; s++) {
        assert.ok(TJ.moves(cur).some((m) => m.i === plan[0].i && m.d === plan[0].d))
        cur = TJ.apply(cur, { i: plan[0].i, d: plan[0].d })
    }
})

test("PipeFlow: hint picks a wrong tile whose neighbour towards the source is right", () => {
    const n = 5, src = 12
    const base = PF.tree(n)
    const rot = base.map(() => 0)
    assert.strictEqual(PF.hint(n, base, rot, src), null)
    // scramble one tile that needs turns
    let target = -1
    for (let i = 0; i < n * n && target < 0; i++) if (i !== src && PF.rotated(base[i], 1) !== base[i]) target = i
    rot[target] = 1
    const h = PF.hint(n, base, rot, src)
    assert.strictEqual(h.cell, target)
    let m = PF.rotated(base[target], rot[target])
    for (let k = 0; k < h.turns; k++) m = PF.rot1(m)
    assert.strictEqual(m, base[target])
    // following the hints repeatedly solves it
    const r2 = base.map(() => Math.floor(Math.random() * 4))
    for (let k = 0; k < 100; k++) {
        const hh = PF.hint(n, base, r2, src)
        if (!hh) break
        r2[hh.cell] = (r2[hh.cell] + hh.turns) % 4
    }
    assert.strictEqual(PF.lit(n, base, r2, src).length, n * n)
})

test("WaterSort: solve gives a legal pour on a hand-built position", () => {
    const tubes = [[0, 1, 0, 1], [1, 0, 1, 0], [], []]
    const plan = WS.solve(tubes, 12000)
    assert.ok(plan && plan.length > 0)
    assert.ok(WS.amount(tubes, plan[0].f, plan[0].t) > 0)
    let cur = tubes
    plan.forEach((m) => { cur = WS.pour(cur, m.f, m.t); assert.ok(cur) })
    assert.ok(WS.solved(cur))
})

test("MazeWalk: hint steps along the shortest path and flags a dead end", () => {
    const w = 6, h = 6
    const walls = MW.generate(w, h)
    const goal = w * h - 1
    const hh = MW.hint(walls, w, h, 0, [0], goal)
    const path = MW.solve(walls, w, h, 0, goal)
    assert.strictEqual(hh.next, path[1])
    assert.strictEqual(hh.left, path.length - 1)
    assert.strictEqual(hh.back, false)
    assert.strictEqual(MW.hint(walls, w, h, goal, [], goal), null)
    // standing one step off the route, the way on is back to where we came from
    let off = -1, from = -1
    for (const c of path) for (let d = 0; d < 4; d++) if (off < 0 && MW.open(walls, w, h, c, d)) {
        const n = (Math.floor(c / w) + MW.DY[d]) * w + (c % w + MW.DX[d])
        if (path.indexOf(n) < 0) { off = n; from = c }
    }
    if (off >= 0) {
        const b = MW.hint(walls, w, h, off, [0, from, off], goal)
        assert.strictEqual(b.next, from)
        assert.strictEqual(b.back, true)
    }
})

test("LightsOut: GF(2) solution clears the board and the hint is one of its cells", () => {
    for (let k = 0; k < 30; k++) {
        const p = LO.generate(1 + Math.floor(Math.random() * 12))
        const sol = LO.solution(p.b)
        assert.ok(sol.length <= p.par, "no heavier than the scramble")
        let b = p.b
        sol.forEach((c) => { b = LO.press(b, c) })
        assert.ok(LO.solved(b))
        assert.ok(sol.indexOf(LO.hint(p.b).cell) >= 0)
    }
    // a hand-built board: one press of the centre cell
    const one = LO.press(new Array(25).fill(0), 12)
    assert.deepStrictEqual(LO.hint(one), { cell: 12, left: 1 })
    assert.strictEqual(LO.hint(new Array(25).fill(0)), null)
    // an unsolvable board does not exist (all 2^25 boards reachable?) no: only a quarter are; an unreachable one gives null
    const odd = new Array(25).fill(0); odd[0] = 1
    assert.strictEqual(LO.solution(odd), null)
})

test("Merge2048: the hint is a legal move and a full game of hints reaches a big tile", () => {
    const b = [2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    const d = M2.hint(b)
    assert.ok(M2.move(b, d).moved)
    assert.strictEqual(M2.hint([2, 4, 2, 4, 4, 2, 4, 2, 2, 4, 2, 4, 4, 2, 4, 2]), -1)
    let g = M2.fresh(), n = 0
    while (M2.canMove(g) && n++ < 400) { const m = M2.hint(g); assert.ok(M2.move(g, m).moved); g = M2.addTile(M2.move(g, m).b) }
    assert.ok(Math.max(...g) >= 128)
})

test("ColourClear: the hint is a real group of two or more", () => {
    const cols = 4, rows = 3
    // 1 1 2 2 / 3 1 3 2 / 3 3 3 2: a lone 1 and 2s and 3s
    const g = [1, 1, 2, 2, 3, 1, 3, 2, 3, 3, 3, 2]
    const h = CC.hint(g, cols, rows)
    assert.ok(h.length >= 2)
    assert.strictEqual(new Set(h.map((i) => g[i])).size, 1)
    assert.deepStrictEqual(CC.hint([1, 2, 3, 2, 3, 1], 3, 2), null)
})

test("FloodFill: the hint colour is a legal different colour that grows the region", () => {
    const cols = 3, rows = 3
    const g = [0, 1, 1, 0, 2, 2, 0, 2, 2]
    const k = FF.bestColour(g, cols, rows, 3)
    assert.ok(k !== g[0])
    assert.ok(FF.sizeAfter(g, cols, rows, k) > FF.region(g, cols, rows, 0).length)
})

test("KnightsTour: the hint is a legal knight move that can still finish the tour", () => {
    const n = 6
    let path = [0]
    while (path.length < n * n) {
        const h = KT.hintInfo(n, path, 20000)
        assert.ok(KT.legal(n, path).indexOf(h.cell) >= 0)
        path.push(h.cell)
    }
    assert.strictEqual(new Set(path).size, n * n)
    assert.strictEqual(KT.hintInfo(5, [0], 20000).tour, true)
})

test("EightQueens: the hint square is safe, completable, and forced squares are named", () => {
    const n = 6
    const qs = [1, 9]                               // row 0 col 1, row 1 col 3
    const h = EQ.hint(n, qs)
    assert.ok(h.cell !== undefined && EQ.badCells(n, qs.concat([h.cell])).length === 0)
    assert.ok(EQ.solveWith(n, qs.concat([h.cell])))
    // seven queens placed in an 8-queens solution: the last row has one safe square
    const sol = EQ.solveWith(8, [])
    const placed = []
    for (let r = 0; r < 7; r++) placed.push(r * 8 + sol[r])
    const last = EQ.hint(8, placed)
    assert.strictEqual(last.forced, true)
    assert.strictEqual(last.cell, 7 * 8 + sol[7])
    assert.strictEqual(EQ.hint(4, [0, 1]), null)    // clashing queens: nothing to suggest
})

test("Hanoi: the hint is the optimal next move from any position", () => {
    let pegs = [[4, 3, 2, 1], [], []], n = 0, m
    while ((m = HG.hanoiMove(pegs, 2)) && n < 50) {
        const top = pegs[m.to].length ? pegs[m.to][pegs[m.to].length - 1] : 99
        assert.ok(pegs[m.from][pegs[m.from].length - 1] < top, "legal")
        pegs[m.to].push(pegs[m.from].pop()); n++
    }
    assert.strictEqual(n, 15)
    // 4 and 3 on A, 2 on B, 1 on C: 4 needs the rest on B, 3 needs 2 and 1 on C, 2 needs 1 on A, so disk 1 goes to A first
    assert.deepStrictEqual(HG.hanoiMove([[4, 3], [2], [1]], 2), { from: 2, to: 0, disk: 1 })
    assert.strictEqual(HG.hanoiLeft([[4, 3, 2, 1], [], []], 2), 15)
    assert.strictEqual(HG.hanoiLeft([[], [], [4, 3, 2, 1]], 2), 0)
    assert.strictEqual(HG.hanoiMove([[], [], [3, 2, 1]], 2), null)
})

test("SlidePuzzle: the hint slides a tile next to the gap and reaches the solution", () => {
    const one = [1, 2, 3, 4, 5, 6, 7, 0, 8]           // one move from solved
    const h = HG.slideHint(one, 3)
    assert.deepStrictEqual([h.tile, h.pos, h.blank, h.left], [8, 8, 7, 1])
    let t = [1, 2, 3, 4, 0, 6, 7, 5, 8]
    for (let k = 0; k < 40 && HG.manhattan(t, 3) > 0; k++) {
        const s = HG.slideHint(t, 3)
        assert.strictEqual(Math.abs(s.pos - s.blank) === 1 || Math.abs(s.pos - s.blank) === 3, true)
        t = t.slice(); t[s.blank] = t[s.pos]; t[s.pos] = 0
    }
    assert.strictEqual(HG.manhattan(t, 3), 0)
    assert.strictEqual(HG.slideHint([1, 2, 3, 4, 5, 6, 7, 8, 0], 3), null)
})

test("PegSolitaire: the hint is a legal jump on a line to one peg", () => {
    let b = PS.start(), n = 0
    while (PS.pegs(b) > 1 && n++ < 40) {
        const h = PS.hint(b)
        assert.strictEqual(h.win, true)
        assert.ok(PS.jumps(b, h.from).some((j) => j[0] === h.to && j[1] === h.over))
        b = PS.apply(b, h.from, h.to, h.over)
    }
    assert.strictEqual(PS.pegs(b), 1)
    // hand-built: two pegs in a row with a hole after them
    const small = new Array(49).fill(-1)
    for (let i = 0; i < 49; i++) { const r = Math.floor(i / 7), c = i % 7; if (!((r < 2 || r > 4) && (c < 2 || c > 4))) small[i] = 0 }
    small[22] = 1; small[23] = 1                      // row 3: cols 1 and 2, hole at col 3
    const h2 = PS.hint(small)
    assert.deepStrictEqual([h2.from, h2.to, h2.over, h2.win], [22, 24, 23, true])
    // a jump exists but the far peg can never join the others: no win, and the hint says so
    const dead = small.slice(); dead[10] = 1
    assert.strictEqual(PS.hint(dead).hopeless, true)
    assert.strictEqual(PS.hint(small.map((v) => v === 1 ? 0 : v)), null)
})

test("Mahjong: the hint is a free matching pair", () => {
    // a row A B B A: only the two ends are free, and taking them frees the B pair
    const mk = (l, r, c, f) => ({ l, r, c, f, gone: false })
    const list = [mk(0, 0, 0, 0), mk(0, 0, 1, 1), mk(0, 0, 2, 1), mk(0, 0, 3, 0)]
    const h = MJ.hint(list)
    assert.deepStrictEqual([h.a, h.b, h.freed], [0, 3, 2])
    assert.ok(MJ.free(list[h.a], list) && MJ.free(list[h.b], list))
    assert.strictEqual(list[h.a].f, list[h.b].f)
    assert.strictEqual(MJ.hint([mk(0, 0, 0, 0), mk(0, 0, 1, 1)]), null)
    assert.strictEqual(h.win, true)
})

test("CodeBreaker: the hint fits every earlier clue", () => {
    const secret = [2, 0, 3, 3]
    const guesses = []
    for (let k = 0; k < 8; k++) {
        const c = HG.codeHint(guesses, true)
        assert.ok(c, "a fitting code exists")
        const [black, white] = HG.codeScore(secret, c)
        guesses.forEach((g) => assert.deepStrictEqual(HG.codeScore(c, g.g), [g.black, g.white]))
        if (black === 4) { assert.deepStrictEqual(c, secret); return }
        guesses.push({ g: c, black, white })
    }
    assert.fail("hints did not crack the code in 8 tries")
})
test("CodeBreaker: without repeats the hint uses four different colours", () => {
    const c = HG.codeHint([{ g: [0, 1, 2, 3], black: 1, white: 1 }], false)
    assert.strictEqual(new Set(c).size, 4)
})

test("Memory: the hint turns a known pair, a known mate, or an unseen card", () => {
    const cards = ["A", "B", "A", "B", "C", "C"]
    const none = [false, false, false, false, false, false]
    assert.deepStrictEqual(HG.memoryHint(cards, none, none, []), { a: 0, b: -1, kind: "unseen" })
    const seen = [true, false, true, false, false, false]
    assert.deepStrictEqual(HG.memoryHint(cards, seen, none, []), { a: 0, b: 2, kind: "pair" })
    assert.deepStrictEqual(HG.memoryHint(cards, [true, true, true, false, false, false], [true, false, true, false, false, false], [1]), { a: 3, b: -1, kind: "unseen" })
    assert.deepStrictEqual(HG.memoryHint(cards, [true, true, false, true, false, false], none, [1]), { a: 3, b: -1, kind: "mate" })
})
