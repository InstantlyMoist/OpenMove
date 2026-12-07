const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const MJ = load("Mahjong"), PG = load("PegSolitaire"), WS = load("WaterSort"), BP = load("BoxPusher")

// ---------- Mahjong ----------
const tile = (c, f, l = 0, r = 0, gone = false) => ({ l, r, c, f, gone })
test("Mahjong: free tiles with all different faces is stuck (shuffle or new game)", () => {
    assert.equal(MJ.status([tile(0, 0), tile(1, 1), tile(2, 2)]), "stuck")
})
test("Mahjong: two free tiles with the same face is a move", () => {
    const l = [tile(0, 4), tile(1, 1), tile(2, 4)]
    assert.deepEqual(MJ.findPair(l), [0, 2])
    assert.equal(MJ.status(l), "play")
})
test("Mahjong: a matching tile that is blocked does not count", () => {
    assert.equal(MJ.status([tile(0, 4), tile(1, 4), tile(2, 7)]), "stuck")            // middle tile has both sides taken
    assert.equal(MJ.status([tile(0, 4), tile(0, 4, 1), tile(1, 7)]), "stuck")         // layer 1 tile lies on the first
    assert.equal(MJ.status([tile(0, 4), tile(0, 7, 1), tile(0, 7, 0, 1)]), "play")    // the layer 1 tile is free itself and matches
})
test("Mahjong: a cleared board is won; the full layout starts playable-sized", () => {
    assert.equal(MJ.status([tile(0, 1, 0, 0, true)]), "won")
    assert.equal(MJ.layout().length, 80)
})

// ---------- Peg Solitaire ----------
const board = (...cells) => { const b = PG.start().map(v => v === -1 ? -1 : 0); cells.forEach(c => { b[c] = 1 }); return b }
test("Peg: the start position can play on", () => {
    assert.equal(PG.status(PG.start()), "play")
    assert.equal(PG.pegs(PG.start()), 32)
})
test("Peg: several pegs and no jump is stuck", () => {
    assert.equal(PG.status(board(2, 24)), "stuck")
})
test("Peg: almost stuck, one jump left is not stuck", () => {
    assert.equal(PG.status(board(23, 24)), "play")           // 23 jumps over 24 into 25
})
test("Peg: one peg is won, not stuck", () => {
    assert.equal(PG.status(board(24)), "won")
    assert.equal(PG.status(board(10)), "won")
})
test("Peg: jumps exist but one peg can no longer be reached", () => {
    assert.equal(PG.canFinish(board(2, 23, 24), 8000), false)
    assert.equal(PG.status(board(2, 23, 24)), "hopeless")
    assert.equal(PG.canFinish(board(22, 23, 25), 8000), true)
    assert.equal(PG.status(board(22, 23, 25)), "play")
})
test("Peg: hitting the search cap never claims hopeless", () => {
    assert.equal(PG.canFinish(board(2, 23, 24), 1), null)
    assert.equal(PG.status(board(2, 23, 24), 1), "play")
    assert.equal(PG.status(PG.start(), 50), "play")
})

// ---------- Water Sort ----------
test("Water Sort: no allowed pour at all is stuck", () => {
    assert.equal(WS.status([[0, 1], [1, 0]]), "stuck")
})
test("Water Sort: pouring a single-colour tube into an empty one is not a move", () => {
    assert.deepEqual(WS.legalMoves([[0, 0, 0, 0], []]), [])
    assert.equal(WS.status([[0, 0], []]), "stuck")
})
test("Water Sort: only pointless pours left (colour can never be completed) is stuck", () => {
    // pours exist (the 1 on tube 0 onto tube 1), but colour 1 has two layers and can never fill a tube
    const t = [[0, 0, 0, 1], [1], [0]]
    assert.ok(WS.legalMoves(t).length > 0)
    assert.equal(WS.status(t), "stuck")
})
test("Water Sort: almost stuck, one useful pour finishes it", () => {
    assert.equal(WS.status([[0, 0, 0, 1], [1, 1, 1], [0]]), "play")
})
test("Water Sort: sorted is won, not stuck", () => {
    assert.equal(WS.status([[0, 0, 0, 0], [1, 1, 1, 1], []]), "won")
})
test("Water Sort: search cap hit reports not stuck", () => {
    assert.equal(WS.solvable([[0, 0, 0, 1], [1], [0]], 1), null)
    assert.equal(WS.status([[0, 0, 0, 1], [1], [0]], 1), "play")
})
test("Water Sort: generated levels are never stuck", () => {
    for (let n = 3; n <= 5; n++) {
        const g = WS.generate(n)
        assert.ok(g)
        assert.equal(WS.status(g.tubes), "play")
    }
})

// ---------- Box Pusher ----------
const mk = rows => { BP.levels.push(rows); return BP.parse(BP.levels.length - 1) }
test("Box Pusher: no shipped level starts in a dead position", () => {
    for (let i = 0; i < BP.levels.length; i++) {
        const l = BP.parse(i)
        assert.deepEqual(BP.deadBoxes(l, l.boxes), [], `level ${i + 1}`)
    }
})
test("Box Pusher: a box in a corner off a goal is dead", () => {
    const l = mk(["######", "#$  .#", "#  @ #", "######"])
    assert.deepEqual(BP.deadBoxes(l, l.boxes), [7])
})
test("Box Pusher: a box against a wall with no goal along it is dead, one with a goal is not", () => {
    const l = mk(["#######", "#     #", "#  $@.#", "#  .  #", "#######"])
    assert.deepEqual(BP.deadBoxes(l, [17]), [])               // the goal is on the same row
    const m = mk(["#######", "#  .  #", "#  $@ #", "#     #", "#######"])
    assert.deepEqual(BP.deadBoxes(m, [17]), [])               // middle of the room is alive
    const n = mk(["#######", "#  .  #", "#     #", "#  $@ #", "#######"])
    assert.deepEqual(BP.deadBoxes(n, [24]), [24])             // bottom row, goal is on another row
})
test("Box Pusher: a box on a goal in a corner is fine", () => {
    const l = mk(["#####", "#*  #", "#  @#", "#####"])
    assert.deepEqual(BP.deadBoxes(l, l.boxes), [])
})
test("Box Pusher: a frozen 2x2 block of boxes is dead unless all are on goals", () => {
    const rows = ["########", "#  .   #", "#      #", "#  $$  #", "#  $$ @#", "#.     #", "########"]
    const l = mk(rows)
    assert.deepEqual(BP.deadBoxes(l, l.boxes).sort((a, b) => a - b), [27, 28, 35, 36])
    const done = mk(["########", "#      #", "#      #", "#  **  #", "#  ** @#", "#      #", "########"])
    assert.deepEqual(BP.deadBoxes(done, done.boxes), [])
})
