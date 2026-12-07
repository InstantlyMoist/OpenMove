const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const S = load("Stuck"), H = load("CardHints"), TP = load("TriPeaks")

const RANKS = { A: 1, J: 11, Q: 12, K: 13 }
const SUITS = { S: 0, H: 1, D: 2, C: 3 }
function card(t) {
    const up = t[0] !== "-", s = up ? t : t.slice(1), rs = s.slice(0, -1)
    return { r: RANKS[rs] || parseInt(rs), s: SUITS[s[s.length - 1]], up }
}
const cards = str => str.trim() === "" ? [] : str.trim().split(/\s+/).map(card)
const cols = list => list.map(cards)
const id = t => { const c = card(t); return c.s * 13 + c.r - 1 }
const pile = (s, n) => Array.from({ length: n }, (_, i) => ({ r: i + 1, s, up: true }))
const noFound = () => [[], [], [], []]
const name = id => S.cardName(id)

// the moved card is really there, and (for a tableau target) lands on the stated card
function checkTab(tab, h) {
    const col = tab[h.mv.from.c]
    assert.equal(col[h.mv.from.i].s * 13 + col[h.mv.from.i].r - 1, h.mv.card)
    if (h.mv.to.k === "tab") {
        const dst = tab[h.mv.to.c], top = dst[dst.length - 1]
        assert.equal(top ? top.s * 13 + top.r - 1 : -1, h.mv.onto)
    }
}

