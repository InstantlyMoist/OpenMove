const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const Ch = load("Chess")
const PL = load("ChessPuzzleLib")
const D = load("ChessPuzzleData")
const P = D.PUZZLES

// Small deterministic random source for the picker tests.
function rng(seed) {
    let s = seed >>> 0
    return () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296 }
}

test("puzzle data: about 3000 rows, well formed, rated 600-2400", () => {
    assert.ok(P.length >= 2800 && P.length <= 3300, "count " + P.length)
    for (const r of P) {
        assert.equal(r.length, 4)
        assert.match(r[0], /^[rnbqkpRNBQKP1-8/]+ [wb] /)
        assert.ok(r[1].split(" ").length >= 2, "needs at least two moves")
        for (const u of r[1].split(" ")) assert.match(u, /^[a-h][1-8][a-h][1-8][qrbn]?$/)
        assert.ok(Number.isInteger(r[2]) && r[2] >= 600 && r[2] <= 2400, "rating " + r[2])
        assert.ok(r[3].length > 0, "has themes")
    }
})

test("puzzle data: every puzzle replays legally with Chess.js", () => {
    let bad = 0
    for (const row of P) {
        const pz = PL.unpack(row)
        let st = PL.startState(Ch, pz)
        if (!st) { bad++; continue }
        for (let i = 1; i < pz.moves.length && st; i++) st = PL.applyUci(Ch, st, pz.moves[i])
        if (!st) bad++
    }
    assert.equal(bad, 0)
})

test("square names and UCI round trip", () => {
    assert.equal(PL.sq(0), "a8")
    assert.equal(PL.sq(63), "h1")
    assert.equal(PL.sqIndex("e2"), 52)
    assert.deepEqual(PL.parseUci("e7e8q"), { f: PL.sqIndex("e7"), t: PL.sqIndex("e8"), promo: "q" })
    assert.equal(PL.uciOf(PL.sqIndex("e2"), PL.sqIndex("e4")), "e2e4")
    assert.equal(PL.uciOf(PL.sqIndex("e7"), PL.sqIndex("e8"), "n"), "e7e8n")
})

test("parseFen reads placement, side, castling and en passant", () => {
    const st = PL.parseFen("rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1")
    assert.equal(st.w, false)
    assert.equal(st.c, "KQkq")
    assert.equal(st.ep, PL.sqIndex("e3"))
    assert.equal(st.b[PL.sqIndex("e4")], "P")
    assert.equal(PL.parseFen("8/8/8/8/8/8/8/K6k w - - 0 1").c, "")
})

test("applyUci plays a legal move and rejects an illegal one", () => {
    const st = PL.parseFen("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1")
    const after = PL.applyUci(Ch, st, "e2e4")
    assert.equal(after.b[PL.sqIndex("e4")], "P")
    assert.equal(after.b[PL.sqIndex("e2")], "")
    assert.equal(after.w, false)
    assert.equal(PL.applyUci(Ch, st, "e2e5"), null)
})

test("underpromotion is applied after the queen move", () => {
    const st = PL.parseFen("8/P6k/8/8/8/8/8/K7 w - - 0 1")
    const n = PL.applyUci(Ch, st, "a7a8n")
    assert.equal(n.b[PL.sqIndex("a8")], "N")
    const q = PL.applyUci(Ch, st, "a7a8q")
    assert.equal(q.b[PL.sqIndex("a8")], "Q")
})

test("isExpected: exact move, and any mate counts on the last move only", () => {
    // White to move: Ra8 is mate (Kh8 blocked by own pawns on g7/h7 and the king has no flight).
    const pz = { fen: "6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1", moves: ["a1a8", "a1a8"] }
    const st = PL.parseFen(pz.fen)
    const mate = PL.applyUci(Ch, st, "a1a8")
    assert.equal(Ch.status(mate), "mate")
    assert.ok(PL.isExpected(Ch, pz, 1, "a1a8", mate))
    // A quiet move that is not mate is wrong.
    const quiet = PL.applyUci(Ch, st, "g1h2")
    assert.equal(PL.isExpected(Ch, pz, 1, "g1h2", quiet), false)
    // A mate that is not the last step is not accepted just because it mates.
    const long = { fen: pz.fen, moves: ["a1a8", "g1h2", "a1a8"] }
    assert.equal(PL.isExpected(Ch, long, 1, "a1a8", mate), false)
})

