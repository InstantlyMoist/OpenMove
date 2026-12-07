const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const GH = load("GameHints")

const empty = (n, v) => new Array(n).fill(v)

test("noughts: completes three, and blocks when it cannot win", () => {
    const g = ["X", "X", "", "O", "O", "", "", "", ""]
    const h = GH.tttHint(g)
    assert.equal(h.cell, 2)
    assert.match(h.why, /three in a row/)
    const b = ["O", "O", "", "", "X", "", "", "", ""]
    const h2 = GH.tttHint(b)
    assert.equal(h2.cell, 2)
    assert.match(h2.why, /Blocks/)
    assert.deepEqual(g, ["X", "X", "", "O", "O", "", "", "", ""])    // input untouched
    assert.equal(GH.tttHint(["X", "O", "X", "O", "X", "O", "O", "X", "O"]), null)
})

test("four in a row: wins, blocks, and the opening is a legal column", () => {
    let b = empty(42, 0)
    for (const r of [5, 4, 3]) b[r * 7 + 3] = 1
    b[5 * 7] = 2; b[5 * 7 + 1] = 2
    let h = GH.c4Hint(b, 4)
    assert.equal(h.col, 3)
    assert.match(h.why, /Wins/)
    b = empty(42, 0)
    for (const r of [5, 4, 3]) b[r * 7] = 2
    b[5 * 7 + 3] = 1; b[5 * 7 + 4] = 1
    h = GH.c4Hint(b, 4)
    assert.equal(h.col, 0)
    assert.match(h.why, /Blocks/)
    h = GH.c4Hint(empty(42, 0), 4)
    assert.ok(h.col >= 0 && h.col < 7)
    const full = empty(42, 1); assert.equal(GH.c4Hint(full, 3), null)
})

test("gomoku: finishes five, blocks five, opens in the centre", () => {
    let b = empty(225, 0)
    for (let c = 3; c <= 6; c++) b[7 * 15 + c] = 1
    for (let c = 3; c <= 5; c++) b[10 * 15 + c] = 2
    let h = GH.gmHint(b)
    assert.ok(h.cell === 7 * 15 + 2 || h.cell === 7 * 15 + 7)
    assert.match(h.why, /Wins/)
    b = empty(225, 0)
    for (let c = 3; c <= 6; c++) b[7 * 15 + c] = 2
    b[3 * 15 + 3] = 1; b[3 * 15 + 4] = 1
    h = GH.gmHint(b)
    assert.ok(h.cell === 7 * 15 + 2 || h.cell === 7 * 15 + 7)
    assert.match(h.why, /Blocks five/)
    assert.equal(GH.gmHint(empty(225, 0)).cell, 112)
})

test("reversi: the hint is a legal move, and a corner when one is on offer", () => {
    const g = empty(64, 0)
    g[27] = g[36] = 2; g[28] = g[35] = 1
    const h = GH.rvHint(g)
    assert.ok(GH.rvMoves(g, 1).includes(h.cell))
    const c = empty(64, 0)
    c[1] = 2; c[2] = 1; c[27] = 1; c[36] = 2
    const hc = GH.rvHint(c)
    assert.equal(hc.cell, 0)
    assert.equal(hc.why, "Takes a corner")
    assert.equal(GH.rvHint(empty(64, 2)), null)
})

test("dots and boxes: completes a box first, otherwise a safe line", () => {
    const k = 5, H = empty(30, 0), V = empty(30, 0)
    H[0] = 1; H[5] = 1; V[0] = 1                        // box 0 has three sides, the fourth is V[1]
    let h = GH.dbHint(k, H, V)
    assert.deepEqual([h.kind, h.i], ["v", 1])
    assert.match(h.why, /Completes a box/)
    h = GH.dbHint(k, empty(30, 0), empty(30, 0))
    assert.match(h.why, /safe/)
    // every free edge now gives something away: pick the cheapest
    const H2 = empty(30, 0), V2 = empty(30, 0)
    for (let i = 0; i < 30; i++) { H2[i] = 1; V2[i] = 1 }
    H2[0] = 0; V2[0] = 0
    h = GH.dbHint(k, H2, V2)
    assert.ok(h.kind === "h" || h.kind === "v")
})

test("sea battle: hunts next to a hit, otherwise the densest cell, never a shot cell", () => {
    const shots = empty(100, 0), resolved = empty(100, false)
    shots[44] = 2; shots[45] = 2
    let h = GH.seaHint(shots, resolved, [3])
    assert.ok(h.cell === 43 || h.cell === 46)
    assert.match(h.why, /hit/)
    const s2 = empty(100, 0)
    for (let i = 0; i < 100; i++) if (i % 10 < 8 && i % 10 >= 2 || i < 20) s2[i] = 1       // lots of misses
    h = GH.seaHint(s2, resolved, [5, 4])
    assert.equal(s2[h.cell], 0)
    // a sunk ship's cells and their neighbours are not offered
    const s3 = empty(100, 0), r3 = empty(100, false)
    s3[55] = 2; s3[56] = 2; r3[55] = true; r3[56] = true
    h = GH.seaHint(s3, r3, [5])
    assert.notEqual(h.cell, 54); assert.notEqual(h.cell, 57)
})
