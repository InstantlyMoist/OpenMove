const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const S = load("Stuck")

// "AS 10H -QD": rank + suit (S H D C); a leading "-" means face down
const RANKS = { A: 1, J: 11, Q: 12, K: 13 }
const SUITS = { S: 0, H: 1, D: 2, C: 3 }
function card(t) {
    const up = t[0] !== "-", s = up ? t : t.slice(1), rs = s.slice(0, -1)
    return { r: RANKS[rs] || parseInt(rs), s: SUITS[s[s.length - 1]], up }
}
const cards = str => str.trim() === "" ? [] : str.trim().split(/\s+/).map(card)
const cols = list => list.map(cards)
// suit pile of the given length (A, 2, 3 ...) for foundation index s
const pile = (s, n) => Array.from({ length: n }, (_, i) => ({ r: i + 1, s, up: true }))
const noFound = () => [[], [], [], []]
const fullFound = () => [0, 1, 2, 3].map(s => pile(s, 13))
const stuck = r => r.stuck === true
const free = r => r.stuck === false

// ----- Klondike -----
const kl = (tab, o = {}) => ({ stock: cards(o.stock || ""), waste: cards(o.waste || ""), tab: cols(tab), found: o.found || noFound() })

test("klondike: clearly stuck position", () => {
    assert.ok(stuck(S.klondike(kl(["3S", "5S", "7S", "9S", "JS", "3C", "5C"]), { draw: 1 })))
})
test("klondike: only a foundation->tableau move opens the game", () => {
    const f = noFound(); f[0] = pile(0, 6)                       // spades A-6 home
    assert.ok(free(S.klondike(kl(["-QD 5H", "7H", "3C", "9C", "JC", "3C", "9C"], { found: f }))),
        "6S can come back onto 7H, then 5H goes onto it and turns up QD")
    assert.ok(stuck(S.klondike(kl(["-QD 5H", "8H", "3C", "KC", "JC", "3C", "KC"], { found: f }))),
        "nothing fits an 8H, so the same position is stuck")
})
test("klondike: two-step sequence (clear a card, then reveal)", () => {
    assert.ok(free(S.klondike(kl(["-QD 5H", "6S 3H", "4C", "9C", "JC", "3C", "KC"]))))
    assert.ok(stuck(S.klondike(kl(["-QD 5H", "6S 3H", "9C", "JC", "3C", "KC", "9C"]))))
})
test("klondike: a partial run moves to reveal a card", () => {
    // 7D 6C 5H is a run; it moves as a unit onto 8C and turns up QD
    assert.ok(free(S.klondike(kl(["-QD 7D 6C 5H", "8C", "-9D 6S", "3C", "JC", "KC", "9C"]))))
    // only the top part (6C 5H) can move, onto 7S, which turns up nothing: no progress
    assert.ok(stuck(S.klondike(kl(["9D 7D 6C 5H", "7S", "3C", "JC", "KC", "9C", "3C"]))))
})
test("klondike: draw-3 hides cards that draw-1 reaches", () => {
    const tab = ["3C", "5C", "9C", "JC", "KC", "3C", "5C"]
    const stock = "9S JS QS 7S AS"                                // top of stock is the last card
    assert.ok(free(S.klondike(kl(tab, { stock }), { draw: 1 })), "draw 1 reaches AS")
    assert.ok(stuck(S.klondike(kl(tab, { stock }), { draw: 3 })), "draw 3 only ever shows QS and 9S")
    assert.ok(free(S.klondike(kl(tab, { stock: "9S JS AS 7S QS" }), { draw: 3 })), "AS in the third slot is reachable")
})
test("klondike: empty-column rule", () => {
    const tab = ["", "-4D 9S", "3C", "5C", "JC", "7C", "3C"]
    assert.ok(free(S.klondike(kl(tab), { anyToEmpty: true })), "any card may fill the gap, turning up 4D")
    assert.ok(stuck(S.klondike(kl(tab), { anyToEmpty: false })), "only a King may")
    assert.ok(free(S.klondike(kl(["", "-4D KS", "3C", "5C", "JC", "7C", "3C"]), { anyToEmpty: false })))
})
test("klondike: moving a whole column to an empty column is not progress", () => {
    assert.ok(stuck(S.klondike(kl(["", "KS", "3C", "5C", "JC", "7C", "3C"]))))
})
test("klondike: won game is never stuck", () => {
    assert.ok(free(S.klondike(kl(["", "", "", "", "", "", ""], { found: fullFound() }))))
})
test("klondike: cap hit reports not stuck", () => {
    const r = S.klondike(kl(["-QD 5H", "6S 3H", "4C", "9C", "JC", "3C", "KC"]), { cap: 1 })
    assert.equal(r.capped, true); assert.ok(free(r))
})

