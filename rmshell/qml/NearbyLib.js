.pragma library
// Play nearby: the rules for games between tablets on one Wi-Fi network (see Nearby.qml).
// The host tablet runs one engine per table and is the only one that changes the game. Every player's
// tablet gets a view of the table: only what that player may see (never another player's hidden cards).
//
//   var g = newGame("c4", seats, { C: Cards.js library, start: 1000 })
//   seats: [{id, name}], the host first. id is the LanLink id ("host" for the host's own seat).
//   g.act(id, action) -> "" when it worked, else a short message to show that player
//   g.leave(id)        the player's tablet dropped out; the game carries on without them
//   g.view(id)         what that player sees
//   g.over             true when the game is finished (for poker: one player holds all the chips)
//   g.notice           the last thing that happened that everyone should hear about ("Bo left the table.")
//
// Actions: c4 {type:"drop", col} | {type:"again"}; sea {type:"auto"} | {type:"place", ships:[[row,col,len,vertical]...]}
//          | {type:"fire", cell}; poker {type:"deal"} | {type:"fold"} | {type:"call"} | {type:"raise", to};
//          blackjack {type:"bet", amount} | {type:"deal"} | {type:"hit"} | {type:"stand"} | {type:"double"};
//          chess {type:"move", f, t} (square 0 is a8, 63 is h1) | {type:"resign"} | {type:"offer-draw"} | {type:"accept-draw"} | {type:"decline-draw"};
//          checkers {type:"move", from, to} (the end square of a multi-jump) | the same draw and resign actions;
//          go {type:"play", cell} | {type:"pass"} | {type:"resign"}
// The board games take the Chess.js, Checkers.js and GoNine.js libraries as opts.Chess, opts.Checkers and opts.Go.

// shown on screen (Nearby.qml wraps them in root.t):
// t: "Four in a Row"
// t: "Drop discs into columns. Get four in a row to win."
// t: "Sea Battle"
// t: "Hide your fleet, then take turns firing at the other."
// t: "Texas Hold'em"
// t: "Bet on the best five-card hand. Chips carry over."
// t: "Blackjack"
// t: "One tablet deals. Others play against the dealer."
// t: "Chess"
// t: "A full game of chess, each player on their own tablet."
// t: "Checkers"
// t: "English draughts with forced captures and kings."
// t: "Go 9×9"
// t: "Black and white on a 9 by 9 board. Area scoring, komi 6.5."
var GAMES = {
    c4:    { name: "Four in a Row", min: 2, max: 2, blurb: "Drop discs into columns. Get four in a row to win." },
    sea:   { name: "Sea Battle", min: 2, max: 2, blurb: "Hide your fleet, then take turns firing at the other." },
    poker: { name: "Texas Hold'em", min: 2, max: 6, blurb: "Bet on the best five-card hand. Chips carry over." },
    bj:    { name: "Blackjack", min: 2, max: 6, blurb: "One tablet deals. Others play against the dealer." },
    chess: { name: "Chess", min: 2, max: 2, blurb: "A full game of chess, each player on their own tablet." },
    checkers: { name: "Checkers", min: 2, max: 2, blurb: "English draughts with forced captures and kings." },
    go:    { name: "Go 9×9", min: 2, max: 2, blurb: "Black and white on a 9 by 9 board. Area scoring, komi 6.5." }
}

var FLEET = [5, 4, 3, 3, 2]
var SB = 10, BB = 20, START = 1000
var BJ_MIN = 10, BJ_MAX = 500

// ---------- small helpers ----------

function seatIndex(seats, id) {
    for (var i = 0; i < seats.length; i++) if (seats[i].id === id) return i
    return -1
}

// "192.168.1.20:41585" or "192.168.1.20 41585" -> {host, port}; anything else -> null
function parseAddress(text) {
    var m = String(text || "").trim().match(/^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})[\s:]+(\d{1,5})$/)
    if (!m) return null
    for (var k = 1; k <= 4; k++) if (+m[k] > 255) return null
    var port = +m[5]
    if (port < 1 || port > 65535) return null
    return { host: m[1] + "." + m[2] + "." + m[3] + "." + m[4], port: port }
}

function newGame(gameId, seats, opts) {
    opts = opts || {}
    var info = GAMES[gameId]
    if (!info || !seats || seats.length < info.min || seats.length > info.max) return null
    if (gameId === "c4") return newC4(seats, opts)
    if (gameId === "sea") return newSea(seats, opts)
    if (gameId === "poker") return newPoker(seats, opts)
    if (gameId === "bj") return newBlackjack(seats, opts)
    if (gameId === "chess") return newChess(seats, opts)
    if (gameId === "checkers") return newCheckers(seats, opts)
    if (gameId === "go") return newGo(seats, opts)
    return null
}

// ---------- Four in a Row ----------

function newC4(seats, opts) {
    var NC = 7, NR = 6
    var g = {
        game: "c4", seats: seats, over: false, notice: "",
        board: [], turn: 0, starter: 0, winner: -1, line: [], gone: [false, false], score: [0, 0]
    }
    function resetBoard() {
        g.board = []
        for (var i = 0; i < NR * NC; i++) g.board.push(0)
        g.winner = -1; g.line = []; g.over = false
        g.turn = g.starter
    }
    function drop(b, c, p) {
        for (var r = NR - 1; r >= 0; r--) if (!b[r * NC + c]) { b[r * NC + c] = p; return r }
        return -1
    }
    // winning line of four for player p (1 or 2), or null
    function findLine(b) {
        var dirs = [[0, 1], [1, 0], [1, 1], [1, -1]]
        for (var r = 0; r < NR; r++) for (var c = 0; c < NC; c++) {
            var p = b[r * NC + c]
            if (!p) continue
            for (var d = 0; d < 4; d++) {
                var cells = [], k
                for (k = 0; k < 4; k++) {
                    var rr = r + dirs[d][0] * k, cc = c + dirs[d][1] * k
                    if (rr < 0 || rr >= NR || cc < 0 || cc >= NC || b[rr * NC + cc] !== p) break
                    cells.push(rr * NC + cc)
                }
                if (cells.length === 4) return { p: p, cells: cells }
            }
        }
        return null
    }
    function finish(w) {
        g.over = true; g.line = w ? w.cells : []
        if (!w) { g.winner = 2; return }
        g.winner = w.p - 1
        g.score[w.p - 1]++
    }
    resetBoard()
    // t: "You're not at this table."
    // t: "The game is still on."
    // t: "Your opponent left. Wait for another tablet to join."
    // t: "Unknown move."
    // t: "The game is over. Start a new one."
    // t: "Wait for your turn."
    // t: "Pick a column from 1 to 7."
    // t: "That column is full."
    // t: "%1 left the table. %2 wins."
    // t: "%1 left the table."
    // t: "It's a draw."
    // t: "You win!"
    // t: "%1 wins."
    // t: "Your turn. Tap a column to drop your disc."
    // t: "Waiting for %1…"
    g.act = function (id, a) {
        var i = seatIndex(seats, id)
        if (i < 0) return "You're not at this table."
        if (g.gone[i]) return ""
        if (a.type === "again") {
            if (!g.over) return "The game is still on."
            if (g.gone[1 - i]) return "Your opponent left. Wait for another tablet to join."
            g.starter = 1 - g.starter
            resetBoard(); g.notice = ""
            return ""
        }
        if (a.type !== "drop") return "Unknown move."
        if (g.over) return "The game is over. Start a new one."
        if (i !== g.turn) return "Wait for your turn."
        var col = Math.floor(Number(a.col))
        if (!(col >= 0 && col < NC)) return "Pick a column from 1 to 7."
        if (g.board[col]) return "That column is full."
        var p = i + 1
        var b = g.board.slice()
        drop(b, col, p)
        g.board = b
        g.notice = ""
        var w = findLine(b)
        if (w) { finish(w); return "" }
        if (b.indexOf(0) < 0) { finish(null); return "" }
        g.turn = 1 - i
        return ""
    }
    g.leave = function (id) {
        var i = seatIndex(seats, id)
        if (i < 0 || g.gone[i]) return
        g.gone[i] = true
        var name = seats[i].name
        if (!g.over) {
            var other = 1 - i
            if (!g.gone[other]) { g.over = true; g.winner = other; g.line = []; g.score[other]++ }
            g.notice = name + " left the table. " + seats[other].name + " wins."
        } else g.notice = name + " left the table."
    }
    g.view = function (id) {
        var you = seatIndex(seats, id)
        var msg
        if (g.over) {
            msg = g.winner === 2 ? "It's a draw." : (g.winner === you ? "You win!" : seats[g.winner].name + " wins.")
        } else if (you === g.turn) msg = "Your turn. Tap a column to drop your disc."
        else msg = "Waiting for " + seats[g.turn].name + "…"
        return {
            game: "c4", you: you, names: seats.map(function (s) { return s.name }),
            board: g.board.slice(), turn: g.turn, over: g.over, winner: g.winner, line: g.line.slice(),
            score: g.score.slice(), notice: g.notice, msg: msg, yourTurn: !g.over && you === g.turn
        }
    }
    return g
}

