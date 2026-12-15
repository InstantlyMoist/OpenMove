const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const D = load("Dominoes")
const GS = load("GameSave")

// small seeded random generator so games are repeatable
function rng(seed) { let x = seed >>> 0 || 1; return () => { x ^= x << 13; x >>>= 0; x ^= x >>> 17; x ^= x << 5; x >>>= 0; return x / 4294967296 } }
const line = (main, sp = -1, north = [], south = []) => ({ main: main.map(([a, b]) => ({ a, b })), sp, north: north.map(([a, b]) => ({ a, b })), south: south.map(([a, b]) => ({ a, b })) })
const cfg = (variant, n = 2, set = 6, target = 100) => ({ variant, n, set, target })

test("sets: 28 and 55 tiles, hand sizes", () => {
    assert.equal(D.allTiles(6).length, 28)
    assert.equal(D.allTiles(9).length, 55)
    assert.equal(D.maxFor(9, 2), 6)
    assert.equal(D.maxFor(9, 3), 9)
    const g = D.newGame(cfg("draw", 3, 9), rng(1))
    assert.deepEqual(g.hands.map((h) => h.length + (h === g.hands[g.last.p] ? 1 : 0)), [12, 12, 12])
    assert.equal(g.yard.length, 55 - 36)
})

test("first round: the holder of the highest double leads with it", () => {
    for (let seed = 1; seed < 40; seed++) {
        const g = D.newGame(cfg("block", 4), rng(seed))
        const doubles = [].concat(...g.hands, [g.last.t]).filter((t) => t[0] === t[1]).map((t) => t[0])
        assert.equal(g.last.t[0] === g.last.t[1] ? g.last.t[0] : -1, Math.max(-1, ...doubles))
        assert.equal(g.line.main.length, 1)
        assert.equal(g.turn, (g.last.p + 1) % 4)
    }
})

test("opener falls back to the heaviest tile without doubles", () => {
    const o = D.opener([[[0, 1], [2, 5]], [[3, 4], [1, 6]]])
    assert.deepEqual(o, { p: 1, i: 1, r: 76 })       // 1-6 and 2-5 both have 7 pips; the higher end wins
    assert.deepEqual(D.opener([[[6, 6]], [[5, 5]]]), { p: 0, i: 0, r: 1126 })
})

test("legal moves follow the open ends, any tile may lead", () => {
    const g = D.newGame(cfg("block"), rng(5))
    g.line = line([[3, 5]]); g.hands[0] = [[3, 3], [0, 1], [5, 6], [2, 4]]
    const mv = D.legal(g, 0).map((m) => m.i + m.side).sort()
    assert.deepEqual(mv, ["0L", "2R"])
    g.line = D.newLine()
    assert.equal(D.legal(g, 0).length, 4)
})

test("placing orients the tile on each end", () => {
    const L = line([[2, 4]])
    D.place(L, [4, 6], "R", false); D.place(L, [1, 2], "L", false)
    assert.deepEqual(L.main.map((x) => [x.a, x.b]), [[1, 2], [2, 4], [4, 6]])
    assert.deepEqual(D.ends(L).map((e) => e.side + e.v), ["L1", "R6"])
})

test("All Fives: sum of ends, doubles count both halves, only multiples of five score", () => {
    assert.equal(D.endsSum(line([[5, 5]], 0)), 10)
    assert.equal(D.fivesPts(line([[5, 5]], 0)), 10)
    assert.equal(D.fivesPts(line([[6, 6]], 0)), 0)
    assert.equal(D.endsSum(line([[2, 3]])), 5)
    assert.equal(D.endsSum(line([[3, 3], [3, 4]], 0)), 6 + 4)      // spinner at left end counts double
    assert.equal(D.fivesPts(line([[1, 2], [2, 3]])), 0)            // 1 + 3 = 4
    assert.equal(D.fivesPts(line([[2, 3], [3, 4], [4, 6]])), 0)    // 2 + 6 = 8
    assert.equal(D.fivesPts(line([[2, 3], [3, 4], [4, 3]])), 5)    // 2 + 3 = 5
})

