const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const D = load("Draughts"), C = load("Checkers"), BT = load("Breakthrough"), K = load("Konane"), FG = load("FoxGeese")
const GO = load("GoNine"), HX = load("HexConnect"), W = load("Walls"), NM = load("Nim"), MK = load("MancalaAI")
const ML = load("MillAI"), UN = load("UltimateAI"), BG = load("Backgammon"), CH = load("Chess")

const empty = (n, v) => new Array(n).fill(v)
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b)

test("draughts: the hint is the double capture", () => {
    const b = empty(100, "")
    b[72] = "w"; b[63] = "b"; b[45] = "b"; b[1] = "b"
    const h = D.hint(b)
    assert.deepEqual(h.m.path, [72, 54, 36])
    assert.equal(h.why, "Takes two pieces")
    const start = D.start(), hs = D.hint(start)
    assert.ok(D.moves(start, "w").some(m => same(m.path, hs.m.path)))
})

test("checkers: capture is mandatory and found; the opening hint is legal", () => {
    const b = empty(64, "")
    b[42] = "w"; b[35] = "b"; b[1] = "b"
    const h = C.hint(b)
    assert.deepEqual(h.m.path, [42, 28])
    assert.equal(h.why, "Takes one piece")
    const s = C.start(), hs = C.hint(s)
    assert.ok(C.legal(s, "w").some(m => same(m.path, hs.m.path)))
})

test("breakthrough: reaching the far row wins and says so", () => {
    const b = empty(64, "")
    b[9] = "w"; b[60] = "b"
    const h = BT.hint(b)
    assert.equal(BT.reachesGoal(h.m, "w"), true)
    assert.match(h.why, /wins/)
    const s = BT.start(), hs = BT.hint(s)
    assert.ok(BT.legal(s, "w").some(m => m.from === hs.m.from && m.to === hs.m.to))
})

test("konane: the hint is a legal jump", () => {
    const b = K.start()
    b[27] = ""; b[28] = ""
    const h = K.hint(b)
    assert.ok(K.moves(b, "b").some(m => m.from === h.m.from && m.to === h.m.to))
    assert.ok(h.why.length > 0)
    assert.deepEqual(K.openingBlack(K.start()), [27, 36])
})

test("fox and geese: hints are legal for either side", () => {
    const S = FG.start()
    const g = FG.hint(S, false)
    assert.ok(FG.gooseMoves(S).some(m => m.from === g.m.from && m.to === g.m.to))
    const fox = FG.hint(S, true)
    assert.ok(FG.foxMoves(S).some(m => m.to === fox.m.to))
    assert.ok(g.why && fox.why)
})

test("go: the hint is an empty point that is legal and not the ko point", () => {
    const b = GO.newBoard()
    b[1] = 1; b[0] = 2; b[10] = 2
    const h = GO.hint(b, 1, -1, 12)
    if (h.mv >= 0) { assert.equal(b[h.mv], 0); assert.ok(GO.place(b.slice(), h.mv, 1, -1) >= 0) }
    assert.ok(h.why.length > 0)
})

test("hex: finishes the winning chain; opening hints stay on the board", () => {
    const b = HX.newBoard()
    for (let r = 0; r < 10; r++) b[r * 11 + 5] = 1
    b[3] = 2; b[4 * 11 + 2] = 2
    const h = HX.hint(b, 1, 200)
    const done = b.slice(); done[h.cell] = 1
    assert.equal(HX.won(done, 1), true)
    assert.match(h.why, /wins/)
    const h2 = HX.hint(HX.newBoard(), 1, 100)
    assert.ok(h2.cell >= 0 && h2.cell < 121)
})

test("walls: the hint is a legal move; a pawn one step away walks home", () => {
    const st = W.start()
    const h = W.hint(st)
    assert.ok(W.moves(st, "a").some(m => same(m, h.m)))
    const near = W.start(); near.pa = 1 * 9 + 4
    const hn = W.hint(near)
    assert.equal(hn.m.type, "move")
    assert.equal(Math.floor(hn.m.to / 9), 0)
})

test("nim: leaves a lost position, and says so when there is no winning move", () => {
    const h = NM.hint([3, 5, 7], false)
    assert.ok(h.m && !NM.winning(NM.apply([3, 5, 7], h.m), false))
    const none = NM.hint([1, 2, 3], false)
    assert.equal(none.m, null)
    assert.match(none.why, /^No hint/)
    const m = NM.hint([1, 1, 3], true)
    assert.ok(m.m)
})