// ---------- Sea Battle ----------

function newSea(seats, opts) {
    var N = 10
    var g = {
        game: "sea", seats: seats, over: false, notice: "", phase: "place",
        own: [[], []], ships: [[], []], shots: [[], []], placed: [false, false], turn: 0, winner: -1,
        sunkBy: [[], []], gone: [false, false]
    }
    for (var s = 0; s < 2; s++) for (var k = 0; k < N * N; k++) { g.own[s].push(0); g.shots[s].push(0) }

    // t: "Place all five ships."
    // t: "The ships must be 5, 4, 3, 3 and 2 squares long."
    // t: "A ship sticks out of the grid."
    // t: "Ships can't overlap."
    // t: "Keep the ships one square apart."
    // t: "The battle is over. Start a new one."
    // t: "Your fleet is already placed. Wait for the other captain."
    // t: "Couldn't place the fleet. Try again."
    // t: "Pick a square on the grid."
    // t: "You already fired there."
    // t: "%1 sank a ship of %2!"
    // t: "%1 hit!"
    // t: "%1 missed."
    // t: "%1 left the battle. %2 wins."
    // t: "Victory! The enemy fleet is at the bottom."
    // t: "%1 sank your fleet."
    // t: "Fleet placed. Waiting for %1 to place theirs…"
    // t: "Place your fleet: tap a start square, then a direction."
    // t: "Your turn. Fire at the enemy grid."
    // t: "Waiting for %1 to fire…"
    // ships: [[row, col, len, vertical]] must match FLEET and fit the grid without touching
    function validFleet(list) {
        if (!Array.isArray(list) || list.length !== FLEET.length) return "Place all five ships."
        var want = FLEET.slice().sort().join(","), have = list.map(function (x) { return x && x[2] }).sort().join(",")
        if (want !== have) return "The ships must be 5, 4, 3, 3 and 2 squares long."
        var grid = []
        for (var q = 0; q < N * N; q++) grid.push(0)
        var ships = []
        for (var j = 0; j < list.length; j++) {
            var r = Math.floor(list[j][0]), c = Math.floor(list[j][1]), len = list[j][2], v = !!list[j][3]
            var cells = []
            for (var t = 0; t < len; t++) {
                var rr = r + (v ? t : 0), cc = c + (v ? 0 : t)
                if (rr < 0 || rr >= N || cc < 0 || cc >= N) return "A ship sticks out of the grid."
                if (grid[rr * N + cc]) return "Ships can't overlap."
                grid[rr * N + cc] = j + 1
                cells.push(rr * N + cc)
            }
            ships.push({ cells: cells, len: len, hits: 0 })
        }
        // a ship may not touch another (kept apart, like the printed game)
        for (var a = 0; a < N * N; a++) if (grid[a]) {
            var ar = Math.floor(a / N), ac = a % N
            var nb = [[1, 0], [-1, 0], [0, 1], [0, -1]]
            for (var d = 0; d < 4; d++) {
                var nr = ar + nb[d][0], nc = ac + nb[d][1]
                if (nr < 0 || nr >= N || nc < 0 || nc >= N) continue
                var o = grid[nr * N + nc]
                if (o && o !== grid[a]) return "Keep the ships one square apart."
            }
        }
        return { ships: ships, grid: grid }
    }
    // can a ship of len start at (r, c) going down (v) or across, on this grid, without touching another?
    function fits(grid, r, c, len, v) {
        for (var t = 0; t < len; t++) {
            var rr = r + (v ? t : 0), cc = c + (v ? 0 : t)
            if (rr < 0 || rr >= N || cc < 0 || cc >= N) return false
            for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) {
                var nr = rr + dr, nc = cc + dc
                if (nr >= 0 && nr < N && nc >= 0 && nc < N && grid[nr * N + nc]) return false
            }
        }
        return true
    }
    function randomFleet() {
        for (var tries = 0; tries < 300; tries++) {
            var grid = [], list = [], j, ok = true
            for (var q = 0; q < N * N; q++) grid.push(0)
            for (j = 0; j < FLEET.length && ok; j++) {
                var spot = null
                for (var t2 = 0; t2 < 400 && !spot; t2++) {
                    var v = Math.random() < 0.5 ? 1 : 0
                    var r = Math.floor(Math.random() * N), c = Math.floor(Math.random() * N)
                    if (fits(grid, r, c, FLEET[j], v)) spot = [r, c, FLEET[j], v]
                }
                if (!spot) { ok = false; break }
                for (var t3 = 0; t3 < FLEET[j]; t3++) grid[(spot[0] + (spot[3] ? t3 : 0)) * N + spot[1] + (spot[3] ? 0 : t3)] = j + 1
                list.push(spot)
            }
            if (ok) return list
        }
        return null
    }
    function finish(winner) { g.over = true; g.winner = winner; g.phase = "over" }
    function startFiring() { g.phase = "fire"; g.turn = 0 }

    g.act = function (id, a) {
        var i = seatIndex(seats, id)
        if (i < 0) return "You're not at this table."
        if (g.gone[i]) return ""
        if (g.over) return "The battle is over. Start a new one."
        if (g.phase === "place") {
            if (g.placed[i]) return "Your fleet is already placed. Wait for the other captain."
            var list = a.type === "auto" ? randomFleet() : a.ships
            if (!list) return "Couldn't place the fleet. Try again."
            var res = validFleet(list)
            if (typeof res === "string") return res
            g.own[i] = res.grid.slice()
            g.ships[i] = res.ships
            g.placed[i] = true
            if (g.placed[0] && g.placed[1]) startFiring()
            return ""
        }
        if (a.type !== "fire") return "Unknown move."
        if (i !== g.turn) return "Wait for your turn."
        var cell = Math.floor(Number(a.cell))
        if (!(cell >= 0 && cell < N * N)) return "Pick a square on the grid."
        var opp = 1 - i
        if (g.shots[i][cell]) return "You already fired there."
        var b = g.shots[i].slice()
        var hitShip = g.own[opp][cell]
        if (hitShip) {
            b[cell] = 2
            g.shots[i] = b
            var ship = g.ships[opp][hitShip - 1]
            ship.hits++
            if (ship.hits === ship.len) {
                g.sunkBy[i].push(ship.len)
                g.notice = seats[i].name + " sank a ship of " + ship.len + "!"
                var left = g.ships[opp].filter(function (sh) { return sh.hits < sh.len }).length
                if (left === 0) { finish(i); return "" }
            } else g.notice = seats[i].name + " hit!"
        } else {
            b[cell] = 1
            g.shots[i] = b
            g.notice = seats[i].name + " missed."
        }
        g.turn = opp
        return ""
    }
    g.leave = function (id) {
        var i = seatIndex(seats, id)
        if (i < 0 || g.gone[i]) return
        g.gone[i] = true
        if (!g.over) { finish(1 - i); g.notice = seats[i].name + " left the battle. " + seats[1 - i].name + " wins." }
    }
    g.view = function (id) {
        var you = seatIndex(seats, id), opp = 1 - you
        var mine = [], theirs = []
        for (var k = 0; k < N * N; k++) {
            var o = g.own[you][k]
            var shotAtMe = g.shots[opp][k]
            // 0 water, 1 ship, 2 ship hit, 3 water shot at
            mine.push(o ? (shotAtMe === 2 ? 2 : 1) : (shotAtMe === 1 ? 3 : 0))
            theirs.push(g.shots[you][k])       // 0 not fired, 1 miss, 2 hit
        }
        var msg
        if (g.over) msg = g.winner === you ? "Victory! The enemy fleet is at the bottom." : seats[g.winner].name + " sank your fleet."
        else if (g.phase === "place") msg = g.placed[you] ? "Fleet placed. Waiting for " + seats[opp].name + " to place theirs…" : "Place your fleet: tap a start square, then a direction."
        else msg = g.turn === you ? "Your turn. Fire at the enemy grid." : "Waiting for " + seats[opp].name + " to fire…"
        return {
            game: "sea", you: you, names: seats.map(function (s) { return s.name }), phase: g.phase,
            placed: g.placed.slice(), mine: mine, theirs: theirs, mySunk: g.sunkBy[opp].slice(), theirSunk: g.sunkBy[you].slice(),
            fleet: FLEET.slice(), turn: g.turn, yourTurn: !g.over && g.phase === "fire" && g.turn === you,
            over: g.over, winner: g.winner, notice: g.notice, msg: msg
        }
    }
    return g
}

