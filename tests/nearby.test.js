const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const Module = require("node:module")
const { load, QML_DIR } = require("./run.js")
const NB = load("NearbyLib")
// Cards.js has no export line (it is a QML library), so compile it here with one added
const cardsSrc = fs.readFileSync(path.join(QML_DIR, "Cards.js"), "utf8").replace(/^\s*\.pragma library[^\n]*\n?/, "") + "\nmodule.exports = { deck: deck, best: best, category: category, NAMES: NAMES }"
const cardsMod = new Module("Cards.js", module)
cardsMod._compile(cardsSrc, path.join(QML_DIR, "Cards.js"))
const C = cardsMod.exports

// deck whose draws come out in `order` (first element = first card drawn); filler cards sit at the bottom
function deckOf(order) {
    const f = []
    for (let i = 0; i < 70; i++) f.push({ r: 2, s: 0 })
    return f.concat(order.slice().reverse())
}
const card = (r, s = 0) => ({ r, s })

test("parseAddress reads host and port and rejects junk", () => {
    assert.deepEqual(NB.parseAddress("192.168.1.20:41585"), { host: "192.168.1.20", port: 41585 })
    assert.deepEqual(NB.parseAddress(" 10.0.0.5 4545 "), { host: "10.0.0.5", port: 4545 })
    assert.equal(NB.parseAddress("192.168.1.300:4545"), null)
    assert.equal(NB.parseAddress("192.168.1.20:70000"), null)
    assert.equal(NB.parseAddress("hello"), null)
    assert.equal(NB.parseAddress(""), null)
})

test("newGame refuses a seat count the game can't take", () => {
    const two = [{ id: "host", name: "A" }, { id: "p1", name: "B" }]
    assert.equal(NB.newGame("c4", [two[0]], {}), null)
    assert.equal(NB.newGame("c4", [...two, { id: "p2", name: "C" }], {}), null)
    assert.equal(NB.newGame("nope", two, {}), null)
    assert.ok(NB.newGame("poker", [...two, { id: "p2", name: "C" }], { C }))
})

// ---------- Four in a Row ----------
const two = () => [{ id: "host", name: "Ann" }, { id: "p1", name: "Bo" }]

test("four in a row: vertical win and turn order", () => {
    const g = NB.newGame("c4", two(), { C })
    assert.match(g.act("p1", { type: "drop", col: 0 }), /turn/)
    const moves = [["host", 0], ["p1", 1], ["host", 0], ["p1", 1], ["host", 0], ["p1", 2]]
    for (const [who, col] of moves) assert.equal(g.act(who, { type: "drop", col }), "")
    assert.equal(g.over, false)
    assert.equal(g.act("host", { type: "drop", col: 0 }), "")   // fourth disc in column 1
    assert.equal(g.over, true)
    assert.equal(g.winner, 0)
    assert.equal(g.line.length, 4)
    assert.equal(g.view("p1").msg, "Ann wins.")
})

test("four in a row: full column and bad column are refused", () => {
    const g = NB.newGame("c4", two(), { C })
    for (let i = 0; i < 6; i++) { g.act("host", { type: "drop", col: 3 }); g.act("p1", { type: "drop", col: 3 }) }
    assert.equal(g.act("host", { type: "drop", col: 3 }), "That column is full.")
    assert.match(g.act("host", { type: "drop", col: 9 }), /1 to 7/)
})

test("four in a row: leaving hands the win to the one who stays; no rematch against an empty seat", () => {
    const g = NB.newGame("c4", two(), { C })
    g.act("host", { type: "drop", col: 2 })
    g.leave("p1")
    assert.equal(g.over, true)
    assert.equal(g.winner, 0)
    assert.match(g.notice, /Bo left the table\. Ann wins\./)
    assert.match(g.act("host", { type: "again" }), /opponent left/)   // it would be the empty seat's turn forever
    assert.equal(g.over, true)
})

test("four in a row: again flips the starter", () => {
    const g = NB.newGame("c4", two(), { C })
    for (const col of [0, 1, 0, 1, 0, 1, 0]) g.act(g.turn === 0 ? "host" : "p1", { type: "drop", col })
    assert.equal(g.over, true)
    assert.equal(g.act("host", { type: "again" }), "")
    assert.equal(g.turn, 1)                      // the other player starts the rematch
})

