const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const S = load("Shogi")

const at = (r, c) => S.idx(r, c)

// Build a position from a list of [row, col, side, letter, promoted?] plus optional hands.
function setup(pieces, hands, turn) {
    const st = S.empty()
    for (const [r, c, s, t, p] of pieces) st.b[at(r, c)] = { t, s, p: !!p }
    if (hands) {
        for (const side of ["b", "w"]) for (const k of Object.keys(hands[side] || {})) st.h[side][k] = hands[side][k]
    }
    st.turn = turn || "b"
    return st
}

// Every position in these tests has both kings, so the rules that need a king have something to check.
function withKings(st) {
    st.b[at(8, 4)] = { t: "K", s: "b", p: false }
    st.b[at(0, 8)] = { t: "K", s: "w", p: false }
    return st
}

function moveTo(ms, r, c) { return ms.filter(m => m.to === at(r, c)) }

// Pieces a side owns: on the board plus in its hand. A captured piece changes owner, so only the total is fixed.
function countPieces(st, side) {
    let n = 0
    for (const p of st.b) if (p && p.s === side) n++
    for (const k of S.HAND_ORDER) n += st.h[side][k] || 0
    return n
}
function totalPieces(st) { return countPieces(st, "b") + countPieces(st, "w") }

test("start: Sente has 30 legal moves at the opening", () => {
    assert.equal(S.legalMoves(S.start()).length, 30)
})

test("start: each side has 20 pieces and one king", () => {
    const st = S.start()
    assert.equal(countPieces(st, "b"), 20)
    assert.equal(countPieces(st, "w"), 20)
    assert.notEqual(S.findKing(st.b, "b"), -1)
    assert.notEqual(S.findKing(st.b, "w"), -1)
})

test("start: the rook and bishop sit on the 2nd and 8th files", () => {
    const st = S.start()
    assert.equal(st.b[at(7, 7)].t, "R")
    assert.equal(st.b[at(7, 1)].t, "B")
    assert.equal(st.b[at(1, 1)].t, "R")
    assert.equal(st.b[at(1, 7)].t, "B")
})

test("evaluation: the opening is level", () => {
    assert.equal(S.evalFor(S.start(), "b"), 0)
})

test("capture: the taken piece goes to the capturer's hand, demoted", () => {
    const st = withKings(setup([[4, 4, "b", "R", false], [4, 0, "w", "P", false]]))
    const m = S.legalMoves(st).find(x => x.from === at(4, 4) && x.to === at(4, 0))
    assert.ok(m, "rook can capture along the rank")
    const ns = S.apply(st, m)
    assert.equal(ns.h.b.P, 1)
    assert.equal(ns.b[at(4, 0)].t, "R")
    assert.equal(ns.b[at(4, 0)].s, "b")
    assert.equal(ns.turn, "w")
})

test("promoted piece that is captured goes back to hand as its base letter", () => {
    const st = withKings(setup([[4, 4, "b", "S", false], [3, 3, "w", "B", true]]))
    const m = S.legalMoves(st).find(x => x.from === at(4, 4) && x.to === at(3, 3))
    const ns = S.apply(st, m)
    assert.equal(ns.h.b.B, 1)
})

test("drop: a dropped piece appears on the board and leaves the hand", () => {
    const st = withKings(setup([], { b: { G: 1 } }))
    const drops = S.legalMoves(st).filter(m => m.drop === "G")
    assert.ok(drops.length > 0)
    const ns = S.apply(st, drops[0])
    assert.equal(ns.h.b.G, 0)
    assert.equal(ns.b[drops[0].to].t, "G")
})

test("nifu: no second unpromoted pawn on the same file", () => {
    const st = withKings(setup([[6, 0, "b", "P", false]], { b: { P: 1 } }))
    const ms = S.legalMoves(st).filter(m => m.drop === "P")
    assert.equal(moveTo(ms, 4, 0).length, 0, "file 9 is already taken")
    assert.equal(moveTo(ms, 4, 1).length, 1, "a free file is fine")
})

