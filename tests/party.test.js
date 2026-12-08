const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const P = load("PartyGames")

// A fixed sequence of "random" numbers, so the deal is predictable.
function seq(values) {
    let i = 0
    return () => values[i++ % values.length]
}

test("shuffle keeps every item and does not change the input", () => {
    const a = [1, 2, 3, 4, 5, 6]
    const out = P.shuffle(a, seq([0.9, 0.1, 0.5]))
    assert.deepEqual(a, [1, 2, 3, 4, 5, 6])
    assert.deepEqual([...out].sort((x, y) => x - y), a)
})

test("role counts: one shadow for 3-4 players, two for 5-8, three for 9+, a seer from 5 players", () => {
    assert.deepEqual(P.roleCounts(3), { shadows: 1, seer: 0, crew: 2 })
    assert.deepEqual(P.roleCounts(4), { shadows: 1, seer: 0, crew: 3 })
    assert.deepEqual(P.roleCounts(5), { shadows: 2, seer: 1, crew: 2 })
    assert.deepEqual(P.roleCounts(8), { shadows: 2, seer: 1, crew: 5 })
    assert.deepEqual(P.roleCounts(10), { shadows: 3, seer: 1, crew: 6 })
})

test("dealRoles gives one role per player with the right number of each", () => {
    for (let n = 3; n <= 12; n++) {
        const roles = P.dealRoles(n, Math.random)
        assert.equal(roles.length, n)
        const c = P.roleCounts(n)
        assert.equal(roles.filter((r) => r === "shadow").length, c.shadows, "shadows at " + n)
        assert.equal(roles.filter((r) => r === "seer").length, c.seer, "seer at " + n)
        assert.equal(roles.filter((r) => r === "crew").length, c.crew, "crew at " + n)
    }
})

test("every role has a title and a secret text for its card", () => {
    for (const k of ["crew", "shadow", "seer"]) {
        assert.ok(P.ROLES[k].title.length > 0)
        assert.ok(P.ROLES[k].text.length > 20)
    }
})

test("find the spy: at least 60 distinct places and a valid spy seat", () => {
    assert.ok(P.PLACES.length >= 60)
    assert.equal(new Set(P.PLACES).size, P.PLACES.length)
    for (let n = 3; n <= 10; n++) {
        const d = P.dealSpy(n, P.PLACES, Math.random)
        assert.ok(P.PLACES.includes(d.place))
        assert.ok(d.spy >= 0 && d.spy < n)
    }
})

test("find the spy: a fixed rng picks the expected seat and place", () => {
    const d = P.dealSpy(4, ["A", "B", "C", "D"], seq([0.99, 0.0]))
    assert.equal(d.place, "D")
    assert.equal(d.spy, 0)
})

test("word list: 25 or more distinct single words", () => {
    assert.ok(P.WORDS.length >= 100)
    assert.equal(new Set(P.WORDS).size, P.WORDS.length)
    for (const w of P.WORDS) assert.match(w, /^[a-z]+$/)
})

test("word grid deal: 25 words, key 9 / 8 / 7 neutral / 1 shadow, first team has 9", () => {
    const g = P.dealGrid(P.WORDS, Math.random)
    assert.equal(g.cells.length, 25)
    assert.equal(new Set(g.cells.map((c) => c.word)).size, 25)
    const count = (t) => g.cells.filter((c) => c.team === t).length
    assert.equal(count(g.first), 9)
    assert.equal(count(g.first === 1 ? 2 : 1), 8)
    assert.equal(count(0), 7)
    assert.equal(count(3), 1)
    assert.equal(g.turn, g.first)
    assert.equal(g.over, false)
})

// A hand-made grid so each rule can be checked exactly.
function miniGrid() {
    const teams = [1, 1, 2, 2, 0, 0, 3]
    return {
        cells: teams.map((t, i) => ({ word: "w" + i, team: t })),
        first: 1, turn: 1, revealed: [], over: false, winner: 0, msg: ""
    }
}

test("guessing your own word keeps the turn and reports it", () => {
    const s = P.guess(miniGrid(), 0)
    assert.equal(s.turn, 1)
    assert.equal(s.over, false)
    assert.deepEqual(s.revealed, [0])
})

test("guessing a neutral or other team word passes the turn", () => {
    const s = P.guess(miniGrid(), 4)
    assert.equal(s.turn, 2)
    const s2 = P.guess(miniGrid(), 2)
    assert.equal(s2.turn, 2)
})

test("touching the shadow word loses for the guessing team", () => {
    const s = P.guess(miniGrid(), 6)
    assert.equal(s.over, true)
    assert.equal(s.winner, 2)
})

test("finding every word of your team wins", () => {
    let s = miniGrid()
    s = P.guess(s, 0)
    s = P.guess(s, 1)
    assert.equal(s.over, true)
    assert.equal(s.winner, 1)
})

test("the other team wins when the last of its words is revealed by a mistake", () => {
    // Team 2 has two words, both revealed by Red's wrong guesses (team 2 words count as theirs).
    let s = miniGrid()
    s = P.guess(s, 4)         // neutral: now Blue's turn
    s = P.guess(s, 2)         // Blue finds one
    s = P.endTurn(s)          // Blue passes: Red's turn
    s = P.guess(s, 3)         // Red touches Blue's second word: Blue has none left
    assert.equal(s.over, true)
    assert.equal(s.winner, 2)
})

test("revealing a word twice changes nothing; ending a finished game changes nothing", () => {
    const s = P.guess(miniGrid(), 0)
    assert.equal(P.guess(s, 0), s)
    const done = P.guess(miniGrid(), 6)
    assert.equal(P.guess(done, 1), done)
    assert.equal(P.endTurn(done), done)
})

test("wordsLeft counts hidden words for a team", () => {
    const s = miniGrid()
    assert.equal(P.wordsLeft(s, 1), 2)
    assert.equal(P.wordsLeft(P.guess(s, 0), 1), 1)
})

test("truth or dare: prompts are plain text and enough of them", () => {
    assert.ok(P.TRUTHS.length >= 15)
    assert.ok(P.DARES.length >= 15)
    for (const t of P.TRUTHS.concat(P.DARES)) {
        assert.ok(t.length > 10 && t.length < 200)
        assert.ok(!/[<>]/.test(t))
    }
})

test("drawPrompt never repeats until every prompt of that kind is used", () => {
    let used = []
    const seen = new Set()
    for (let i = 0; i < P.TRUTHS.length; i++) {
        const d = P.drawPrompt("truth", used, Math.random)
        assert.ok(!seen.has(d.text), "repeat at " + i)
        seen.add(d.text)
        used = d.used
    }
    assert.equal(seen.size, P.TRUTHS.length)
    // The next draw starts a fresh round.
    const again = P.drawPrompt("truth", used, Math.random)
    assert.equal(again.used.length, 1)
})

test("drawPrompt picks dares from the dare list", () => {
    const d = P.drawPrompt("dare", [], seq([0.5]))
    assert.ok(P.DARES.includes(d.text))
})
