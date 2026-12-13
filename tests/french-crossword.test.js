const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const X = load("Crossword")
const Clues = load("CrosswordCluesFr")
const Bank = load("CrosswordBankFr")
const dict = X.buildDict(Clues.DATA)
const bank = JSON.parse(Bank.DATA)

test("French clue list: plain a-z answers, French clues, everyday words first", () => {
    assert.ok(dict.words.length > 15000)
    for (const w of dict.words) assert.match(w, /^[A-Z]{3,13}$/)
    assert.ok(dict.words.indexOf("MAISON") >= 0 && dict.words.indexOf("MAISON") < 5000 || dict.words.indexOf("AMOUR") >= 0)
    for (const w of dict.words.slice(0, 2000)) {
        const c = dict.clue[w]
        assert.ok(c.length >= 12 && c.length <= 70, w + ": " + c)
        assert.ok(!c.toLowerCase().includes(w.toLowerCase().slice(0, 5)) || w.length < 6, w + ": " + c)
    }
})

test("French bank has grids of every size, filled with words that have clues", () => {
    for (const size of X.SIZE_ORDER) {
        const n = X.SIZES[size].n
        assert.ok(bank[size].length >= 1, size)
        for (const e of bank[size]) {
            assert.equal(e.s.length, n * n)
            const g = X.prepare(X.fromBank(e, size))
            assert.ok(g.slots.length > 0)
            assert.equal(e.c.length, g.slots.length)
            assert.ok(e.c.every((c) => typeof c === "string" && c.length > 3))
            for (const sl of g.slots) assert.ok(dict.clue[sl.answer], sl.answer)
        }
    }
})