test("spinner: the first double becomes the spinner, arms open when both sides have a tile", () => {
    const L = D.newLine()
    D.place(L, [3, 4], "C", true)
    D.place(L, [4, 4], "R", true)
    assert.equal(L.sp, 1)
    assert.equal(D.armsOpen(L), false)
    assert.equal(D.ends(L).length, 2)
    D.place(L, [4, 5], "R", true)
    assert.equal(D.armsOpen(L), true)
    assert.deepEqual(D.ends(L).map((e) => e.side + e.v), ["L3", "R5", "N4", "S4"])
    D.place(L, [4, 6], "N", true)
    assert.equal(D.endValue(L, "N"), 6)
    assert.equal(L.north[0].a, 4)
    D.place(L, [1, 3], "L", true)      // spinner index follows the line growing on the left
    assert.equal(L.sp, 2)
    assert.equal(D.armsOpen(L), true)
    // a second double is not a spinner
    D.place(L, [6, 6], "N", true)
    assert.equal(L.sp, 2)
})

test("spinner at the left end: arms open only after a tile on the other side too", () => {
    const L = D.newLine()
    D.place(L, [2, 2], "C", true)
    D.place(L, [2, 5], "L", true)
    assert.equal(L.sp, 1)
    assert.equal(D.armsOpen(L), false)
    D.place(L, [2, 1], "R", true)
    assert.equal(D.armsOpen(L), true)
    assert.equal(D.endsSum(L), 5 + 1)          // the empty spinner arms count nothing
})

test("block variant never has a spinner or drawing", () => {
    const g = D.newGame(cfg("block"), rng(9))
    D.place(g.line, [4, 4], "C", false)
    assert.equal(g.line.sp, -1)
    g.line = line([[1, 1]]); g.hands[0] = [[2, 3]]
    assert.equal(D.canDraw(g, 0), false)
    assert.equal(D.mustPass(g, 0), true)
})

test("draw variant: draw while the boneyard has tiles, pass once empty", () => {
    const g = D.newGame(cfg("draw"), rng(9))
    g.line = line([[1, 1]]); g.hands[0] = [[2, 3]]; g.yard = [[0, 1]]
    assert.equal(D.canDraw(g, 0), true)
    assert.equal(D.mustPass(g, 0), false)
    D.drawTile(g, 0)
    assert.equal(D.canDraw(g, 0), false)
    assert.equal(D.legal(g, 0).length, 2)       // the drawn 0-1 fits either end
    g.hands[0] = [[2, 3]]; g.yard = []
    assert.equal(D.mustPass(g, 0), true)
})

test("playing out: winner scores the others' pips; All Fives rounds to 5", () => {
    let g = D.newGame(cfg("draw", 3, 6, 1000), rng(2))
    g.line = line([[1, 2]]); g.hands = [[[2, 3]], [[0, 1], [6, 6]], [[4, 5]]]; g.turn = 0
    D.play(g, 0, 0, "R")
    assert.equal(g.over.kind, "out")
    assert.equal(g.over.winner, 0)
    assert.equal(g.over.pts, 1 + 12 + 9)
    assert.equal(g.scores[0], 22)
    g = D.newGame(cfg("fives", 3, 6, 1000), rng(2))
    g.line = line([[1, 2]]); g.hands = [[[2, 3]], [[0, 1], [6, 6]], [[4, 5]]]; g.turn = 0; g.scores = [0, 0, 0]
    D.play(g, 0, 0, "R")      // ends 1 + 3 = 4: no play score; hands 22 -> 20
    assert.equal(g.scores[0], 20)
    assert.equal(g.lead, 0)
})

test("All Fives scores the ends when a tile is played", () => {
    const g = D.newGame(cfg("fives"), rng(3))
    g.line = line([[2, 3]]); g.hands = [[[3, 6], [1, 1]], [[0, 0], [0, 1]]]; g.turn = 0; g.scores = [0, 0]
    assert.equal(D.preview(g, 0, 0, "R"), 0)       // 2 + 6 = 8
    g.hands[0] = [[3, 3], [1, 1]]
    assert.equal(D.preview(g, 0, 0, "R"), 0)       // 2 + 6 = 8
    g.hands[0] = [[2, 4], [1, 1]]
    assert.equal(D.play(g, 0, 0, "L"), 0)          // ends 4 + 3 = 7
    g.turn = 0; g.hands[0] = [[3, 3], [1, 1]]
    assert.equal(D.play(g, 0, 0, "R"), 10)         // ends 4 + double 3 (6) = 10
    assert.equal(g.scores[0], 10)
    assert.equal(g.turn, 1)
})

