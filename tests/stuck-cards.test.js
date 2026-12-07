const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const TP = load("TriPeaks"), GF = load("GolfSolitaire"), PY = load("Pyramid"), AC = load("Accordion"), CK = load("ClockSolitaire")

const card = (r, s = 0) => ({ r, s })

// ---------- TriPeaks ----------
const geo = TP.layout()
const tpTab = (put) => { const t = new Array(28).fill(null); for (const k in put) t[k] = card(put[k]); return t }

test("TriPeaks: stock empty and no card within one rank is stuck", () => {
    assert.equal(TP.status(tpTab({ 27: 5 }), geo, [], [card(9)]), "stuck")
})
test("TriPeaks: one playable card means not stuck", () => {
    assert.equal(TP.status(tpTab({ 27: 5, 26: 4 }), geo, [], [card(9), card(5)]), "play")
    assert.equal(TP.status(tpTab({ 27: 5 }), geo, [], [card(6)]), "play")
})
test("TriPeaks: a non-empty stock is never stuck", () => {
    assert.equal(TP.status(tpTab({ 27: 5 }), geo, [card(1)], [card(9)]), "play")
})
test("TriPeaks: cleared board is won, not stuck", () => {
    assert.equal(TP.status(tpTab({}), geo, [], [card(9)]), "won")
    assert.equal(TP.status(tpTab({}), geo, [card(2)], [card(9)]), "won")
})
test("TriPeaks: Ace and King touch, and a covered card does not count", () => {
    assert.ok(TP.adjacent(1, 13) && TP.adjacent(13, 1) && !TP.adjacent(1, 12))
    assert.equal(TP.status(tpTab({ 27: 1 }), geo, [], [card(13)]), "play")
    // card 0 (rank 6) is covered by cards 3 and 4; the free card 3 (rank 2) is not within one of a 7
    assert.equal(TP.status(tpTab({ 0: 6, 3: 2 }), geo, [], [card(7)]), "stuck")
    assert.equal(TP.status(tpTab({ 0: 6, 3: 6 }), geo, [], [card(7)]), "play")
})

// ---------- Golf ----------
const col = (...rs) => rs.map(r => card(r))
test("Golf: no column ends within one rank, stock empty: stuck", () => {
    assert.equal(GF.status([col(5), col(9), col(2), [], [], [], []], [], [card(13)]), "stuck")
})
test("Golf: Ace and King do not wrap", () => {
    assert.equal(GF.status([col(1), [], [], [], [], [], []], [], [card(13)]), "stuck")
    assert.equal(GF.status([col(12), [], [], [], [], [], []], [], [card(13)]), "play")
})
test("Golf: only the bottom card of a column counts", () => {
    assert.equal(GF.status([col(8, 3), [], [], [], [], [], []], [], [card(8)]), "stuck")
    assert.equal(GF.status([col(3, 8), [], [], [], [], [], []], [], [card(8)]), "stuck")
    assert.equal(GF.status([col(3, 9), [], [], [], [], [], []], [], [card(8)]), "play")
})
test("Golf: stock left means not stuck; empty board is won", () => {
    assert.equal(GF.status([col(5), [], [], [], [], [], []], [card(1)], [card(13)]), "play")
    assert.equal(GF.status([[], [], [], [], [], [], []], [], [card(13)]), "won")
})

