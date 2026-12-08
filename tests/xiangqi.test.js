const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const X = load("Xiangqi")

const at = (r, c) => X.idx(r, c)

// Build a position from [row, col, side, letter] entries. Red ("r") moves first unless told otherwise.
function setup(pieces, turn) {
    const st = X.empty()
    for (const [r, c, s, t] of pieces) st.b[at(r, c)] = { t, s }
    st.turn = turn || "r"
    return st
}

// Both generals on the board, away from the lines under test. Red's on 9e, Black's on 0d (not facing).
function withKings(st) {
    if (X.findKing(st.b, "r") < 0) st.b[at(9, 4)] = { t: "K", s: "r" }
    if (X.findKing(st.b, "b") < 0) st.b[at(0, 3)] = { t: "K", s: "b" }
    return st
}

function tos(ms) { return ms.map(m => m.to).sort((a, b) => a - b) }
function movesFrom(ms, r, c) { return ms.filter(m => m.from === at(r, c)) }

function countPieces(st) {
    let n = 0
    for (const p of st.b) if (p) n++
    return n
}

test("start: Red has 44 legal moves at the opening", () => {
    assert.equal(X.legalMoves(X.start()).length, 44)
})

test("start: 16 pieces each, a general per side, Red to move", () => {
    const st = X.start()
    assert.equal(countPieces(st), 32)
    assert.equal(st.turn, "r")
    assert.notEqual(X.findKing(st.b, "r"), -1)
    assert.notEqual(X.findKing(st.b, "b"), -1)
    assert.equal(X.facing(st.b), false)
})

test("evaluation: the opening is level", () => {
    assert.equal(X.evalFor(X.start(), "r"), 0)
})

test("general: stays in its palace", () => {
    const st = setup([[9, 3, "r", "K"], [0, 5, "b", "K"]])
    const tos0 = tos(movesFrom(X.legalMoves(st), 9, 3))
    assert.deepEqual(tos0, [at(8, 3), at(9, 4)].sort((a, b) => a - b))
})

test("advisor: moves one diagonal step inside the palace only", () => {
    const st = withKings(setup([[8, 3, "r", "A"]]))
    const ms = movesFrom(X.legalMoves(st), 8, 3)
    assert.deepEqual(tos(ms), [at(7, 4)], "the points off the palace diagonals and the own general's point are out")
})

test("elephant: can't cross the river", () => {
    const st = withKings(setup([[5, 2, "r", "E"]]))
    const ms = movesFrom(X.legalMoves(st), 5, 2).map(m => m.to).sort((a, b) => a - b)
    assert.deepEqual(ms, [at(7, 0), at(7, 4)].sort((a, b) => a - b))
})

test("elephant: its eye must be empty", () => {
    const st = withKings(setup([[7, 2, "r", "E"], [6, 1, "r", "P"]]))
    const ms = movesFrom(X.legalMoves(st), 7, 2).map(m => m.to)
    assert.ok(!ms.includes(at(5, 0)), "blocked by the soldier on the eye")
    assert.ok(ms.includes(at(5, 4)))
})

test("horse: a piece on the leg point blocks that jump", () => {
    const st = withKings(setup([[5, 4, "r", "H"], [4, 4, "b", "P"]]))
    const ms = movesFrom(X.legalMoves(st), 5, 4).map(m => m.to)
    assert.ok(!ms.includes(at(3, 3)))
    assert.ok(!ms.includes(at(3, 5)))
    assert.ok(ms.includes(at(7, 3)))
    assert.ok(ms.includes(at(7, 5)))
})

test("chariot: slides until blocked, and captures the first enemy", () => {
    const st = withKings(setup([[4, 0, "r", "R"], [4, 3, "b", "P"], [4, 6, "r", "P"]]))
    const ms = movesFrom(X.legalMoves(st), 4, 0).map(m => m.to)
    assert.ok(ms.includes(at(4, 3)), "captures the soldier")
    assert.ok(!ms.includes(at(4, 4)), "can't go past it")
    assert.ok(ms.includes(at(4, 2)))
})

test("cannon: moves without capturing, and captures only over one screen", () => {
    const st = withKings(setup([[5, 0, "r", "C"], [5, 3, "b", "R"]]))
    const ms = movesFrom(X.legalMoves(st), 5, 0).map(m => m.to)
    assert.ok(!ms.includes(at(5, 3)), "no capture without a screen")
    assert.ok(ms.includes(at(5, 2)), "a quiet move is fine")
    const st2 = withKings(setup([[5, 0, "r", "C"], [5, 1, "r", "P"], [5, 3, "b", "R"]]))
    const ms2 = movesFrom(X.legalMoves(st2), 5, 0).map(m => m.to)
    assert.ok(ms2.includes(at(5, 3)), "captures over the screen")
    assert.ok(!ms2.includes(at(5, 2)), "can't move past the screen")
})

