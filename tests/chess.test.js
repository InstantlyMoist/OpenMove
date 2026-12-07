const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const C = load("Chess")

// Board layout used by Chess.js: index 0 is a8, index 63 is h1; upper case is white.
function parseFen(fen) {
    const [placement, side, castling, ep] = fen.split(" ")
    const b = []
    for (const row of placement.split("/")) {
        for (const ch of row) {
            if (/\d/.test(ch)) for (let i = 0; i < +ch; i++) b.push("")
            else b.push(ch)
        }
    }
    const epSq = ep === "-" ? -1 : (ep.charCodeAt(0) - 97) + (8 - +ep[1]) * 8
    return { b, w: side === "w", c: castling === "-" ? "" : castling, ep: epSq }
}

// Number of leaf positions after `depth` plies of legal moves.
function perft(st, depth) {
    if (depth === 0) return 1
    let n = 0
    for (const m of C.legal(st, false)) n += perft(C.make(st, m), depth - 1)
    return n
}

const START_FEN = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
const KIWIPETE = "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq -"
const POSITION_3 = "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - -"

test("start: the starting position matches the standard setup", () => {
    const st = C.start()
    assert.deepEqual(st.b, parseFen(START_FEN).b)
    assert.equal(st.w, true)
    assert.equal(st.c, "KQkq")
})

test("legal: the starting position has 20 legal moves for White", () => {
    assert.equal(C.legal(C.start(), false).length, 20)
})

test("legal: the starting position has no captures", () => {
    assert.equal(C.legal(C.start(), true).length, 0)
})

test("perft: starting position, depths 1-3 (20, 400, 8902)", () => {
    const st = C.start()
    assert.equal(perft(st, 1), 20)
    assert.equal(perft(st, 2), 400)
    assert.equal(perft(st, 3), 8902)
})

test("perft: 'Kiwipete' covers castling, promotion and pins (48, 2039)", () => {
    const st = parseFen(KIWIPETE)
    assert.equal(perft(st, 1), 48)
    assert.equal(perft(st, 2), 2039)
})

test("perft: position 3 covers en passant and discovered checks (14, 191, 2812)", () => {
    const st = parseFen(POSITION_3)
    assert.equal(perft(st, 1), 14)
    assert.equal(perft(st, 2), 191)
    assert.equal(perft(st, 3), 2812)
})

test("status: checkmate after 1.f3 e5 2.g4 Qh4 is mate, the start is clear", () => {
    assert.equal(C.status(parseFen("rnb1kbnr/pppp1ppp/8/4p3/6Pq/5P2/PPPPP2P/RNBQKBNR w KQkq -")), "mate")
    assert.equal(C.status(C.start()), "")
})

test("viewIndex: flipping the board is its own inverse, and flip puts square 0 at 63", () => {
    for (let d = 0; d < 64; d++) {
        for (const flip of [false, true]) {
            assert.equal(C.viewIndex(C.viewIndex(d, flip), flip), d, `d ${d} flip ${flip}`)
        }
    }
    assert.equal(C.viewIndex(0, true), 63)
    assert.equal(C.viewIndex(0, false), 0)
})