test("nifu: a promoted pawn does not block the file", () => {
    const st = withKings(setup([[6, 0, "b", "P", true]], { b: { P: 1 } }))
    const ms = S.legalMoves(st).filter(m => m.drop === "P")
    assert.equal(moveTo(ms, 4, 0).length, 1)
})

test("drop: pawns and lances can't be dropped on the last rank", () => {
    const st = withKings(setup([], { b: { P: 1, L: 1, N: 1 } }))
    const ms = S.legalMoves(st)
    assert.equal(moveTo(ms.filter(m => m.drop === "P"), 0, 4).length, 0)
    assert.equal(moveTo(ms.filter(m => m.drop === "L"), 0, 4).length, 0)
    assert.equal(moveTo(ms.filter(m => m.drop === "N"), 1, 4).length, 0, "knights can't go on the last two ranks")
    assert.equal(moveTo(ms.filter(m => m.drop === "N"), 2, 4).length, 1)
})

test("promotion: a pawn that reaches the last rank must promote", () => {
    const st = withKings(setup([[1, 4, "b", "P", false]]))
    const ms = moveTo(S.legalMoves(st), 0, 4)
    assert.equal(ms.length, 1)
    assert.equal(ms[0].promote, true)
})

test("promotion: a silver entering the zone may choose", () => {
    const st = withKings(setup([[3, 4, "b", "S", false]]))
    const ms = moveTo(S.legalMoves(st), 2, 4)
    assert.equal(ms.length, 2)
    assert.deepEqual(ms.map(m => m.promote).sort(), [false, true])
})

test("promotion: a knight that reaches the last two ranks must promote", () => {
    const st = withKings(setup([[3, 3, "b", "N", false]]))
    const ms = moveTo(S.legalMoves(st), 1, 2)
    assert.equal(ms.length, 1)
    assert.equal(ms[0].promote, true)
})

test("promotion: a promoted piece can't promote again and a gold never promotes", () => {
    const st = withKings(setup([[3, 4, "b", "G", false], [3, 0, "b", "S", true]]))
    const ms = S.legalMoves(st)
    assert.equal(ms.filter(m => m.from === at(3, 4) && m.promote).length, 0)
    assert.equal(ms.filter(m => m.from === at(3, 0) && m.promote).length, 0)
})

test("moves: a lance slides until blocked", () => {
    const st = withKings(setup([[6, 4, "b", "L", false], [3, 4, "w", "P", false]]))
    const tos = S.legalMoves(st).filter(m => m.from === at(6, 4)).map(m => m.to)
    assert.deepEqual(tos.sort((a, b) => a - b), [at(3, 4), at(4, 4), at(5, 4)].sort((a, b) => a - b))
})

test("moves: a knight jumps over pieces", () => {
    const st = withKings(setup([[5, 4, "b", "N", false], [4, 4, "b", "P", false]]))
    const tos = S.legalMoves(st).filter(m => m.from === at(5, 4)).map(m => m.to).sort((a, b) => a - b)
    assert.deepEqual(tos, [at(3, 3), at(3, 5)].sort((a, b) => a - b))
})

test("check: a pawn in front of the king checks it", () => {
    const st = setup([[1, 0, "b", "P", false], [0, 0, "w", "K", false]], null, "w")
    assert.equal(S.inCheck(st, "w"), true)
})

test("check: a piece that must leave check is filtered out", () => {
    // Gote king on 9i... (row 8, col 0) is pinned by nothing here; the king must step away from the rook.
    const st = setup([[0, 0, "w", "K", false], [0, 8, "b", "R", false], [8, 4, "b", "K", false]], null, "w")
    const ms = S.legalMoves(st)
    assert.ok(ms.length > 0)
    for (const m of ms) assert.equal(m.from, at(0, 0), "only the king can answer the check on the open rank")
    assert.ok(!ms.some(m => m.to === at(0, 1)), "it can't stay on the rook's file/rank")
})