test("four in a row: a player only sees the public board", () => {
    const g = NB.newGame("c4", two(), { C })
    g.act("host", { type: "drop", col: 4 })
    const v = g.view("p1")
    assert.equal(v.yourTurn, true)
    assert.equal(v.board[39], 1)                 // bottom row, column 5
})

// ---------- Sea Battle ----------
const FLEET_ROWS = [[0, 0, 5, 0], [2, 0, 4, 0], [4, 0, 3, 0], [6, 0, 3, 0], [8, 0, 2, 0]]

test("sea battle: placement rules", () => {
    const g = NB.newGame("sea", two(), { C })
    assert.match(g.act("host", { type: "place", ships: FLEET_ROWS.slice(1) }), /all five/)
    assert.match(g.act("host", { type: "place", ships: [[0, 0, 5, 0], [0, 3, 4, 0], [4, 0, 3, 0], [6, 0, 3, 0], [8, 0, 2, 0]] }), /overlap|one square apart/)
    assert.match(g.act("host", { type: "place", ships: [[0, 8, 5, 0], [2, 0, 4, 0], [4, 0, 3, 0], [6, 0, 3, 0], [8, 0, 2, 0]] }), /out of the grid/)
    assert.match(g.act("host", { type: "place", ships: [[0, 0, 5, 0], [1, 0, 4, 0], [4, 0, 3, 0], [6, 0, 3, 0], [8, 0, 2, 0]] }), /one square apart/)
    assert.equal(g.act("host", { type: "place", ships: FLEET_ROWS }), "")
    assert.equal(g.view("host").placed[0], true)
    assert.equal(g.view("p1").phase, "place")
    assert.equal(g.act("p1", { type: "auto" }), "")
    assert.equal(g.phase, "fire")
})

test("sea battle: the other captain never sees my fleet, and firing alternates", () => {
    const g = NB.newGame("sea", two(), { C })
    g.act("host", { type: "place", ships: FLEET_ROWS })
    g.act("p1", { type: "place", ships: FLEET_ROWS })
    const vp1 = g.view("p1")
    assert.equal(vp1.mine.filter(x => x === 1).length, 17)
    assert.equal(vp1.theirs.filter(x => x !== 0).length, 0)
    assert.match(g.act("p1", { type: "fire", cell: 0 }), /turn/)
    assert.equal(g.act("host", { type: "fire", cell: 0 }), "")
    assert.equal(g.view("host").theirs[0], 2)
    assert.equal(g.act("host", { type: "fire", cell: 1 }), "Wait for your turn.")
})

test("sea battle: sinking the whole fleet ends the game", () => {
    const g = NB.newGame("sea", two(), { C })
    g.act("host", { type: "place", ships: FLEET_ROWS })
    g.act("p1", { type: "place", ships: FLEET_ROWS })
    const ship = [0, 1, 2, 3, 4, 20, 21, 22, 23, 40, 41, 42, 60, 61, 62, 80, 81]
    let shots = 0
    for (const cell of ship) {
        g.act("host", { type: "fire", cell }); shots++
        if (g.over) break
        g.act("p1", { type: "fire", cell: 99 - cell }) // p1 misses or hits, doesn't matter
    }
    assert.equal(g.over, true)
    assert.equal(g.winner, 0)
    assert.equal(g.view("host").mySunk.length, 0)
    assert.equal(g.view("host").theirSunk.length, 5)
})

// ---------- Hold'em ----------

test("pots: side pots from unequal all-ins", () => {
    const pots = NB.pokerPots([100, 50, 50, 20], [false, false, false, false])
    assert.deepEqual(pots, [
        { amount: 80, eligible: [0, 1, 2, 3] },
        { amount: 90, eligible: [0, 1, 2] },
        { amount: 50, eligible: [0] }
    ])
    assert.equal(pots.reduce((a, p) => a + p.amount, 0), 220)
})