// ---------- Texas Hold'em ----------

// Pots from what each seat put in this hand. contrib: total per seat; folded: bool per seat; order: seats
// from the button, used to hand out odd chips. Returns [{amount, eligible: [seat...]}] (main pot first).
function pokerPots(contrib, folded) {
    var levels = []
    contrib.forEach(function (c) { if (c > 0 && levels.indexOf(c) < 0) levels.push(c) })
    levels.sort(function (a, b) { return a - b })
    var pots = [], prev = 0, carry = 0
    levels.forEach(function (L) {
        var amount = carry, i
        for (i = 0; i < contrib.length; i++) amount += Math.min(contrib[i], L) - Math.min(contrib[i], prev)
        carry = 0
        var elig = []
        for (i = 0; i < contrib.length; i++) if (!folded[i] && contrib[i] >= L) elig.push(i)
        if (elig.length === 0) carry = amount
        else pots.push({ amount: amount, eligible: elig })
        prev = L
    })
    if (carry > 0) {
        if (pots.length) pots[pots.length - 1].amount += carry
        else pots.push({ amount: carry, eligible: [] })
    }
    return pots
}

// Winners and payout for every pot. scores: best hand per seat (higher wins), or -1 for seats not in the showdown.
// Odd chips go to the first winner clockwise from the button.
function pokerPayouts(pots, scores, button, n) {
    var won = []
    for (var i = 0; i < n; i++) won.push(0)
    pots.forEach(function (p) {
        if (p.amount <= 0 || !p.eligible.length) return
        var top = -1
        p.eligible.forEach(function (s) { if (scores[s] > top) top = scores[s] })
        var w = p.eligible.filter(function (s) { return scores[s] === top })
        // clockwise from the button
        w.sort(function (a, b) { return ((a - button - 1 + 2 * n) % n) - ((b - button - 1 + 2 * n) % n) })
        var share = Math.floor(p.amount / w.length), rest = p.amount - share * w.length
        w.forEach(function (s, k) { won[s] += share + (k < rest ? 1 : 0) })
    })
    return won
}