test("blocked round: lowest hand wins, a tie scores nothing, passes are recorded", () => {
    let g = D.newGame(cfg("block", 2, 6, 1000), rng(4))
    g.line = line([[1, 2]]); g.hands = [[[5, 6]], [[3, 3], [6, 6]]]; g.turn = 0
    D.pass(g, 0)
    assert.equal(g.over, null)
    assert.deepEqual(g.nots[0].sort(), [1, 2])
    D.pass(g, 1)
    assert.equal(g.over.kind, "blocked")
    assert.equal(g.over.winner, 0)
    assert.equal(g.over.pts, 18 - 11)
    g = D.newGame(cfg("block", 2, 6, 1000), rng(4))
    g.line = line([[1, 2]]); g.hands = [[[5, 6]], [[5, 6]]]
    D.pass(g, 0); D.pass(g, 1)
    assert.equal(g.over.winner, -1)
    assert.equal(g.over.kind, "tie")
    assert.deepEqual(g.scores, [0, 0])
})

test("game ends when someone reaches the target", () => {
    const g = D.newGame(cfg("block", 2, 6, 20), rng(6))
    g.line = line([[1, 2]]); g.hands = [[[2, 3]], [[6, 6], [5, 5]]]; g.turn = 0
    D.play(g, 0, 0, "R")
    assert.equal(g.champion, 0)
    const h = D.newGame(cfg("block", 2, 6, 100), rng(6))
    h.line = line([[1, 2]]); h.hands = [[[2, 3]], [[6, 6], [5, 5]]]; h.turn = 0
    D.play(h, 0, 0, "R")
    assert.equal(h.champion, -1)
    D.nextRound(h, rng(7))
    assert.equal(h.round, 2)
    assert.equal(h.turn, 0)
    assert.equal(h.line.main.length, 0)
})

function layoutOk(L, W, H) {
    const r = D.layout(L, W, H)
    assert.ok(r.ok && r.h <= H, "fits " + r.h + " in " + H)
    for (const it of r.items) {
        assert.ok(it.x >= -0.001 && it.x + it.w <= W + 0.001, "inside width")
        assert.ok(it.y >= -0.001 && it.y + it.h <= H + 0.001, "inside height " + (it.y + it.h) + " " + H)
    }
    for (let i = 0; i < r.items.length; i++) for (let j = i + 1; j < r.items.length; j++) {
        const a = r.items[i], b = r.items[j]
        assert.ok(a.x + a.w <= b.x + 0.001 || b.x + b.w <= a.x + 0.001 || a.y + a.h <= b.y + 0.001 || b.y + b.h <= a.y + 0.001, "no overlap")
    }
}

// plays whole games with the computer in every seat, checking every state on the way
function playGame(variant, n, set, level, seed, check) {
    const rnd = rng(seed)
    const g = D.newGame(cfg(variant, n, set, 120), rnd)
    let guard = 0
    while (!g.over && guard++ < 1000) {
        const p = g.turn
        if (D.mustPass(g, p)) D.pass(g, p)
        else if (D.canDraw(g, p)) D.drawTile(g, p)
        else {
            const m = D.aiMove(g, p, level, rnd)
            const legal = D.legal(g, p)
            assert.ok(legal.some((x) => x.i === m.i && x.side === m.side), "AI move is legal")
            D.play(g, p, m.i, m.side)
        }
        if (check) check(g)
    }
    assert.ok(g.over, "round finishes")
    return g
}

test("computer never plays illegally; every state stays a valid, fitting game", () => {
    for (const variant of ["block", "draw", "fives"]) for (const [n, set] of [[2, 6], [3, 6], [4, 6], [3, 9], [4, 9]]) for (let level = 0; level < 3; level++)
        for (let seed = 1; seed <= 6; seed++)
            playGame(variant, n, set, level, seed * 17 + level, (g) => {
                assert.ok(D.valid(JSON.parse(JSON.stringify(g))), "valid state")
                layoutOk(g.line, 858, 640)
            })
})

test("layout fits a line with every tile played, even double-nine with open arms", () => {
    const L = D.newLine()
    const main = D.allTiles(9).filter((t) => t[0] !== t[1])
    L.main = main.slice(0, 36).map((t) => ({ a: t[0], b: t[1] })); L.sp = 18
    L.main[18] = { a: 4, b: 4 }
    L.north = main.slice(36, 46).map((t) => ({ a: t[0], b: t[1] }))
    L.south = main.slice(46, 54).map((t) => ({ a: t[0], b: t[1] }))
    assert.equal(D.armsOpen(L), true)
    layoutOk(L, 858, 640)
    layoutOk(line(D.allTiles(6)), 858, 640)      // 28 tiles in one row-wrapped line, doubles upright
})