test("mancala: a legal house of yours; the free-turn house is recognised", () => {
    const g = MK.newGame("kalah")
    const h = MK.hint(g)
    assert.ok(h.pit >= 0 && h.pit <= 5 && g.b[h.pit] > 0)
    const e = MK.newGame("kalah")
    for (const k of [0, 1, 3, 4, 5]) e.b[k] = 0
    const he = MK.hint(e)
    assert.equal(he.pit, 2)
    assert.match(he.why, /again/)
    const none = MK.newGame("kalah")
    none.b = [0, 0, 0, 0, 0, 0, 5, 1, 1, 1, 1, 1, 1, 6]
    assert.equal(MK.hint(none), null)
})

test("mill: makes the mill and takes a piece when it can", () => {
    const s = ML.newState()
    s.g[0] = 1; s.g[1] = 1; s.g[10] = 2; s.g[14] = 2; s.g[20] = 2
    s.h = [1, 6]
    const h = ML.hint(s)
    assert.equal(h.m.to, 2)
    assert.ok(h.m.rem >= 0)
    assert.match(h.why, /mill/)
    const o = ML.newState(), ho = ML.hint(o)
    assert.ok(ML.moves(o).some(m => m.f === ho.m.f && m.to === ho.m.to))
})

test("ultimate noughts: legal move for X; wins a small board when that is the only sensible play", () => {
    const s = UN.newState()
    const h = UN.hint(s, 150)
    assert.ok(UN.legal(s).includes(h.move))
    s.c[0] = 1; s.c[1] = 1; s.c[9 + 0] = 2; s.nx = 0
    const h2 = UN.hint(s, 400)
    assert.ok(UN.legal(s).includes(h2.move))
    assert.ok(h2.why.length > 0)
    s.w = 1
    assert.equal(UN.hint(s, 50), null)
})

test("backgammon: first move of the best turn is a legal first move; last checker bears off", () => {
    const s = BG.start(), dice = [3, 1]
    const seqs = BG.sequences(s, true, dice), h = BG.hint(s, seqs)
    assert.ok(seqs.some(q => q.moves[0].f === h.m.f && q.moves[0].t === h.m.t))
    const e = BG.start(); e.pts.fill(0); e.pts[0] = 1; e.pts[23] = -1
    const hb = BG.hint(e, BG.sequences(e, true, [1]))
    assert.equal(hb.m.t, -1)
    assert.match(hb.why, /off/)
    assert.equal(BG.hint(e, []), null)
})

test("backgammon: plakoto hint only says pins when the point is not already pinned", () => {
    const s = BG.start(1); s.pts.fill(0); s.pin.fill(0)
    s.pts[5] = 3; s.pts[3] = -1; s.pts[12] = 5; s.pts[14] = -14
    let h = BG.hint(s, BG.sequences(s, true, [2]).filter(q => q.moves[0].t === 3))
    assert.match(h.why, /Pins/)
    const p = BG.apply(s, true, { f: 5, t: 3, d: 2 })
    h = BG.hint(p, BG.sequences(p, true, [2]).filter(q => q.moves[0].t === 3))
    assert.ok(h && !/Pins/.test(h.why))
})

test("noughts 3D: completes or blocks four in a row, otherwise a legal cell", () => {
    const N3 = load("Noughts3D")
    const b = empty(64, "")
    b[0] = b[1] = b[2] = "O"; b[20] = "X"
    const h = N3.hint(b)
    assert.equal(h.cell, 3)
    assert.match(h.why, /Completes/)
    const c = empty(64, "")
    c[16] = c[17] = c[18] = "X"; c[40] = "O"
    const hc = N3.hint(c)
    assert.equal(hc.cell, 19)
    assert.match(hc.why, /Blocks/)
    assert.equal(N3.hint(empty(64, "X")), null)
    const e = N3.hint(empty(64, ""))
    assert.ok(e.cell >= 0 && e.cell < 64)
})

test("chess: reasons for a few moves", () => {
    const st0 = CH.start()
    const mv = (st, f, t) => CH.legal(st, false).find(m => m.f === f && m.t === t)
    const sq = n => "abcdefgh".indexOf(n[0]) + (8 - Number(n[1])) * 8
    let st = st0
    for (const [a, b] of [["f2", "f3"], ["e7", "e5"], ["g2", "g4"]]) st = CH.make(st, mv(st, sq(a), sq(b)))
    assert.equal(CH.whyMove(st, mv(st, sq("d8"), sq("h4"))), "Checkmate")
    assert.equal(CH.whyMove(st0, mv(st0, sq("e2"), sq("e4"))), "The engine's best move")
    const b = CH.bestMove(st0, 2, 200)
    assert.ok(CH.legal(st0, false).some(m => m.f === b.f && m.t === b.t))
    let t = st0
    for (const [a, c] of [["e2", "e4"], ["d7", "d5"]]) t = CH.make(t, mv(t, sq(a), sq(c)))
    assert.equal(CH.whyMove(t, mv(t, sq("e4"), sq("d5"))), "Takes the pawn")
})