function newPoker(seats, opts) {
    var C = opts.C
    var start = opts.start || START
    var n = seats.length
    var deckFn = opts.deck || function (k) { return C.deck(k) }
    var g = {
        game: "poker", seats: seats, over: false, notice: "", phase: "wait",
        stacks: [], away: [], button: -1, hand: null, toAct: -1, handNo: 0, last: null, winnerIdx: -1
    }
    for (var i = 0; i < n; i++) { g.stacks.push(start); g.away.push(false) }

    function active(j) { return !g.away[j] && g.stacks[j] > 0 }
    function nextActive(from, pred) {
        for (var k = 1; k <= n; k++) { var j = (from + k + n) % n; if (pred(j)) return j }
        return -1
    }
    function canAct(j) { return g.hand && !g.hand.folded[j] && !g.hand.allin[j] && !g.away[j] && seatsIn(j) }
    function seatsIn(j) { return g.hand && g.hand.inHand[j] }
    function needsAct(j) { return canAct(j) && (!g.hand.acted[j] || g.hand.bet[j] < g.hand.curBet) }

    function put(j, amount) {
        var h = g.hand
        var pay = Math.max(0, Math.min(amount, g.stacks[j]))
        g.stacks[j] -= pay
        h.bet[j] += pay; h.contrib[j] += pay
        if (g.stacks[j] === 0) h.allin[j] = true
        return pay
    }

    // t: "Need at least two players with chips."
    // t: "All-in %1"
    // t: "Small blind %1"
    // t: "Big blind %1"
    // t: "%1 wins %2 without a showdown."
    // t: "%1 split the pot with %2"
    // t: "%1 wins with %2"
    // t: "%1 split the pot"
    // t: "%1 wins"
    // t: "high card"
    // t: "pair"
    // t: "two pair"
    // t: "three of a kind"
    // t: "straight"
    // t: "flush"
    // t: "full house"
    // t: "four of a kind"
    // t: "straight flush"
    // t: "royal flush"
    // t: "%1 has all the chips. Game over."
    // t: "The next hand hasn't been dealt yet."
    // t: "Fold"
    // t: "Check"
    // t: "Call %1"
    // t: "Enter the amount to raise to."
    // t: "A raise must be more than %1."
    // t: "Raise to at least %1."
    // t: "Raise to %1"
    // t: "Left"
    // t: "You won the table!"
    // t: "%1 won the table."
    // t: "Game over."
    // t: "Waiting for the first hand. Anyone can tap Deal."
    // t: "Tap Deal for the next hand."
    // t: "Your turn. %1 to call."
    // t: "Your turn. Check, bet or raise."
    // t: "You're out of this hand."
    function startHand() {
        var dealable = []
        for (var j = 0; j < n; j++) if (active(j)) dealable.push(j)
        if (dealable.length < 2) return "Need at least two players with chips."
        var d = deckFn(1)
        g.handNo++
        g.button = g.button < 0 ? dealable[0] : nextActive(g.button, active)
        var h = {
            deck: d, hole: [], board: [], bet: [], contrib: [], folded: [], allin: [], acted: [],
            inHand: [], lastAct: [], street: 0, curBet: 0, minRaise: BB, startCount: 0
        }
        for (var k = 0; k < n; k++) {
            h.hole.push(null); h.bet.push(0); h.contrib.push(0); h.folded.push(!active(k))
            h.allin.push(false); h.acted.push(false); h.inHand.push(active(k)); h.lastAct.push("")
        }
        g.hand = h
        g.last = null; g.phase = "play"; g.notice = ""
        // deal: one card at a time, starting left of the button
        for (var rnd = 0; rnd < 2; rnd++) {
            var s = g.button
            for (var c = 0; c < n; c++) {
                s = nextActive(s, active)
                if (!h.hole[s]) h.hole[s] = []
                h.hole[s].push(d.pop())
            }
        }
        var heads = dealable.length === 2
        var sb, bb, first
        if (heads) { sb = g.button; bb = nextActive(g.button, active); first = sb }
        else { sb = nextActive(g.button, active); bb = nextActive(sb, active); first = nextActive(bb, active) }
        var sbPut = put(sb, SB); h.lastAct[sb] = g.stacks[sb] === 0 ? "All-in " + sbPut : "Small blind " + sbPut
        var bbPut = put(bb, BB); h.lastAct[bb] = g.stacks[bb] === 0 ? "All-in " + bbPut : "Big blind " + bbPut
        h.curBet = h.bet[bb]; h.minRaise = BB
        h.toAct = -1
        g.toAct = -1
        for (var q = 1; q <= n; q++) {
            var cand = (first + q - 1 + n) % n
            if (canAct(cand)) { g.toAct = cand; break }
        }
        if (g.toAct < 0 || !needsAct(g.toAct)) { g.toAct = -1; runOut() }
        return ""
    }

    function award(winnerSeat, amount) {
        g.stacks[winnerSeat] += amount
        g.notice = seats[winnerSeat].name + " wins " + amount + " without a showdown."
        endHand(null)
    }

    function nextStreet() {
        var h = g.hand
        h.street++
        h.curBet = 0; h.minRaise = BB
        for (var k = 0; k < n; k++) { h.bet[k] = 0; h.acted[k] = false; if (!h.allin[k] && !h.folded[k]) h.lastAct[k] = "" }
        h.deck.pop()                                   // burn
        var cards = h.street === 1 ? 3 : 1
        for (var c = 0; c < cards; c++) h.board.push(h.deck.pop())
    }

    function runOut() {
        var h = g.hand
        while (h.street < 3) nextStreet()
        showdown()
    }

    function showdown() {
        var h = g.hand
        var scores = [], i
        for (i = 0; i < n; i++) scores.push(!h.folded[i] && h.hole[i] ? C.best(h.hole[i].concat(h.board)) : -1)
        var pots = pokerPots(h.contrib, h.folded)
        var won = pokerPayouts(pots, scores, g.button, n)
        var names = []
        for (i = 0; i < n; i++) { g.stacks[i] += won[i]; if (won[i] > 0) names.push(seats[i].name) }
        var top = -1
        for (i = 0; i < n; i++) if (won[i] > 0 && (top < 0 || won[i] > won[top])) top = i
        var shown = []
        for (i = 0; i < n; i++) if (!h.folded[i] && h.hole[i]) shown.push(i)
        var best = top >= 0 ? C.NAMES[C.category(scores[top])] : ""
        g.notice = names.join(" & ") + (names.length > 1 ? " split the pot" : " wins") + (best ? " with " + best.toLowerCase() : "")
        endHand({ board: h.board.slice(), shown: shown, won: won, scores: scores })
    }

    function endHand(result) {
        var h = g.hand
        // keep the hole cards for the showdown view; a hand won without a showdown shows nothing
        g.lastHole = h.hole.map(function (x) { return x ? x.slice() : null })
        g.last = result || { board: h.board.slice(), shown: [], won: [], scores: [] }
        g.hand = null
        g.toAct = -1
        g.phase = "wait"
        var alive = []
        for (var k = 0; k < n; k++) if (active(k)) alive.push(k)
        if (alive.length < 2) {
            g.over = true
            g.winnerIdx = alive.length ? alive[0] : -1
            if (g.winnerIdx >= 0) g.notice = seats[g.winnerIdx].name + " has all the chips. Game over."
        }
    }

    g.act = function (id, a) {
        var j = seatIndex(seats, id)
        if (j < 0) return "You're not at this table."
        if (g.over) return "The game is over. Start a new one."
        if (!g.hand) {
            if (a.type !== "deal") return "The next hand hasn't been dealt yet."
            return startHand()
        }
        if (j !== g.toAct) return "Wait for your turn."
        var h = g.hand
        if (a.type === "fold") {
            h.folded[j] = true; h.lastAct[j] = "Fold"; h.acted[j] = true
            g.notice = ""
        } else if (a.type === "call") {
            var need = h.curBet - h.bet[j]
            if (need <= 0) { h.lastAct[j] = "Check" }
            else {
                var paid = put(j, need)
                h.lastAct[j] = g.stacks[j] === 0 ? "All-in " + h.bet[j] : "Call " + paid
            }
            h.acted[j] = true
        } else if (a.type === "raise") {
            var maxTo = h.bet[j] + g.stacks[j]
            var to = Math.floor(Number(a.to))
            if (!(to > 0)) return "Enter the amount to raise to."
            if (to >= maxTo) to = maxTo
            if (to < h.curBet) return "A raise must be more than " + h.curBet + "."
            if (to === h.curBet && to < maxTo) return "A raise must be more than " + h.curBet + "."
            var inc = to - h.curBet
            if (to < maxTo && inc < h.minRaise) return "Raise to at least " + (h.curBet + h.minRaise) + "."
            put(j, to - h.bet[j])
            if (to > h.curBet) {
                if (inc >= h.minRaise) h.minRaise = inc
                h.curBet = to
                for (var k = 0; k < n; k++) if (k !== j) h.acted[k] = false
            }
            h.acted[j] = true
            h.lastAct[j] = g.stacks[j] === 0 ? "All-in " + h.bet[j] : "Raise to " + h.bet[j]
        } else return "Unknown move."
        // who acts next: the first player after j who still has to act
        var live = []
        for (var m = 0; m < n; m++) if (!h.folded[m] && h.inHand[m]) live.push(m)
        if (live.length === 1) { award(live[0], h.contrib.reduce(function (x, y) { return x + y }, 0)); return "" }
        var canAnyone = []
        for (var q = 0; q < n; q++) if (canAct(q)) canAnyone.push(q)
        var streetDone = true
        for (var s2 = 0; s2 < n; s2++) if (needsAct(s2)) { streetDone = false; break }
        if (streetDone) {
            if (canAnyone.length <= 1) { runOut(); return "" }
            if (h.street === 3) { showdown(); return "" }
            nextStreet()
            g.toAct = nextActive(g.button, function (x) { return canAct(x) })
            return ""
        }
        var nxt = -1
        for (var t = 1; t <= n; t++) { var cc = (j + t) % n; if (needsAct(cc)) { nxt = cc; break } }
        g.toAct = nxt
        return ""
    }

    // a player's tablet dropped: their cards are folded and they sit out the next deals
    g.leave = function (id) {
        var j = seatIndex(seats, id)
        if (j < 0 || g.away[j]) return
        g.away[j] = true
        g.notice = seats[j].name + " left the table."
        if (g.hand && !g.hand.folded[j]) {
            var wasTurn = g.toAct === j
            g.hand.folded[j] = true; g.hand.lastAct[j] = "Left"
            if (wasTurn) g.act(id, { type: "fold" })
            else {
                var live = []
                for (var m = 0; m < n; m++) if (!g.hand.folded[m] && g.hand.inHand[m]) live.push(m)
                if (live.length === 1) award(live[0], g.hand.contrib.reduce(function (x, y) { return x + y }, 0))
            }
        }
        var alive = []
        for (var k = 0; k < n; k++) if (active(k)) alive.push(k)
        if (!g.hand && alive.length < 2 && !g.over) {
            g.over = true; g.winnerIdx = alive.length ? alive[0] : -1
        }
    }

    g.view = function (id) {
        var you = seatIndex(seats, id)
        var h = g.hand
        var shownSet = g.last ? g.last.shown : []
        var out = []
        for (var k = 0; k < n; k++) {
            out.push({
                name: seats[k].name, stack: g.stacks[k], bet: h ? h.bet[k] : 0,
                folded: h ? h.folded[k] : false, allin: h ? h.allin[k] : false, away: g.away[k],
                out: !g.away[k] && g.stacks[k] === 0, dealer: g.button === k && !!h, toAct: h ? g.toAct === k : false,
                last: h ? h.lastAct[k] : ""
            })
        }
        // cards: your own hand while it's live; at showdown every hand still in is shown
        var holes = []
        for (var m = 0; m < n; m++) {
            var cards = null
            if (h && h.hole[m] && m === you) cards = h.hole[m].slice()
            else if (!h && shownSet.indexOf(m) >= 0 && g.lastHole && g.lastHole[m]) cards = g.lastHole[m].slice()
            else if (!h && you === m && g.lastHole && g.lastHole[m]) cards = g.lastHole[m].slice()
            holes.push(cards)
        }
        var board = h ? h.board.slice() : (g.last ? g.last.board.slice() : [])
        var pot = h ? h.contrib.reduce(function (x, y) { return x + y }, 0) : 0
        var youSeat = you >= 0 ? out[you] : null
        var toCall = h && you >= 0 ? Math.max(0, h.curBet - h.bet[you]) : 0
        var yourTurn = !!h && you === g.toAct
        var msg
        if (g.over) msg = g.winnerIdx === you ? "You won the table!" : (g.winnerIdx >= 0 ? seats[g.winnerIdx].name + " won the table." : "Game over.")
        else if (!h) msg = g.handNo === 0 ? "Waiting for the first hand. Anyone can tap Deal." : "Tap Deal for the next hand."
        else if (yourTurn) msg = toCall > 0 ? "Your turn. " + toCall + " to call." : "Your turn. Check, bet or raise."
        else if (you >= 0 && h.folded[you]) msg = "You're out of this hand."
        else msg = "Waiting for " + seats[g.toAct].name + "…"
        return {
            game: "poker", you: you, phase: h ? "play" : "wait", over: g.over, winnerIdx: g.winnerIdx,
            seats: out, holes: holes, board: board, pot: pot, toCall: toCall,
            minRaise: h ? h.minRaise : BB, curBet: h ? h.curBet : 0,
            maxTo: h && you >= 0 ? h.bet[you] + g.stacks[you] : 0,
            yourTurn: yourTurn, handNo: g.handNo, notice: g.notice, msg: msg,
            last: g.last ? { won: g.last.won, scores: g.last.scores } : null,
            mine: youSeat, canDeal: !h && !g.over
        }
    }
    return g
}