test("klondike hint: foundation move first", () => {
    const g = { stock: [], waste: [], tab: cols(["AS", "-5D 7H", "3C", "9C", "JC", "KC", "4C"]), found: noFound() }
    const h = S.hint("klondike", g, { draw: 1 })
    assert.equal(h.mv.to.k, "found"); assert.equal(h.mv.card, id("AS"))
    assert.match(h.text, /Move the A.* to the foundation/)
})
test("klondike hint: a move that turns up a card", () => {
    const g = { stock: [], waste: [], tab: cols(["-QD 5H", "6S", "3C", "9C", "JC", "KC", "4C"]), found: noFound() }
    const h = S.hint("klondike", g, { draw: 1 })
    assert.equal(h.mv.card, id("5H")); assert.equal(h.mv.onto, id("6S")); assert.equal(h.mv.flip, true)
    checkTab(g.tab, h)
    assert.match(h.text, /onto the 6♠ and turn up a card/)
})
test("klondike hint: waste card, and drawing when nothing else", () => {
    const g = { stock: cards("9S"), waste: cards("5H"), tab: cols(["-QD 6S", "3C", "9C", "JC", "KC", "4C", "8C"]), found: noFound() }
    const h = S.hint("klondike", g, { draw: 1 })
    assert.equal(h.mv.from.k, "waste"); assert.equal(h.mv.onto, id("6S"))
    const g2 = { stock: cards("AS"), waste: [], tab: cols(["3C", "5C", "9C", "JC", "KC", "3C", "5C"]), found: noFound() }
    const h2 = S.hint("klondike", g2, { draw: 1 })
    assert.ok(h2.mv.draw); assert.match(h2.text, /stock/)
    const stuckG = { stock: [], waste: [], tab: cols(["3S", "5S", "7S", "9S", "JS", "3C", "5C"]), found: noFound() }
    assert.equal(S.hint("klondike", stuckG, { draw: 1 }).mv, null)
})
test("spider hint: completes a run, else flips, else deals", () => {
    const run = "KS QS JS 10S 9S 8S 7S 6S 5S 4S 3S 2S"
    const g = { tab: cols([run, "AS", "3H", "5H", "7H", "9H", "JH", "3C", "5C", "7C"]), stock: [], done: 0 }
    const h = S.hint("spider", g, {})
    assert.equal(h.mv.card, id("AS")); assert.equal(h.mv.to.c, 0)
    const g2 = { tab: cols(["-QD 5H", "6H", "3H", "8C", "JC", "KC", "4D", "9S", "2C", "7C"]), stock: [], done: 0 }
    const h2 = S.hint("spider", g2, {})
    assert.equal(h2.mv.card, id("5H")); assert.equal(h2.mv.flip, true)
    const g3 = { tab: cols(["3S", "5S", "7S", "9S", "JS", "3C", "5C", "7C", "9C", "JC"]), stock: new Array(10).fill({ r: 2, s: 0 }), done: 0 }
    const h3 = S.hint("spider", g3, {})
    assert.ok(h3.mv.deal); assert.match(h3.text, /Deal a new row/)
})
test("freecell hint: foundation first, then a legal tableau move", () => {
    const g = { tab: cols(["5S 4H", "AS", "9C", "JC", "KC", "7D", "3D", "8D"]), cells: [null, null, null, null], found: noFound() }
    const h = S.hint("freecell", g, {})
    assert.equal(h.mv.card, id("AS")); assert.equal(h.mv.to.k, "found")
    const g2 = { tab: cols(["5S 4H", "6D", "9C", "JC", "KC", "7D", "3D", "8D", "10S"].slice(0, 8)), cells: [card("AC"), card("2C"), card("3C"), card("5C")], found: noFound() }
    const h2 = S.hint("freecell", g2, {})
    assert.ok(h2.mv); if (h2.mv.from.k === "tab" && h2.mv.to.k === "tab") checkTab(g2.tab, h2)
})
test("yukon hint: reveal beats a plain move", () => {
    const g = { tab: cols(["-3C 6S", "5H", "7D", "-9C 10D", "JC", "KC", "4D"]), found: noFound() }
    const h = S.hint("yukon", g)
    assert.equal(h.mv.card, id("6S")); assert.equal(h.mv.onto, id("7D")); assert.equal(h.mv.flip, true); checkTab(g.tab, h)
    const h2 = S.hint("yukon", { tab: cols(["3S", "5S", "7S", "9S", "JS", "3C", "5C"]), found: noFound() })
    assert.equal(h2.mv, null); assert.match(h2.text, /No moves left/)
})
test("canfield hint: reserve card goes home", () => {
    const g = { res: cards("7S"), stock: [], waste: [], tab: cols(["3C", "5C", "9C", "JC"]), found: [cards("7S"), [], [], []], base: 7 }
    const g2 = Object.assign({}, g, { res: cards("8S") })
    const h = S.hint("canfield", g2, {})
    assert.equal(h.mv.from.k, "res"); assert.equal(h.mv.to.k, "found"); assert.equal(h.mv.to.f, 0)
    assert.match(h.text, /from the reserve to the foundation/)
})
test("forty thieves hint: legal single-card moves, stock when nothing else", () => {
    const base = ["3S", "5S", "7S", "9S", "JS", "KS", "3S", "5S", "7S", "9S"]
    const g = { tab: cols(base.slice(0, 9).concat(["AH"])), stock: [], waste: [], found: [[], [], [], [], [], [], [], []] }
    const h = S.hint("fortyThieves", g, {})
    assert.equal(h.mv.card, id("AH")); assert.equal(h.mv.to.k, "found")
    const g2 = { tab: cols(base.slice(0, 9).concat(["5S 4S"])), stock: cards("AD"), waste: [], found: [[], [], [], [], [], [], [], []] }
    const h2 = S.hint("fortyThieves", g2, {})
    assert.ok(h2.mv.draw); assert.match(h2.text, /stock/)
})
test("bakers dozen hint: legal move onto a one-higher pile", () => {
    const g = { tab: cols(["AS 4S", "5H", "9C", "JC", "KC", "7D", "9D", "KH", "QS", "JD", "10C", "3S", "KD"]), found: noFound() }
    const h = S.hint("bakersDozen", g)
    assert.ok(h.mv); checkTab(g.tab, h)
    assert.equal(h.mv.card, id("4S")); assert.equal(h.mv.onto, id("5H"))
})
test("klondike hint is fast on a dealt game", () => {
    const deck = () => { const d = []; for (let s = 0; s < 4; s++) for (let r = 1; r <= 13; r++) d.push({ r, s }); for (let i = 51; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [d[i], d[j]] = [d[j], d[i]] } return d }
    for (let n = 0; n < 5; n++) {
        const d = deck(), t = [[], [], [], [], [], [], []]
        for (let c = 0; c < 7; c++) for (let k = 0; k <= c; k++) { const x = d.pop(); x.up = k === c; t[c].push(x) }
        const t0 = Date.now()
        const h = S.hint("klondike", { stock: d, waste: [], tab: t, found: noFound() }, { draw: 1 })
        assert.ok(Date.now() - t0 < 500); assert.ok(h.text.length > 0)
    }
})