test("playRest plays out the remaining solution", () => {
    const row = P[0]
    const pz = PL.unpack(row)
    const start = PL.startState(Ch, pz)
    const r = PL.playRest(Ch, pz, 1, start)
    assert.ok(r.st)
    assert.ok(r.last)
    assert.notEqual(r.st.b.join(), start.b.join(), "the rest of the solution changed the board")
})

test("newRating: wins go up, losses go down, equal ratings move by K/2", () => {
    assert.equal(PL.newRating(1200, 1200, true), 1216)
    assert.equal(PL.newRating(1200, 1200, false), 1184)
    assert.ok(PL.newRating(1200, 1800, true) > 1216, "beating a harder puzzle gains more")
    assert.ok(PL.newRating(1200, 600, false) < 1184, "losing to an easier puzzle costs more")
    assert.equal(PL.newRating(400, 2400, false), 400, "never below 400")
})

test("daily puzzle: same day same puzzle, different days vary, rated 1000-1900", () => {
    const a = PL.dailyIndex(P, "2026-12-08")
    assert.equal(PL.dailyIndex(P, "2026-12-08"), a)
    const days = new Set()
    for (let d = 1; d <= 40; d++) days.add(PL.dailyIndex(P, "2026-12-" + String(d).padStart(2, "0")))
    assert.ok(days.size > 20)
    for (const d of days) assert.ok(Number(P[d][2]) >= 1000 && Number(P[d][2]) <= 1900)
})

test("pickRated stays near the rating and skips seen puzzles", () => {
    const rnd = rng(7)
    for (let k = 0; k < 50; k++) {
        const i = PL.pickRated(P, 1500, [], rnd)
        assert.ok(Math.abs(Number(P[i][2]) - 1500) <= 150)
    }
    const seen = []
    for (let k = 0; k < 200; k++) {
        const i = PL.pickRated(P, 1500, seen, rnd)
        assert.ok(!seen.includes(i))
        seen.push(i)
    }
})

test("pickTheme returns a puzzle with that theme", () => {
    const rnd = rng(11)
    for (const key of ["fork", "mateIn2", "endgame"]) {
        const i = PL.pickTheme(P, key, 1200, [], rnd)
        assert.ok(i >= 0)
        assert.ok(PL.hasTheme(P[i], key))
    }
    assert.equal(PL.pickTheme(P, "noSuchTheme", 1200, [], rnd), -1)
})

test("themeList: labelled themes with at least 20 puzzles", () => {
    const list = PL.themeList(P, 20)
    assert.ok(list.length >= 8)
    for (const t of list) {
        assert.ok(t.count >= 20)
        assert.equal(t.label, PL.themeLabel(t.key))
    }
    assert.equal(PL.themeLabel("fork"), "Fork")
    assert.equal(PL.themeLabel("unknownTheme"), "unknownTheme")
})

test("remember keeps the newest 300 indexes without duplicates", () => {
    let seen = []
    for (let i = 0; i < 350; i++) seen = PL.remember(seen, i % 320)
    assert.equal(seen.length, 300)
    assert.equal(new Set(seen).size, 300)
    assert.equal(seen[seen.length - 1], 349 % 320)
})

test("replayTo rebuilds a puzzle in progress move by move", () => {
    const pz = PL.unpack(P[0])
    const start = PL.startState(Ch, pz)
    const r1 = PL.replayTo(Ch, pz, 1)
    assert.deepEqual(r1.st.b, start.b)
    const full = PL.replayTo(Ch, pz, pz.moves.length)
    const rest = PL.playRest(Ch, pz, 1, start)
    assert.deepEqual(full.st.b, rest.st.b)
    assert.deepEqual(full.last, rest.last)
    assert.equal(PL.replayTo(Ch, { fen: pz.fen, moves: [pz.moves[0], "a1a1"] }, 2), null)
})