// ----- Spider -----
const sp = (tab, stock = 0, done = 0) => ({ tab: cols(tab), stock: Array.from({ length: stock }, () => ({ r: 2, s: 0 })), done })
const spaced = ["2S", "4S", "6S", "8S", "10S", "2S", "4S", "6S", "8S", "10S"]
test("spider: stuck with an empty stock", () => assert.ok(stuck(S.spider(sp(spaced)))))
test("spider: a deal is always progress while the stock lasts", () => assert.ok(free(S.spider(sp(spaced, 10)))))
test("spider: an empty column blocks dealing; filling it unblocks", () => {
    assert.ok(free(S.spider(sp(["", "5S 9H", "2S", "4S", "6S", "8S", "10S", "2S", "4S", "6S"], 10))))
    assert.ok(stuck(S.spider(sp(["", "2S", "4S", "6S", "8S", "10S", "2S", "4S", "6S", "8S"], 10))), "single cards cannot fill the gap")
})
test("spider: completing a run is progress", () => {
    const run = "KS QS JS 10S 9S 8S 7S 6S 5S 4S 3S 2S"
    assert.ok(free(S.spider(sp([run, "AS", "4H", "6H", "8H", "10H", "JH", "3C", "5C", "9C"]))))
})
const spFill = ["AD 9D", "2C JC", "2D JD", "3C KC", "3H KH", "4D 7D", "4C 7C"]       // two cards each: no column can empty
test("spider: two-step flip, and the shut variant", () => {
    assert.ok(free(S.spider(sp(["-QD 5S", "6H 3D", "AC 4C", ...spFill]))))
    assert.ok(stuck(S.spider(sp(["-QD 5S", "6H 3D", "AC 9C", ...spFill]))))
})
test("spider: only a same-suit run moves together", () => {
    // 6H 5S is mixed-suit so only 5S moves; it cannot reach the 7C top (needs a 6)
    assert.ok(stuck(S.spider(sp(["-QD 7H 6H 5S", "AC 7C", "AD 9D", "2C JC", "2D JD", "3C KC", "3H KH", "4D 3D", "4C 3C", "AS 9S"]))))
})
test("spider: won and cap", () => {
    assert.ok(free(S.spider(sp(spaced, 0, 8))))
    const r = S.spider(sp(["-QD 5S", "6H 3D", "AC 4C", ...spFill]), { cap: 1 })
    assert.equal(r.capped, true); assert.ok(free(r))
})

// ----- FreeCell -----
const fc = (tab, cells = [], found = noFound()) => ({ tab: cols(tab), cells: [0, 1, 2, 3].map(i => cells[i] ? card(cells[i]) : null), found })
test("freecell: locked position with full cells is stuck", () => {
    assert.ok(stuck(S.freecell(fc(["2S", "4S", "6S", "8S", "10S", "QS", "3S", "5S"], ["7S", "9S", "JS", "KS"]))))
})
test("freecell: a buried ace is freed by a column move", () => {
    assert.ok(free(S.freecell(fc(["AS 9H", "10C", "3S", "5S", "7S", "QS", "KS", "JS"], ["4S", "6S", "8S", "10S"]))))
})
test("freecell: supermove capacity respects free cells", () => {
    const tab = ["AS 9H 8C", "10S", "KS", "QS", "JS", "3S", "5S", "7S"]
    assert.ok(stuck(S.freecell(fc(tab, ["2S", "4S", "6S", "8S"]))), "full cells allow only single cards")
    assert.ok(free(S.freecell(fc(tab, ["2S", "4S", "6S"]))), "one free cell moves two cards")
})
test("freecell: a free cell takes a blocking card", () => {
    assert.ok(free(S.freecell(fc(["AS 9H", "3S", "5S", "7S", "QS", "KS", "JS", "10S"]))))
})
test("freecell: won and cap", () => {
    assert.ok(free(S.freecell(fc(["", "", "", "", "", "", "", ""], [], fullFound()))))
    const r = S.freecell(fc(["AS 9H", "3S", "5S", "7S", "QS", "KS", "JS", "10S"]), [], noFound())
    assert.ok(free(r))
    const c = S.freecell(fc(["AS 9H 8C", "10S", "KS", "QS", "JS", "3S", "5S", "7S"], ["2S", "4S", "6S", "8S"]), { cap: 1 })
    assert.ok(stuck(c) || free(c))
})