// ---------- Blackjack (host deals) ----------

function bjTotal(cards) {
    var t = 0, aces = 0
    for (var i = 0; i < cards.length; i++) {
        var v = Math.min(10, cards[i].r)
        if (cards[i].r === 1) { aces++; v = 11 }
        t += v
    }
    while (t > 21 && aces) { t -= 10; aces-- }
    return t
}

function newBlackjack(seats, opts) {
    var C = opts.C
    var n = seats.length
    // t: "Bust. Lost %1"
    // t: "Both blackjack. Push"
    // t: "Blackjack! Won %1"
    // t: "Dealer blackjack. Lost %1"
    // t: "Dealer busts. Won %1"
    // t: "Won %1"
    // t: "Lost %1"
    // t: "Push"
    // t: "Bust. Lost %1. Fresh stack"
    // t: "Both blackjack. Push. Fresh stack"
    // t: "Dealer blackjack. Lost %1. Fresh stack"
    // t: "Lost %1. Fresh stack"
    // t: "Push. Fresh stack"
    // t: "Round %1 is over. Place your bets for the next round."
    // t: "The dealer only deals."
    // t: "The round is already on."
    // t: "Nobody has bet yet."
    // t: "Place your bet first."
    // t: "Bets are from %1 to %2."
    // t: "You don't have that many chips."
    // t: "You can only double on your first two cards."
    // t: "You don't have the chips to double."
    // t: "Waiting for bets. Deal when everyone is ready."
    // t: "Dealing done."
    // t: "Bet %1. Waiting for the dealer."
    // t: "Place your bet (%1 to %2)."
    // t: "Your turn. Hit, stand or double."
    // t: "You're sitting this round out."
    var deckFn = opts.deck || function (k) { return C.deck(k) }
    var g = {
        game: "bj", seats: seats, over: false, notice: "", phase: "bet", shoe: null,
        stacks: [], bets: [], hands: [], status: [], away: [], turn: -1, dealerCards: [], dealerDone: false, roundNo: 0,
        results: []
    }
    for (var i = 0; i < n; i++) { g.stacks.push(i === 0 ? 0 : (opts.start || START)); g.bets.push(0); g.hands.push([]); g.status.push(""); g.away.push(false); g.results.push("") }
    function draw() {
        if (!g.shoe || g.shoe.length < 60) g.shoe = deckFn(6)
        return g.shoe.pop()
    }
    function nextPlayer(from) {
        for (var k = 1; k < n; k++) {
            var j = (from + k) % n
            if (j === 0) return -1
            if (g.status[j] === "play") return j
        }
        return -1
    }
    function settle() {
        var dt = bjTotal(g.dealerCards)
        var dBJ = g.dealerCards.length === 2 && dt === 21
        for (var j = 1; j < n; j++) {
            if (!g.bets[j]) continue
            var b = g.bets[j], pt = bjTotal(g.hands[j]), pBJ = g.hands[j].length === 2 && pt === 21 && g.status[j] !== "double"
            var payout = 0, word
            if (g.status[j] === "bust" || pt > 21) { payout = 0; word = "Bust. Lost " + b }
            else if (pBJ && dBJ) { payout = b; word = "Both blackjack. Push" }
            else if (pBJ) { payout = b + Math.floor(b * 1.5); word = "Blackjack! Won " + Math.floor(b * 1.5) }
            else if (dBJ) { payout = 0; word = "Dealer blackjack. Lost " + b }
            else if (dt > 21) { payout = b * 2; word = "Dealer busts. Won " + b }
            else if (pt > dt) { payout = b * 2; word = "Won " + b }
            else if (pt < dt) { payout = 0; word = "Lost " + b }
            else { payout = b; word = "Push" }
            g.stacks[j] += payout
            if (g.stacks[j] < BJ_MIN) { g.stacks[j] = opts.start || START; word += ". Fresh stack" }
            g.results[j] = word
        }
        g.bets = g.bets.map(function () { return 0 })
        g.phase = "bet"; g.turn = -1
        g.notice = "Round " + g.roundNo + " is over. Place your bets for the next round."
    }
    function endPlayerTurns() {
        // the dealer plays out the hand: hits to 17, stands on all 17s
        var any = false
        for (var j = 1; j < n; j++) if (g.bets[j]) any = true
        if (!any) { g.dealerDone = true; g.phase = "bet"; g.turn = -1; return }
        while (bjTotal(g.dealerCards) < 17) g.dealerCards.push(draw())
        g.dealerDone = true
        settle()
    }
    function firstTurn() {
        for (var j = 1; j < n; j++) if (g.status[j] === "play") return j
        return -1
    }
    g.act = function (id, a) {
        var j = seatIndex(seats, id)
        if (j < 0) return "You're not at this table."
        if (g.away[j]) return ""
        if (j === 0) {
            if (a.type !== "deal") return "The dealer only deals."
            if (g.phase !== "bet") return "The round is already on."
            var someBet = false
            for (var q = 1; q < n; q++) if (g.bets[q] > 0) someBet = true
            if (!someBet) return "Nobody has bet yet."
            g.roundNo++
            g.dealerCards = [draw(), draw()]
            g.dealerDone = false
            for (var k = 1; k < n; k++) {
                g.results[k] = ""
                if (!g.bets[k]) { g.status[k] = "out"; g.hands[k] = []; continue }
                g.stacks[k] -= g.bets[k]
                g.hands[k] = [draw(), draw()]
                g.status[k] = "play"
            }
            g.phase = "play"
            g.notice = ""
            // natural blackjacks are settled at once: a player with one stands
            for (var m = 1; m < n; m++) if (g.status[m] === "play" && g.hands[m].length === 2 && bjTotal(g.hands[m]) === 21) g.status[m] = "stand"
            g.turn = firstTurn()
            if (g.turn < 0) endPlayerTurns()
            return ""
        }
        if (g.phase === "bet") {
            if (a.type !== "bet") return "Place your bet first."
            var amount = Math.floor(Number(a.amount))
            if (!(amount >= BJ_MIN && amount <= BJ_MAX)) return "Bets are from " + BJ_MIN + " to " + BJ_MAX + "."
            if (amount > g.stacks[j]) return "You don't have that many chips."
            g.bets[j] = amount
            g.results[j] = ""
            return ""
        }
        if (g.turn !== j) return "Wait for your turn."
        var hand = g.hands[j]
        if (a.type === "hit") {
            hand.push(draw())
            if (bjTotal(hand) > 21) { g.status[j] = "bust" }
            else if (bjTotal(hand) === 21) g.status[j] = "stand"
        } else if (a.type === "stand") {
            g.status[j] = "stand"
        } else if (a.type === "double") {
            if (hand.length !== 2) return "You can only double on your first two cards."
            if (g.stacks[j] < g.bets[j]) return "You don't have the chips to double."
            g.stacks[j] -= g.bets[j]
            g.bets[j] *= 2
            hand.push(draw())
            g.status[j] = bjTotal(hand) > 21 ? "bust" : "double"
        } else return "Unknown move."
        if (g.status[j] !== "play") {
            g.turn = nextPlayer(j)
            if (g.turn < 0) endPlayerTurns()
        }
        return ""
    }
    g.leave = function (id) {
        var j = seatIndex(seats, id)
        if (j <= 0 || g.away[j]) return
        g.away[j] = true
        g.notice = seats[j].name + " left the table."
        if (g.phase === "bet") { g.bets[j] = 0; return }
        if (g.turn === j) { g.status[j] = "stand"; g.turn = nextPlayer(j); if (g.turn < 0) endPlayerTurns() }
        else if (g.status[j] === "play") g.status[j] = "stand"
    }
    g.view = function (id) {
        var you = seatIndex(seats, id)
        var dealerShown = g.phase === "play" ? [g.dealerCards[0]] : g.dealerCards.slice()
        var rows = []
        for (var j = 0; j < n; j++) {
            var show = j === 0 ? [] : g.hands[j].slice()
            rows.push({
                name: seats[j].name, stack: j === 0 ? 0 : g.stacks[j], bet: g.bets[j],
                cards: show, total: show.length ? bjTotal(show) : 0, status: g.status[j], away: g.away[j],
                result: g.results[j], turn: g.phase === "play" && g.turn === j
            })
        }
        var msg, yourTurn = g.phase === "play" && you > 0 && g.turn === you
        if (you === 0) {
            msg = g.phase === "bet" ? "Waiting for bets. Deal when everyone is ready." : g.turn > 0 ? "Waiting for " + seats[g.turn].name + "…" : "Dealing done."
        } else if (g.phase === "bet") msg = g.bets[you] ? "Bet " + g.bets[you] + ". Waiting for the dealer." : "Place your bet (" + BJ_MIN + " to " + BJ_MAX + ")."
        else if (yourTurn) msg = "Your turn. Hit, stand or double."
        else if (g.bets[you]) msg = "Waiting for " + seats[g.turn].name + "…"
        else msg = "You're sitting this round out."
        return {
            game: "bj", you: you, names: seats.map(function (s) { return s.name }), phase: g.phase,
            dealer: { cards: dealerShown, total: dealerShown.length ? bjTotal(dealerShown) : 0, hidden: g.phase === "play" && g.dealerCards.length > 1 },
            players: rows, turn: g.turn, yourTurn: yourTurn, roundNo: g.roundNo,
            canDeal: you === 0 && g.phase === "bet", notice: g.notice, msg: msg,
            mine: you > 0 ? rows[you] : null, min: BJ_MIN, max: BJ_MAX, over: g.over
        }
    }
    return g
}