// ----- Pyramid -----
const pyr = put => { const p = new Array(28).fill(null); for (const k in put) p[k] = card(put[k]); return p }
test("pyramid hint: king, then a pair that frees the most, then stock", () => {
    // bottom row (21..27) free; KS alone is removable
    let h = H.pyramid(pyr({ 21: "KS", 22: "5C", 23: "9C" }), [], [], 0)
    assert.deepEqual(h.marks, [{ src: "p", i: 21 }]); assert.match(h.text, /K/)
    // 4+9 and 5+8 both possible; 4 and 9 are in row 6 ... pick a pair, both must add to 13 and be free
    h = H.pyramid(pyr({ 21: "4C", 22: "9D", 23: "2C", 24: "3C", 25: "5S", 26: "8H" }), [], [], 0)
    const vals = h.marks.map(m => pyr({ 21: "4C", 22: "9D", 23: "2C", 24: "3C", 25: "5S", 26: "8H" })[m.i].r)
    assert.equal(vals[0] + vals[1], 13)
    // pair with the waste top
    h = H.pyramid(pyr({ 27: "6C" }), [card("2S")], [card("7H")], 0)
    assert.deepEqual(h.marks, [{ src: "p", i: 27 }, { src: "w" }])
    // nothing pairs: draw from the stock; stuck when nothing is left
    h = H.pyramid(pyr({ 27: "6C" }), [card("2S")], [], 0); assert.ok(h.draw)
    h = H.pyramid(pyr({ 27: "6C" }), [], [card("2S")], 2); assert.ok(!h.marks && !h.draw); assert.match(h.text, /^No hint/)
})
test("pyramid hint prefers the pair that uncovers a card", () => {
    // row 5 index 15 sits on 21,22. Remove 21 and 22 (5+8) frees 15; the other pair (6+7: 23,24 under 16) also frees 16.
    // here only 5+8 does: 3+10 (25,26) covers nothing that remains
    const p = pyr({ 15: "AC", 21: "5S", 22: "8D", 25: "3H", 26: "10H" })
    const h = H.pyramid(p, [], [], 0)
    assert.deepEqual(h.marks, [{ src: "p", i: 21 }, { src: "p", i: 22 }])
})

// ----- Golf -----
test("golf hint: plays the card that starts the longest run", () => {
    const col = (...c) => cards(c.join(" "))
    // waste 5. Column 0 ends 6 then 7 then 8 (a run of 4: 6,7,8 .. ), column 1 ends 4 with a 9 behind.
    const cs = [col("9S", "8S", "7S", "6S"), col("9H", "4H"), [], [], [], [], []]
    const h = H.golf(cs, [], [card("5C")])
    assert.equal(h.col, 0); assert.match(h.text, /run of 4/)
    assert.equal(H.golf([[card("9S")], [], [], [], [], [], []], [card("2D")], [card("5C")]).draw, true)
    assert.match(H.golf([[card("9S")], [], [], [], [], [], []], [], [card("5C")]).text, /^No hint/)
})

// ----- TriPeaks -----
const geo = TP.layout()
const tpTab = put => { const t = new Array(28).fill(null); for (const k in put) t[k] = card(put[k]); return t }
test("tripeaks hint: a legal play, longest run, else draw", () => {
    // waste 7: free cards 6 (idx 27) and 8 (idx 26); the 8 then leads to a 9 at idx 25, the 6 to nothing
    const tab = tpTab({ 27: "6D", 26: "8D", 25: "9C" })
    const h = H.tripeaks(tab, geo, [], [card("7S")])
    assert.equal(h.idx, 26); assert.match(h.text, /run of 2/)
    assert.equal(H.tripeaks(tpTab({ 27: "2D" }), geo, [card("4S")], [card("9S")]).draw, true)
    assert.match(H.tripeaks(tpTab({ 27: "2D" }), geo, [], [card("9S")]).text, /^No hint/)
    // an Ace/King touch counts
    assert.equal(H.tripeaks(tpTab({ 27: "KD" }), geo, [], [card("AS")]).idx, 27)
})

// ----- Accordion -----
test("accordion hint: a legal move, else deal, else none", () => {
    const piles = [[card("5H")], [card("9C")], [card("KD")], [card("5S")], [card("2D")]]
    // 4th pile (index 3) 5S matches 5H three to its left
    const h = H.accordion(piles, 5)
    assert.deepEqual([h.from, h.to], [3, 0]); assert.match(h.text, /same rank/)
    const none = [[card("5H")], [card("9C")], [card("KD")]]
    assert.equal(H.accordion(none, 3).deal, true)
    assert.match(H.accordion(none, 52).text, /^No hint/)
})