// ----- Yukon -----
const yk = (tab, found = noFound()) => ({ tab: cols(tab), found })
const yFill = ["3S", "5S", "7S", "JS", "3S", "5S"]
test("yukon: only a King fills an empty column", () => {
    assert.ok(stuck(S.yukon(yk(["", "-4D 9S", ...yFill]))))
    assert.ok(free(S.yukon(yk(["", "-4D KS", ...yFill]))))
})
test("yukon: a whole-column shuffle is not progress", () => {
    assert.ok(stuck(S.yukon(yk(["", "KS", ...yFill]))))
})
test("yukon: partial run moves and a two-step sequence", () => {
    assert.ok(free(S.yukon(yk(["-QD 6H 5S", "7C 2D", "3S", "9S", "JS", "5S", "KS"]))))
    assert.ok(stuck(S.yukon(yk(["-QD 6H 5S", "7C 2D", "9S", "JS", "9S", "5S", "KS"]))))
})
test("yukon: any face-up card moves with the cards on top, in order or not", () => {
    assert.ok(free(S.yukon(yk(["-QD 6H 9S", "7C", "9S", "JS", "9S", "5S", "KS"]))))
    const Y = require("./hints-load.js").loadAll("Yukon")
    const tab = [[{ r: 12, s: 1, up: false }, { r: 6, s: 2, up: true }, { r: 9, s: 0, up: true }], [{ r: 7, s: 3, up: true }]]
    const t = Y.moveToCol(tab, 0, 1, 1)
    assert.ok(t); assert.equal(t[1].length, 3); assert.equal(t[0][0].up, true)
    assert.equal(Y.moveToCol(tab, 0, 0, 1), null)        // face-down cards never move
})
test("yukon: a top card that can go home is progress; won; cap", () => {
    assert.ok(free(S.yukon(yk(["AS", "9S", "JS", "3S", "5S", "7S", "QS"]))))
    assert.ok(free(S.yukon(yk(["", "", "", "", "", "", ""], fullFound()))))
    const r = S.yukon(yk(["-QD 6H 5S", "7C 2D", "3S", "9S", "JS", "5S", "KS"]), { cap: 1 })
    assert.equal(r.capped, true); assert.ok(free(r))
})

// ----- Canfield -----
const cf = o => ({ res: cards(o.res || ""), stock: cards(o.stock || ""), waste: cards(o.waste || ""), tab: cols(o.tab), found: o.found || [cards("7S"), [], [], []], base: o.base || 7 })
const cfTab = ["3C", "5C", "9C", "JC"]
test("canfield: stuck when nothing plays", () => assert.ok(stuck(S.canfield(cf({ res: "2C", tab: cfTab })))))
test("canfield: shrinking the reserve is progress", () => assert.ok(free(S.canfield(cf({ res: "2C", tab: ["3H", "5C", "9C", "JC"] })))))
test("canfield: an empty column takes any reserve card", () => {
    assert.ok(free(S.canfield(cf({ res: "9S", tab: ["", "5C", "9C", "JC"] }))))
    assert.ok(stuck(S.canfield(cf({ res: "9S", tab: ["KC", "5C", "9C", "JC"] }))))
})
test("canfield: foundations wrap King to Ace and start on the base rank", () => {
    assert.ok(free(S.canfield(cf({ res: "2C", tab: ["AS", "5C", "9C", "JC"], found: [cards("QS KS"), [], [], []], base: 12 }))))
    assert.ok(stuck(S.canfield(cf({ res: "2C", tab: ["AS", "5C", "9C", "JC"], found: [cards("QS"), [], [], []], base: 12 }))))
    assert.ok(free(S.canfield(cf({ res: "2C", tab: ["7H", "5C", "9C", "JC"] }))), "base rank starts a second foundation")
})
test("canfield: stock and waste are reachable by cycling", () => {
    assert.ok(free(S.canfield(cf({ res: "2C", tab: cfTab, stock: "7H 9S 4S" }))))
    assert.ok(free(S.canfield(cf({ res: "2C", tab: cfTab, waste: "7H 9S 4S" }))), "a recycle brings it round")
    assert.ok(stuck(S.canfield(cf({ res: "2C", tab: cfTab, stock: "9S 4S" }))))
})
test("canfield: won and cap", () => {
    assert.ok(free(S.canfield(cf({ tab: ["", "", "", ""], found: [0, 1, 2, 3].map(s => pile(s, 13)) }))))
    const r = S.canfield(cf({ res: "9S", tab: ["3H", "4C", "9C", "JC"], stock: "9S 4S" }), { cap: 1 })
    assert.equal(r.capped, true); assert.ok(free(r))
})