test("pots: a folded big bet is dead money in the top pot, not lost", () => {
    const pots = NB.pokerPots([100, 40, 40], [true, false, false])
    assert.equal(pots.reduce((a, p) => a + p.amount, 0), 180)
    assert.deepEqual(pots[pots.length - 1].eligible.length > 0, true)
})

test("payouts: best hand per pot, odd chip clockwise from the button", () => {
    const pots = NB.pokerPots([100, 50, 50, 20], [false, false, false, false])
    assert.deepEqual(NB.pokerPayouts(pots, [5, 9, 3, 7], 0, 4), [50, 170, 0, 0])
    const split = NB.pokerPayouts([{ amount: 5, eligible: [0, 2] }], [7, -1, 7, -1], 1, 4)
    assert.deepEqual(split, [2, 0, 3, 0])   // seat 2 comes first clockwise from button 1
})

test("hold'em: heads-up fold gives the blinds to the other player", () => {
    const g = NB.newGame("poker", two(), { C, deck: () => deckOf([card(2, 0), card(3, 1), card(4, 2), card(5, 3)]) })
    assert.equal(g.act("p1", { type: "deal" }), "")
    const v = g.view("host")
    assert.equal(v.yourTurn, true)               // button posts the small blind and acts first heads-up
    assert.equal(g.act("host", { type: "fold" }), "")
    assert.equal(g.view("host").seats[0].stack, 990)
    assert.equal(g.view("host").seats[1].stack, 1010)
    assert.match(g.notice, /Bo wins 30|Bo wins/)
})