// ---------- shared by the remote board games ----------

// Offer a draw, accept it, decline it or resign. Returns true when it handled the action.
// t: "%1 resigned. %2 wins."
// t: "%1 offers a draw. Tap Accept draw to agree."
// t: "Nobody has offered a draw."
// t: "The game is a draw."
// t: "%1 says no to a draw."
// t: "%1 left the game. %2 wins."
// t: "Your move."
function boardDrawAction(g, i, a) {
    var seats = g.seats
    if (a.type === "resign") {
        g.over = true; g.winner = 1 - i; g.notice = seats[i].name + " resigned. " + seats[1 - i].name + " wins."
        return true
    }
    if (a.type === "offer-draw") {
        if (g.drawOffer !== i) { g.drawOffer = i; g.notice = seats[i].name + " offers a draw. Tap Accept draw to agree." }
        return true
    }
    if (a.type === "accept-draw") {
        if (g.drawOffer < 0 || g.drawOffer === i) g.notice = "Nobody has offered a draw."
        else { g.over = true; g.winner = -1; g.notice = "The game is a draw." }
        return true
    }
    if (a.type === "decline-draw") {
        if (g.drawOffer >= 0 && g.drawOffer !== i) { g.drawOffer = -1; g.notice = seats[i].name + " says no to a draw." }
        return true
    }
    return false
}
function boardLeave(g, i) {
    if (g.over) return
    g.over = true; g.winner = 1 - i; g.notice = g.seats[i].name + " left the game. " + g.seats[1 - i].name + " wins."
}
function boardView(g, id, extra) {
    var you = seatIndex(g.seats, id)
    var v = { you: you, names: g.seats.map(function (s) { return s.name }), over: g.over, winner: g.winner,
              notice: g.notice, drawOffer: g.drawOffer, yourTurn: !g.over && you === g.turnSeat() }
    v.msg = !g.over ? (v.yourTurn ? "Your move." : "Waiting for " + g.seats[g.turnSeat()].name + "…") : g.resultText(you)
    for (var k in extra) v[k] = extra[k]
    return v
}
function boardResult(g, you) {
    if (g.winner === -1) return "It's a draw."
    return g.winner === you ? "You win!" : g.seats[g.winner].name + " wins."
}