test("soldier: forward only before the river, sideways after it", () => {
    const before = withKings(setup([[6, 4, "r", "P"]]))
    assert.deepEqual(tos(movesFrom(X.legalMoves(before), 6, 4)), [at(5, 4)])
    const after = withKings(setup([[4, 4, "r", "P"]]))
    assert.deepEqual(tos(movesFrom(X.legalMoves(after), 4, 4)), [at(3, 4), at(4, 3), at(4, 5)].sort((a, b) => a - b))
})

test("flying general: a piece that opens the file between the generals can't move", () => {
    const st = setup([[9, 4, "r", "K"], [0, 4, "b", "K"], [5, 4, "b", "R"]], "b")
    const ms = X.legalMoves(st)
    assert.ok(!ms.some(m => m.from === at(5, 4) && m.to % 9 !== 4), "the rook is pinned to the file")
    assert.ok(ms.some(m => m.from === at(5, 4) && m.to % 9 === 4), "it can still block on the file")
})

test("check: a chariot on the open file checks the general", () => {
    const st = setup([[9, 4, "r", "K"], [0, 3, "b", "K"], [2, 0, "b", "R"]], "r")
    assert.equal(X.inCheck(st, "r"), false)
    const st2 = setup([[9, 4, "r", "K"], [0, 3, "b", "K"], [2, 4, "b", "R"]], "r")
    assert.equal(X.inCheck(st2, "r"), true)
})

test("checkmate: a chariot checks the Black general and every escape is covered", () => {
    const st = setup([
        [0, 4, "b", "K"], [0, 0, "r", "R"], [1, 0, "r", "R"], [9, 3, "r", "K"]], "b")
    assert.equal(X.inCheck(st, "b"), true)
    assert.equal(X.legalMoves(st).length, 0)
    const r = X.status(st, [])
    assert.equal(r.over, true)
    assert.equal(r.winner, "r")
    assert.equal(r.text, "Checkmate")
})

test("stalemate: no legal move and no check is a loss for the side to move", () => {
    const st = setup([
        [0, 4, "b", "K"], [1, 0, "r", "R"], [5, 3, "r", "R"], [5, 5, "r", "R"], [9, 3, "r", "K"]], "b")
    assert.equal(X.inCheck(st, "b"), false)
    assert.equal(X.legalMoves(st).length, 0)
    const r = X.status(st, [])
    assert.equal(r.winner, "r")
    assert.equal(r.text, "Stalemate")
})

test("repetition: a position three times over is a draw", () => {
    const st = X.start()
    const k = X.key(st)
    assert.equal(X.status(st, [k, k]).over, false)
    const r = X.status(st, [k, k, k])
    assert.equal(r.over, true)
    assert.equal(r.winner, null)
})

test("Tablet: Medium takes a chariot that nothing defends", () => {
    const st = setup([[4, 0, "r", "R"], [4, 4, "b", "R"], [9, 4, "r", "K"], [0, 3, "b", "K"]])
    const m = X.choose(st, 1, { ms: 3000 })
    assert.equal(m.from, at(4, 0))
    assert.equal(m.to, at(4, 4))
})

test("Tablet: every level returns a legal move from the opening", () => {
    const st = X.start()
    const legal = X.legalMoves(st)
    for (const level of [0, 1, 2]) {
        const m = X.choose(st, level, { ms: 2000, rnd: () => 0.5 })
        assert.ok(legal.some(x => x.from === m.from && x.to === m.to))
    }
})

test("Tablet: returns null with no legal move", () => {
    const st = setup([
        [0, 4, "b", "K"], [1, 0, "r", "R"], [5, 3, "r", "R"], [5, 5, "r", "R"], [9, 3, "r", "K"]], "b")
    assert.equal(X.choose(st, 0), null)
})

test("random play: no piece is created, both generals stay, and the generals never face", () => {
    let seed = 987654
    const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff }
    let st = X.start()
    const hist = []
    for (let ply = 0; ply < 200; ply++) {
        hist.push(X.key(st))
        if (X.status(st, hist).over) break
        const ms = X.legalMoves(st)
        st = X.apply(st, ms[Math.floor(rnd() * ms.length)])
        assert.ok(countPieces(st) <= 32)
        assert.notEqual(X.findKing(st.b, "r"), -1)
        assert.notEqual(X.findKing(st.b, "b"), -1)
        assert.equal(X.facing(st.b), false)
    }
})

test("labels: pieces use their letters, and the Chinese characters are set", () => {
    assert.equal(X.label({ t: "H", s: "r" }), "H")
    assert.equal(X.hanzi({ t: "K", s: "r" }), "帥")
    assert.equal(X.hanzi({ t: "K", s: "b" }), "將")
})