test("hard computer beats the random one over many games", () => {
    let hard = 0, easy = 0
    for (let seed = 1; seed <= 150; seed++) {
        const rnd = rng(seed)
        const g = D.newGame(cfg("fives", 2, 6, 100000), rnd)
        let guard = 0
        while (!g.over && guard++ < 1000) {
            const p = g.turn
            if (D.mustPass(g, p)) D.pass(g, p)
            else if (D.canDraw(g, p)) D.drawTile(g, p)
            else { const m = D.aiMove(g, p, p === 0 ? 2 : 0, rnd); D.play(g, p, m.i, m.side) }
        }
        if (g.scores[0] > g.scores[1]) hard++; else if (g.scores[1] > g.scores[0]) easy++
    }
    assert.ok(hard > easy * 1.3, `hard ${hard} vs easy ${easy}`)
})

test("saved games: valid ones load, junk is rejected", () => {
    const g = playGame("fives", 3, 6, 1, 3)
    const text = JSON.stringify({ rec: [1, 2], g })
    const okFn = (o) => D.valid(o.g)
    assert.ok(GS.parse(text, okFn))
    const bad = (mut) => { const c = JSON.parse(text); mut(c.g); return GS.parse(JSON.stringify(c), okFn) }
    assert.equal(bad((x) => { x.hands[0][0] = [1, 9] }), null)               // tile outside the set
    assert.equal(bad((x) => { x.hands[0].push(x.hands[0][0]) }), null)       // duplicate tile
    assert.equal(bad((x) => { x.hands[1].pop() }), null)                     // missing tile
    assert.equal(bad((x) => { x.turn = 7 }), null)
    assert.equal(bad((x) => { x.cfg.variant = "poker" }), null)
    assert.equal(bad((x) => { x.line.main[0].b = (x.line.main[0].b + 1) % 7; x.line.main.push({ a: 0, b: 0 }) }), null)
    assert.equal(bad((x) => { delete x.line }), null)
    assert.equal(GS.parse("not json", okFn), null)
    assert.equal(GS.parse("{}", okFn), null)
})

test("layout: a long line snakes with upright corner tiles, arms stand above and below the spinner", () => {
    const main = D.allTiles(6).filter((t) => t[0] !== t[1]).slice(0, 22)
    const L = line(main.map((t, k) => (k ? [main[k - 1][1], t[1]] : t)))
    const r = D.layout(L, 858, 700)
    assert.ok(r.s >= 44, "tiles stay large: " + r.s)
    const rows = new Set(r.items.filter((i) => !i.vert).map((i) => i.y + i.h / 2))
    assert.ok(rows.size >= 3, "several rows")
    const corners = r.items.filter((i) => i.vert && i.k === "t" && i.a !== i.b)
    assert.ok(corners.length >= 2, "corner tiles stand upright")
    layoutOk(L, 858, 700)
    const A = line([[1, 2], [2, 2], [2, 3]], 1, [[2, 4], [4, 4]], [[2, 5]])
    const q = D.layout(A, 858, 700)
    const sp = q.items.find((i) => i.k === "t" && i.a === 2 && i.b === 2 && i.vert && i.x === 858 / 2 - q.s / 2)
    assert.ok(sp, "spinner in the middle")
    const above = q.items.filter((i) => i.y + i.h <= sp.y + 0.01 && Math.abs(i.x + i.w / 2 - 429) < 1)
    const below = q.items.filter((i) => i.y >= sp.y + sp.h - 0.01 && Math.abs(i.x + i.w / 2 - 429) < 1)
    assert.equal(above.length, 3)       // two north tiles and the end slot
    assert.equal(below.length, 2)       // one south tile and the end slot
    layoutOk(A, 858, 700)
})

test("endsSum: an arm counts only once a tile lies on it", () => {
    assert.equal(D.endsSum(line([[2, 5], [5, 5], [5, 3]], 1)), 5)
    assert.equal(D.endsSum(line([[2, 5], [5, 5], [5, 3]], 1, [[5, 1]])), 2 + 3 + 1)
})

test("valid: a finished round needs a kind and points", () => {
    const g = D.newGame(cfg("block"), rng(3))
    g.over = { winner: 0, kind: "bogus", pts: 5, left: [0, 0] }
    assert.equal(D.valid(JSON.parse(JSON.stringify(g))), false)
    g.over = { winner: 0, kind: "out", pts: "x", left: [0, 0] }
    assert.equal(D.valid(JSON.parse(JSON.stringify(g))), false)
})