// ---------- Chess ----------

// t: "That's not a legal move."
// t: "Checkmate! %1 wins."
// t: "Stalemate. It's a draw."
// t: "Check!"
// t: "Captured %1."
// t: "%1 wins. The other side has no moves left."
// t: "Draw. Forty moves each without a capture."
function newChess(seats, opts) {
    var CH = opts.Chess
    var g = { game: "chess", seats: seats, over: false, notice: "", st: CH.start(), last: null, check: false,
              drawOffer: -1, winner: -1, moves: [] }
    g.turnSeat = function () { return g.st.w ? 0 : 1 }
    g.resultText = function (you) { return boardResult(g, you) }
    g.legalNow = function () { return CH.legal(g.st, false) }
    g.act = function (id, a) {
        var i = seatIndex(seats, id)
        if (i < 0) return "You're not at this table."
        if (g.over && a.type !== "move" && a.type !== "again") return "The game is over. Start a new one."
        if (a.type === "again") {
            if (!g.over) return "The game is still on."
            g.st = CH.start(); g.over = false; g.winner = -1; g.last = null; g.check = false; g.drawOffer = -1; g.notice = ""
            return ""
        }
        if (boardDrawAction(g, i, a)) return ""
        if (a.type !== "move") return "Unknown move."
        if (g.over) return "The game is over. Start a new one."
        if (i !== g.turnSeat()) return "Wait for your turn."
        var f = Math.floor(Number(a.f)), t = Math.floor(Number(a.t))
        var found = null, all = g.legalNow()
        for (var k = 0; k < all.length; k++) if (all[k].f === f && all[k].t === t) { found = all[k]; break }
        if (!found) return "That's not a legal move."
        g.st = CH.make(g.st, found)
        g.last = { f: f, t: t }
        g.drawOffer = -1
        var st = CH.status(g.st)
        g.check = st === "check"
        if (st === "mate") { g.over = true; g.winner = i; g.notice = "Checkmate! " + seats[i].name + " wins." }
        else if (st === "stalemate") { g.over = true; g.winner = -1; g.notice = "Stalemate. It's a draw." }
        else g.notice = g.check ? "Check!" : ""
        return ""
    }
    g.leave = function (id) { var i = seatIndex(seats, id); if (i >= 0) boardLeave(g, i) }
    g.view = function (id) {
        var you = seatIndex(seats, id)
        var moves = []
        if (!g.over && you === g.turnSeat()) g.legalNow().forEach(function (m) { moves.push({ f: m.f, t: m.t }) })
        return boardView(g, id, { game: "chess", board: g.st.b.slice(), flip: you === 1, last: g.last, check: g.check, moves: moves })
    }
    return g
}

// ---------- Checkers (English draughts, 8x8) ----------