test("checkmate: a pawn checking a king with no escape", () => {
    // Gote king in the corner, Sente golds cover every square around it and defend the checking pawn.
    const st = setup([
        [0, 0, "w", "K", false], [1, 0, "b", "P", false], [2, 0, "b", "G", false],
        [2, 1, "b", "G", false], [1, 2, "b", "G", false], [8, 4, "b", "K", false]], null, "w")
    assert.equal(S.legalMoves(st).length, 0)
    const r = S.status(st, [])
    assert.equal(r.over, true)
    assert.equal(r.winner, "b")
    assert.equal(r.text, "Checkmate")
})

test("uchifuzume: a pawn drop that mates is not allowed", () => {
    const st = setup([
        [0, 0, "w", "K", false], [2, 0, "b", "G", false], [2, 1, "b", "G", false],
        [1, 2, "b", "G", false], [8, 4, "b", "K", false]], { b: { P: 1 } }, "b")
    const ms = S.legalMoves(st).filter(m => m.drop === "P")
    assert.equal(moveTo(ms, 1, 0).length, 0, "the mating drop is illegal")
    assert.ok(ms.length > 0, "other pawn drops are still legal")
})

test("repetition: the fourth occurrence of a position is a draw", () => {
    const st = S.start()
    const k = S.key(st)
    assert.equal(S.status(st, [k, k, k]).over, false)
    const r = S.status(st, [k, k, k, k])
    assert.equal(r.over, true)
    assert.equal(r.winner, null)
    assert.equal(r.draw, true)
})

test("Tablet: Medium takes a rook that nothing defends", () => {
    const st = withKings(setup([[4, 4, "b", "S", false], [3, 3, "w", "R", false]]))
    const m = S.choose(st, 1, { ms: 3000 })
    assert.equal(m.from, at(4, 4))
    assert.equal(m.to, at(3, 3))
})

test("Tablet: Hard finds a mating drop (a gold; a pawn drop would be illegal here)", () => {
    const st = setup([
        [0, 0, "w", "K", false], [2, 0, "b", "G", false], [2, 1, "b", "G", false],
        [1, 2, "b", "G", false], [8, 4, "b", "K", false]], { b: { G: 1 } }, "b")
    const m = S.choose(st, 2, { ms: 3000 })
    assert.equal(m.drop, "G")
    const r = S.status(S.apply(st, m), [])
    assert.equal(r.winner, "b")
})

test("Tablet: every level returns a legal move from the opening", () => {
    const st = S.start()
    const legal = S.legalMoves(st)
    for (const level of [0, 1]) {
        const m = S.choose(st, level, { ms: 2500, rnd: () => 0.5 })
        assert.ok(legal.some(x => x.from === m.from && x.to === m.to && !!x.promote === !!m.promote && x.drop === m.drop))
    }
})

test("Tablet: returns null when there are no legal moves", () => {
    const st = setup([[0, 0, "w", "K", false], [1, 0, "b", "P", false], [2, 0, "b", "G", false],
        [2, 1, "b", "G", false], [1, 2, "b", "G", false], [8, 4, "b", "K", false]], null, "w")
    assert.equal(S.choose(st, 0), null)
})

test("random play: pieces are never lost or created and both kings stay on the board", () => {
    let seed = 12345
    const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff }
    let st = S.start()
    const hist = []
    for (let ply = 0; ply < 150; ply++) {
        hist.push(S.key(st))
        const r = S.status(st, hist)
        if (r.over) break
        const ms = S.legalMoves(st)
        const m = ms[Math.floor(rnd() * ms.length)]
        st = S.apply(st, m)
        assert.equal(totalPieces(st), 40)
        assert.notEqual(S.findKing(st.b, "b"), -1)
        assert.notEqual(S.findKing(st.b, "w"), -1)
    }
})

test("labels: promoted pieces get a plus sign", () => {
    assert.equal(S.label({ t: "R", s: "b", p: true }), "+R")
    assert.equal(S.label({ t: "P", s: "w", p: false }), "P")
})