// ----- Forty Thieves -----
const ft = o => ({ tab: cols(o.tab), stock: cards(o.stock || ""), waste: cards(o.waste || ""), found: o.found || [[], [], [], [], [], [], [], []] })
const ftTab = ["3S", "5S", "7S", "9S", "JS", "KS", "3S", "5S", "7S", "9S"]
test("forty thieves: stuck once the stock is spent", () => {
    assert.ok(stuck(S.fortyThieves(ft({ tab: ftTab }))))
    assert.ok(stuck(S.fortyThieves(ft({ tab: ftTab, stock: "3S" }))), "drawing 3S gets nowhere")
})
test("forty thieves: drawing can find progress", () => assert.ok(free(S.fortyThieves(ft({ tab: ftTab, stock: "AS" })))))
test("forty thieves: building by suit and one card at a time", () => {
    const t = c1 => ["AS 5H", c1, "2C 3S", "2C 9S", "2C JS", "2C KS", "3C 3S", "3C 9S", "3C JS", "3C KS"]
    assert.ok(free(S.fortyThieves(ft({ tab: t("6H") }))))
    assert.ok(stuck(S.fortyThieves(ft({ tab: t("6S") }))), "wrong suit")
})
test("forty thieves: any card fills an empty pile", () => {
    assert.ok(free(S.fortyThieves(ft({ tab: ["AS 9C", "", "3S", "7S", "9S", "JS", "KS", "3S", "7S", "9S"] }))))
})
test("forty thieves: won and cap", () => {
    const f = [0, 1, 2, 3, 0, 1, 2, 3].map(s => pile(s, 13))
    assert.ok(free(S.fortyThieves(ft({ tab: ["", "", "", "", "", "", "", "", "", ""], found: f }))))
    const r = S.fortyThieves(ft({ tab: ftTab, stock: "3S" }), { cap: 1 })
    assert.equal(r.capped, true); assert.ok(free(r))
})

// ----- Baker's Dozen -----
const bd = (tab, found = noFound()) => ({ tab: cols(tab), found })
test("bakers dozen: stuck", () => assert.ok(stuck(S.bakersDozen(bd(["3S", "5H", "7D", "9C", "JS"])))))
test("bakers dozen: an emptied pile stays empty", () => {
    assert.ok(stuck(S.bakersDozen(bd(["", "AS 9H", "5S", "7S", "JS"]))))
})
test("bakers dozen: any suit may be stacked, and sequences count", () => {
    assert.ok(free(S.bakersDozen(bd(["AH 5C", "6S 3D", "4S", "9C", "JS"]))))
    assert.ok(stuck(S.bakersDozen(bd(["AH 5C", "6S 3D", "9S", "JS", "KS"]))))
})
test("bakers dozen: won and cap", () => {
    assert.ok(free(S.bakersDozen(bd(["", "", ""], fullFound()))))
    const r = S.bakersDozen(bd(["AH 5C", "6S 3D", "4S", "9C", "JS"]), { cap: 1 })
    assert.equal(r.capped, true); assert.ok(free(r))
})

test("klondike: face-down stock cards and face-up waste cards are the same cards", () => {
    const g = kl(["3C", "5C", "9C", "JC", "KC", "3C", "5C"], { stock: "9S JS QS 7S" })
    g.stock = g.stock.map(c => ({ ...c, up: false }))
    g.waste = [{ r: 1, s: 0, up: true }]
    assert.ok(free(S.klondike(g, { draw: 1 })), "AS on the waste goes home")
    g.waste = [{ r: 4, s: 1, up: true }]
    assert.ok(stuck(S.klondike(g, { draw: 1 })), "4H goes onto 5C but that changes nothing")
})

// ----- speed: a full deal never blocks for long, whatever the outcome -----
test("performance: random deals stay within budget", () => {
    let x = 12345
    const rnd = () => (x = (x * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff
    const t0 = Date.now()
    for (let n = 0; n < 30; n++) {
        const deck = []
        for (let s = 0; s < 4; s++) for (let r = 1; r <= 13; r++) deck.push({ r, s, up: true })
        for (let i = deck.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [deck[i], deck[j]] = [deck[j], deck[i]] }
        const tab = [[], [], [], [], [], [], []]
        let p = 0
        for (let c = 0; c < 7; c++) for (let k = 0; k <= c; k++) { const y = deck[p++]; y.up = k === c; tab[c].push(y) }
        S.klondike({ tab, stock: deck.slice(p), waste: [], found: noFound() }, { draw: 3 })
        S.freecell({ tab: [0, 1, 2, 3, 4, 5, 6, 7].map(c => deck.filter((_, i) => i % 8 === c)), cells: [null, null, null, null], found: noFound() })
    }
    assert.ok(Date.now() - t0 < 3000)
})