function newCheckers(seats, opts) {
    var CK = opts.Checkers
    var g = { game: "checkers", seats: seats, over: false, notice: "", b: CK.start(), side: "w", last: null,
              quiet: 0, drawOffer: -1, winner: -1 }
    g.turnSeat = function () { return g.side === "w" ? 0 : 1 }
    g.resultText = function (you) { return boardResult(g, you) }
    g.act = function (id, a) {
        var i = seatIndex(seats, id)
        if (i < 0) return "You're not at this table."
        if (g.over && a.type !== "move" && a.type !== "again") return "The game is over. Start a new one."
        if (a.type === "again") {
            if (!g.over) return "The game is still on."
            g.b = CK.start(); g.side = "w"; g.over = false; g.winner = -1; g.last = null; g.quiet = 0; g.drawOffer = -1; g.notice = ""
            return ""
        }
        if (boardDrawAction(g, i, a)) return ""
        if (a.type !== "move") return "Unknown move."
        if (g.over) return "The game is over. Start a new one."
        if (i !== g.turnSeat()) return "Wait for your turn."
        var from = Math.floor(Number(a.from)), to = Math.floor(Number(a.to))
        var found = null, all = CK.legal(g.b, g.side)
        for (var k = 0; k < all.length; k++) if (all[k].from === from && all[k].path[all[k].path.length - 1] === to) { found = all[k]; break }
        if (!found) return "That's not a legal move."
        g.b = CK.apply(g.b, found)
        g.last = { from: from, to: to, path: found.path.slice() }
        g.drawOffer = -1
        g.quiet = found.caps.length ? 0 : g.quiet + 1
        g.side = g.side === "w" ? "b" : "w"
        g.notice = found.caps.length ? "Captured " + found.caps.length + "." : ""
        if (CK.legal(g.b, g.side).length === 0) { g.over = true; g.winner = i; g.notice = seats[i].name + " wins. The other side has no moves left." }
        else if (g.quiet >= 80) { g.over = true; g.winner = -1; g.notice = "Draw. Forty moves each without a capture." }
        return ""
    }
    g.leave = function (id) { var i = seatIndex(seats, id); if (i >= 0) boardLeave(g, i) }
    g.view = function (id) {
        var you = seatIndex(seats, id)
        var moves = []
        if (!g.over && you === g.turnSeat()) {
            var seen = {}
            CK.legal(g.b, g.side).forEach(function (m) {
                var key = m.from + ">" + m.path[m.path.length - 1]
                if (!seen[key]) { seen[key] = true; moves.push({ from: m.from, to: m.path[m.path.length - 1] }) }
            })
        }
        return boardView(g, id, { game: "checkers", board: g.b.slice(), flip: you === 1, last: g.last, moves: moves })
    }
    return g
}

// ---------- Go, 9x9 (GoNine.js rules: captures and simple ko; area scoring with komi 6.5) ----------

var GO_KOMI = 6.5
var GO_N = 9
function goNeighbours(i) {
    var r = Math.floor(i / GO_N), c = i % GO_N, out = []
    if (r > 0) out.push(i - GO_N)
    if (r < GO_N - 1) out.push(i + GO_N)
    if (c > 0) out.push(i - 1)
    if (c < GO_N - 1) out.push(i + 1)
    return out
}
// Chinese area score: stones plus the empty regions that touch only one colour. Returns {b, w}.
function goArea(b) {
    var sc = { b: 0, w: 0 }, seen = [], i
    for (i = 0; i < b.length; i++) { seen.push(false); if (b[i] === 1) sc.b++; else if (b[i] === 2) sc.w++ }
    for (i = 0; i < b.length; i++) {
        if (b[i] !== 0 || seen[i]) continue
        var stack = [i], region = 1, touchB = false, touchW = false
        seen[i] = true
        while (stack.length) {
            var p = stack.pop(), ns = goNeighbours(p)
            for (var k = 0; k < ns.length; k++) {
                var q = ns[k]
                if (b[q] === 1) touchB = true
                else if (b[q] === 2) touchW = true
                else if (!seen[q]) { seen[q] = true; stack.push(q); region++ }
            }
        }
        if (touchB && !touchW) sc.b += region
        else if (touchW && !touchB) sc.w += region
    }
    return sc
}

// t: "You win! Black %1, white %2 (with komi)."
// t: "%1 wins. Black %2, white %3 (with komi)."
// t: "Both players passed. %1 wins by %2."
// t: "%1 passed."
// t: "Tap a point on the board."
// t: "That's a ko. You can't retake straight away."
// t: "A stone there would have no liberties."
// t: "%1 captured %2."
function newGo(seats, opts) {
    var GO = opts.Go
    var g = { game: "go", seats: seats, over: false, notice: "", b: [], toMove: 1, ko: -1, passes: 0,
              last: -1, winner: -1, score: null, drawOffer: -1 }
    for (var i = 0; i < GO_N * GO_N; i++) g.b.push(0)
    g.turnSeat = function () { return g.toMove === 1 ? 0 : 1 }
    g.resultText = function (you) {
        if (!g.score) return "Game over."
        var line = "Black " + g.score.b + ", white " + (g.score.w + GO_KOMI) + " (with komi)."
        return g.winner === you ? "You win! " + line : g.seats[g.winner].name + " wins. " + line
    }
    // the stone placed on cell i must leave a group with a liberty or capture something; a ko retake is illegal
    g.act = function (id, a) {
        var i = seatIndex(seats, id)
        if (i < 0) return "You're not at this table."
        if (g.over) return "The game is over. Start a new one."
        if (boardDrawAction(g, i, a)) return ""
        if (a.type === "pass") {
            if (i !== g.turnSeat()) return "Wait for your turn."
            g.passes++; g.ko = -1; g.last = -1
            g.toMove = 3 - g.toMove
            if (g.passes >= 2) {
                g.over = true; g.score = goArea(g.b)
                var diff = g.score.b - g.score.w - GO_KOMI
                g.winner = diff > 0 ? 0 : 1
                g.notice = "Both players passed. " + seats[g.winner].name + " wins by " + Math.abs(diff).toFixed(1) + "."
            } else g.notice = seats[i].name + " passed."
            return ""
        }
        if (a.type !== "play") return "Unknown move."
        if (i !== g.turnSeat()) return "Wait for your turn."
        var cell = Math.floor(Number(a.cell))
        if (!(cell >= 0 && cell < GO_N * GO_N)) return "Tap a point on the board."
        var colour = g.toMove
        var nb = g.b.slice()
        var cap = GO.place(nb, cell, colour, g.ko)
        if (cap < 0) return g.ko === cell ? "That's a ko. You can't retake straight away." : "A stone there would have no liberties."
        // ko point: exactly one stone taken, and the new stone is alone with that point as its only liberty
        var taken = []
        for (var k = 0; k < nb.length; k++) if (g.b[k] !== 0 && nb[k] === 0) taken.push(k)
        var ko = -1
        if (taken.length === 1) {
            var libs = goNeighbours(cell).filter(function (n) { return nb[n] === 0 })
            var mine = goNeighbours(cell).filter(function (n) { return nb[n] === colour })
            if (mine.length === 0 && libs.length === 1) ko = taken[0]
        }
        g.b = nb; g.ko = ko; g.passes = 0; g.last = cell
        g.toMove = 3 - colour
        g.drawOffer = -1
        g.notice = cap ? seats[i].name + " captured " + cap + "." : ""
        return ""
    }
    g.leave = function (id) { var i = seatIndex(seats, id); if (i >= 0) boardLeave(g, i) }
    g.view = function (id) {
        var you = seatIndex(seats, id)
        return boardView(g, id, { game: "go", board: g.b.slice(), last: g.last, black: g.toMove === 1, score: g.score })
    }
    return g
}

if (typeof module !== "undefined") module.exports = {
    GAMES: GAMES, FLEET: FLEET, SB: SB, BB: BB, START: START, BJ_MIN: BJ_MIN, BJ_MAX: BJ_MAX,
    parseAddress: parseAddress, newGame: newGame, pokerPots: pokerPots, pokerPayouts: pokerPayouts,
    bjTotal: bjTotal, seatIndex: seatIndex, goArea: goArea
}