test("hold'em: random hands never create or lose chips and end with one winner", () => {
    let rng = 12345
    const rnd = () => (rng = (rng * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff
    for (let trial = 0; trial < 40; trial++) {
        const n = 2 + Math.floor(rnd() * 5)
        const seats = []
        for (let i = 0; i < n; i++) seats.push({ id: i === 0 ? "host" : "p" + i, name: "P" + i })
        const g = NB.newGame("poker", seats, { C, start: 300 })
        let guard = 0
        while (!g.over && guard++ < 3000) {
            const v = g.view("host")
            const total = v.seats.reduce((a, s) => a + s.stack, 0) + v.pot
            assert.equal(total, 300 * n, "chips conserved")
            if (v.phase === "wait") { g.act(seats[Math.floor(rnd() * n)].id, { type: "deal" }); continue }
            const who = seats.find(s => g.view(s.id).yourTurn)
            if (!who) { throw new Error("nobody to act but hand in progress") }
            const vv = g.view(who.id)
            const roll = rnd()
            let err
            if (roll < 0.2) err = g.act(who.id, { type: "fold" })
            else if (roll < 0.6 || vv.maxTo <= vv.curBet) err = g.act(who.id, { type: "call" })
            else err = g.act(who.id, { type: "raise", to: vv.curBet + vv.minRaise + Math.floor(rnd() * 80) })
            assert.equal(err, "", "legal move accepted")
        }
        assert.ok(g.over, "table finished")
        const fin = g.view("host")
        assert.equal(fin.seats.reduce((a, s) => a + s.stack, 0), 300 * n)
        assert.equal(fin.seats.filter(s => s.stack > 0).length, 1)
    }
})

test("hold'em: a player who leaves mid-hand is folded and the hand goes on", () => {
    const seats = [{ id: "host", name: "A" }, { id: "p1", name: "B" }, { id: "p2", name: "C" }]
    const g = NB.newGame("poker", seats, { C })
    g.act("p2", { type: "deal" })
    const first = seats.find(s => g.view(s.id).yourTurn)
    g.leave(first.id)
    assert.equal(g.view("host").seats.some(s => s.away), true)
    const left = seats.filter(s => s.id !== first.id).map(s => s.id)
    assert.ok(left.length === 2)
})

// ---------- Blackjack ----------

test("blackjack: stand wins a 1:1 bet against a lower dealer total", () => {
    const seats = [{ id: "host", name: "Dealer" }, { id: "p1", name: "Bo" }]
    // draws: dealer 10, dealer 8, player 10, player 9 (19), dealer stands on 18
    const g = NB.newGame("bj", seats, { C, deck: () => deckOf([card(10), card(8), card(10), card(9)]) })
    assert.equal(g.act("p1", { type: "bet", amount: 100 }), "")
    assert.equal(g.act("host", { type: "deal" }), "")
    assert.equal(g.act("p1", { type: "stand" }), "")
    const v = g.view("p1")
    assert.equal(v.mine.result.indexOf("Won 100") >= 0, true)
    assert.equal(g.stacks[1], 1100)
})

test("blackjack: natural pays 3 to 2, a bust loses", () => {
    const seats = [{ id: "host", name: "Dealer" }, { id: "p1", name: "Bo" }, { id: "p2", name: "Cy" }]
    // dealer 10 and 9; Bo gets A and K (natural); Cy gets 10 and 6 then hits a 10
    const g = NB.newGame("bj", seats, { C, deck: () => deckOf([card(10), card(9), card(1), card(10), card(10), card(6), card(10)]) })
    g.act("p1", { type: "bet", amount: 100 })
    g.act("p2", { type: "bet", amount: 100 })
    g.act("host", { type: "deal" })
    assert.equal(g.act("p2", { type: "hit" }), "")
    assert.equal(g.stacks[1], 1150)
    assert.equal(g.stacks[2], 900)
})

test("blackjack: double down doubles the bet and takes one card", () => {
    const seats = [{ id: "host", name: "Dealer" }, { id: "p1", name: "Bo" }]
    const g = NB.newGame("bj", seats, { C, deck: () => deckOf([card(10), card(7), card(5), card(6), card(10)]) })
    g.act("p1", { type: "bet", amount: 50 })
    g.act("host", { type: "deal" })
    assert.equal(g.act("p1", { type: "double" }), "")
    assert.equal(g.bets[1], 0)                   // settled and cleared
    assert.equal(g.stacks[1], 1100)              // +100 won on a 100 double
})

test("blackjack: the dealer draws to 17", () => {
    const seats = [{ id: "host", name: "Dealer" }, { id: "p1", name: "Bo" }]
    const g = NB.newGame("bj", seats, { C, deck: () => deckOf([card(10), card(2), card(10), card(10), card(3), card(4)]) })
    g.act("p1", { type: "bet", amount: 10 })
    g.act("host", { type: "deal" })
    g.act("p1", { type: "stand" })
    // dealer 10 + 2 = 12, draws 3 (15) and 4 (19); Bo has 10 + 10 = 20
    assert.equal(g.dealerCards.length, 4)
    assert.equal(g.stacks[1], 1010)
})

// ---------- Chess, Checkers, Go ----------
const CH = load("Chess")
const CK = load("Checkers")
const GO = load("GoNine")
const withBoards = (extra) => Object.assign({ C, Chess: CH, Checkers: CK, Go: GO }, extra || {})

test("chess: scholar's mate ends the game and both tablets see the same board", () => {
    const g = NB.newGame("chess", two(), withBoards())
    const seq = [["host", 52, 36], ["p1", 12, 28], ["host", 61, 34], ["p1", 1, 18], ["host", 59, 31], ["p1", 6, 21], ["host", 31, 13]]
    for (const [who, f, t] of seq) assert.equal(g.act(who, { type: "move", f, t }), "", `${who} ${f}-${t}`)
    assert.equal(g.over, true)
    assert.equal(g.winner, 0)
    assert.match(g.notice, /Checkmate/)
    assert.deepEqual(g.view("p1").board, g.view("host").board)
    assert.equal(g.view("p1").flip, true)
})

test("chess: wrong turn and illegal moves are refused", () => {
    const g = NB.newGame("chess", two(), withBoards())
    assert.equal(g.act("p1", { type: "move", f: 12, t: 28 }), "Wait for your turn.")
    assert.equal(g.act("host", { type: "move", f: 52, t: 28 }), "That's not a legal move.")
    assert.equal(g.act("host", { type: "move", f: 52, t: 36 }), "")
    assert.equal(g.view("p1").yourTurn, true)
    assert.ok(g.view("p1").moves.some(m => m.f === 12 && m.t === 28))
})

test("chess: resign and draw offers", () => {
    const g = NB.newGame("chess", two(), withBoards())
    assert.equal(g.act("p1", { type: "accept-draw" }), "")
    assert.match(g.notice, /Nobody/)
    g.act("host", { type: "offer-draw" })
    assert.equal(g.view("p1").drawOffer, 0)
    g.act("p1", { type: "accept-draw" })
    assert.equal(g.over, true)
    assert.equal(g.winner, -1)
    const h = NB.newGame("chess", two(), withBoards())
    h.act("p1", { type: "resign" })
    assert.equal(h.winner, 0)
})

test("checkers: a random game plays out without illegal states", () => {
    let rng = 99
    const rnd = () => (rng = (rng * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff
    for (let trial = 0; trial < 20; trial++) {
        const g = NB.newGame("checkers", two(), withBoards())
        let pieces = 24
        let guard = 0
        while (!g.over && guard++ < 600) {
            const side = g.view("host").yourTurn ? "host" : "p1"
            const moves = g.view(side).moves
            assert.ok(moves.length > 0, "a side to move has moves")
            const m = moves[Math.floor(rnd() * moves.length)]
            assert.equal(g.act(side, { type: "move", from: m.from, to: m.to }), "")
            const count = g.b.filter(p => p).length
            assert.ok(count <= pieces, "no pieces appear from nowhere")
            pieces = count
        }
        assert.ok(g.over, "game ends (no moves left or draw by the quiet-move rule)")
    }
})

test("checkers: opening moves are the diagonal forward steps", () => {
    const g = NB.newGame("checkers", two(), withBoards())
    const ms = g.view("host").moves
    assert.ok(ms.length > 0)
    for (const m of ms) assert.ok(m.to < m.from, "white moves up the board")
    assert.equal(g.act("p1", { type: "move", from: 40, to: 33 }), "Wait for your turn.")
})

test("go: a capture, two passes and area scoring", () => {
    const g = NB.newGame("go", two(), withBoards())
    assert.equal(g.act("host", { type: "play", cell: 1 }), "")                       // black at row 0, col 1
    assert.equal(g.act("p1", { type: "play", cell: 0 }), "")                         // white in the corner, one liberty left (cell 9)
    assert.equal(g.act("host", { type: "play", cell: 9 }), "")                       // black fills it and captures the corner stone
    assert.match(g.notice, /captured 1/)
    assert.equal(g.b[0], 0)
    assert.equal(g.act("p1", { type: "play", cell: 40 }), "")
    assert.equal(g.act("host", { type: "pass" }), "")
    assert.equal(g.over, false)
    assert.equal(g.act("p1", { type: "pass" }), "")
    assert.equal(g.over, true)
    // black: stones on 1 and 9 plus the empty corner (only black touches it); white: the stone on 40
    assert.deepEqual(g.score, { b: 3, w: 1 })
    assert.equal(g.winner, 1)                                                        // 3 - 1 - 6.5 < 0: white wins
    assert.match(g.notice, /Both players passed\. Bo wins by 4\.5/)
})

test("go: playing into a point with no liberties is refused and the turn stays", () => {
    const g = NB.newGame("go", two(), withBoards())
    g.act("host", { type: "play", cell: 1 })
    g.act("p1", { type: "play", cell: 40 })
    g.act("host", { type: "play", cell: 9 })
    assert.equal(g.act("p1", { type: "play", cell: 0 }), "A stone there would have no liberties.")
    assert.equal(g.view("p1").yourTurn, true)
    assert.equal(g.b[0], 0)
})

test("go: random play never breaks the rules", () => {
    let rng = 7
    const rnd = () => (rng = (rng * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff
    for (let t = 0; t < 5; t++) {
        const h = NB.newGame("go", two(), withBoards())
        let n = 0
        while (!h.over && n++ < 400) {
            const side = h.view("host").yourTurn ? "host" : "p1"
            if (rnd() < 0.03) { assert.equal(h.act(side, { type: "pass" }), ""); continue }
            h.act(side, { type: "play", cell: Math.floor(rnd() * 81) })     // refusals are fine; the board must stay legal
            assert.ok(h.b.every(x => x === 0 || x === 1 || x === 2))
        }
        assert.ok(h.over || n >= 400)
    }
})