// ---------- Pyramid ----------
const pyr = (put) => { const p = new Array(28).fill(null); for (const k in put) p[k] = card(put[k]); return p }
test("Pyramid: no pair to 13 anywhere, stock spent and no redeal: stuck", () => {
    assert.equal(PY.status(pyr({ 21: 5, 22: 6 }), [], [card(2)], 2), "stuck")
})
test("Pyramid: a free pair adding to 13 is a move", () => {
    assert.equal(PY.status(pyr({ 21: 5, 22: 8 }), [], [card(2)], 2), "play")
})
test("Pyramid: a king is removable alone, also when it is the waste top", () => {
    assert.equal(PY.status(pyr({ 21: 13, 22: 2 }), [], [], 2), "play")
    assert.equal(PY.status(pyr({ 21: 5 }), [], [card(13)], 2), "play")
})
test("Pyramid: pair with the waste top card", () => {
    assert.equal(PY.status(pyr({ 21: 5 }), [], [card(8)], 2), "play")
    assert.equal(PY.status(pyr({ 21: 5 }), [], [card(7)], 2), "stuck")
})
test("Pyramid: a covered card cannot pair", () => {
    // card 0 (5) is covered by 1 (4) and 2 (3), which are free; 8 + 5 = 13 but 5 is covered
    assert.equal(PY.status(pyr({ 0: 5, 1: 4, 2: 3 }), [], [card(8)], 2), "stuck")
    assert.equal(PY.status(pyr({ 0: 5, 1: 4, 2: 3 }), [card(9)], [], 2), "play")   // 9 + 4
})
test("Pyramid: redeals bring buried waste cards back, until the passes are used", () => {
    const p = pyr({ 21: 4 })
    const waste = [card(9), card(2)]            // top is the 2, the 9 is buried
    assert.equal(PY.status(p, [], waste, 0), "play")
    assert.equal(PY.status(p, [], waste, 1), "play")
    assert.equal(PY.status(p, [], waste, 2), "stuck")
})
test("Pyramid: cleared pyramid is won", () => {
    assert.equal(PY.status(pyr({}), [], [card(2)], 2), "won")
})

// ---------- Accordion ----------
const pile = (r, s) => [card(r, s)]
test("Accordion: all dealt and nothing matches one or three places left: stuck", () => {
    const piles = [pile(1, 0), pile(2, 1), pile(3, 2), pile(4, 3)]
    assert.equal(AC.status(piles, 52), "stuck")
})
test("Accordion: the third pile to the left matches: not stuck", () => {
    const piles = [pile(1, 0), pile(2, 1), pile(3, 2), pile(4, 0)]
    assert.ok(AC.canMove(piles, 3, 0))
    assert.equal(AC.status(piles, 52), "play")
})
test("Accordion: the neighbour two places left does not count", () => {
    const piles = [pile(1, 0), pile(2, 1), pile(3, 0)]
    assert.ok(!AC.canMove(piles, 2, 0))
    assert.equal(AC.status(piles, 52), "stuck")
    assert.ok(AC.canMove([pile(1, 0), pile(1, 1)], 1, 0))
})
test("Accordion: cards left to deal is never stuck; one pile is won", () => {
    assert.equal(AC.status([pile(1, 0), pile(2, 1)], 51), "play")
    assert.equal(AC.status([[card(1, 0), card(2, 1)]], 52), "won")
})

// ---------- Clock ----------
function rng(seed) { return () => { seed = (seed * 1664525 + 1013904223) % 4294967296; return seed / 4294967296 } }
function deck(rand) {
    const d = []; for (let r = 1; r <= 13; r++) for (let s = 0; s < 4; s++) d.push(card(r, s))
    for (let i = d.length - 1; i > 0; i--) { const j = Math.floor(rand() * (i + 1)); [d[i], d[j]] = [d[j], d[i]] }
    return d
}
test("Clock: the game ends exactly when the 4th king turns up", () => {
    const rand = rng(7)
    let won = 0, lost = 0
    for (let n = 0; n < 500; n++) {
        let g = CK.newGame(deck(rand))
        assert.equal(CK.evaluate(g), "play")
        while (g.status === "play") {
            g = CK.turn(g)
            assert.equal(CK.evaluate(g), g.status)
            if (g.status === "play") assert.ok(g.piles[12].up.length < 4)
        }
        if (g.status === "lost") { lost++; assert.equal(g.piles[12].up.length, 4); assert.ok(g.turned < 52) }
        else { won++; assert.equal(g.turned, 52) }
    }
    assert.ok(lost > 0)
})
test("Clock: crafted states", () => {
    const empty = () => Array.from({ length: 13 }, () => ({ down: [], up: [] }))
    const p = empty(); p[12].up = [card(13, 0), card(13, 1), card(13, 2), card(13, 3)]
    assert.equal(CK.evaluate({ piles: p, cur: 13, turned: 20 }), "lost")
    const q = empty(); q[4].down = [card(2)]
    assert.equal(CK.evaluate({ piles: q, cur: 5, turned: 20 }), "play")
    assert.equal(CK.evaluate({ piles: p, cur: 13, turned: 52 }), "won")
})
