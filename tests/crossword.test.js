const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const X = load("Crossword")
const WORDS = load("CrosswordClues")
const BANK = load("CrosswordBank")

const dict = X.buildDict(WORDS.DATA)

test("seeded random generator repeats and stays in [0, 1)", () => {
    const a = X.rngFrom(20261208), b = X.rngFrom(20261208)
    for (let i = 0; i < 200; i++) {
        const v = a()
        assert.equal(v, b())
        assert.ok(v >= 0 && v < 1)
    }
    assert.notEqual(X.rngFrom(7)(), X.rngFrom(8)())
})

test("daily seed and key depend on the date and size", () => {
    assert.notEqual(X.dailySeed(2026, 12, 8, "mini"), X.dailySeed(2026, 12, 9, "mini"))
    assert.notEqual(X.dailySeed(2026, 12, 8, "mini"), X.dailySeed(2026, 12, 8, "large"))
    assert.equal(X.dailyKey(2026, 1, 2, "medium"), "daily-medium-2026-01-02")
})

test("word list keeps only clean A-Z answers of 3 to 13 letters, first clue wins", () => {
    const d = X.buildDict("b4d|x\nCAT|Feline animal\ncat|Second clue\nab|Too short\nNO-PE|Hyphen\nDOG|A domesticated animal\n")
    assert.deepEqual(d.words, ["CAT", "DOG"])
    assert.equal(d.clue.CAT, "Feline animal")
    assert.deepEqual(d.byLen[3], [0, 1])
})

test("clue data: at least 8000 words, every clue short and not giving the answer away", () => {
    assert.ok(dict.words.length >= 8000, "only " + dict.words.length + " words")
    let bad = 0
    for (const w of dict.words) {
        const c = dict.clue[w]
        if (!c || c.length < 8 || c.length > 64) bad++
        else if (c.toUpperCase().indexOf(w) >= 0) bad++
    }
    assert.equal(bad, 0)
})

test("validPattern needs runs of 3+ and one connected white area", () => {
    const n = 5, ok = new Array(25).fill(false)
    assert.equal(X.validPattern(n, ok), true)
    const twoRun = ok.slice(); twoRun[2] = true; twoRun[3] = true; twoRun[4] = true; twoRun[7] = true; twoRun[12] = true
    assert.equal(X.validPattern(n, twoRun), false)           // row 0 has a run of 2
    const split = new Array(25).fill(false)
    for (let r = 0; r < 5; r++) { split[r * 5 + 2] = true }  // two halves with no link
    assert.equal(X.validPattern(n, split), false)
})

test("generated patterns are symmetric, valid, and within the 3-letter limit", () => {
    for (const size of X.SIZE_ORDER) {
        const cfg = X.SIZES[size]
        for (let seed = 1; seed <= 3; seed++) {
            const b = X.makePattern(cfg.n, cfg.minBlack, cfg.maxBlack, X.rngFrom(seed * 97), cfg.maxThree)
            if (!b) continue
            const N = cfg.n * cfg.n
            for (let i = 0; i < N; i++) assert.equal(b[i], b[N - 1 - i], "symmetry")
            assert.equal(X.validPattern(cfg.n, b), true)
            const blacks = b.filter(Boolean).length
            assert.ok(blacks >= cfg.minBlack && blacks <= cfg.maxBlack)
        }
    }
})

test("mini grids filled from the word list: every word is a clued word and no word repeats", () => {
    let filled = 0
    for (let seed = 1; seed <= 12; seed++) {
        const cfg = X.SIZES.mini
        const rng = X.rngFrom(seed * 13)
        const b = X.makePattern(cfg.n, cfg.minBlack, cfg.maxBlack, rng, cfg.maxThree)
        const grid = b && X.fillGrid(cfg.n, b, dict, rng, 5000)
        if (!grid) continue
        filled++
        const slots = X.slotsOf(cfg.n, b)
        const seen = new Set()
        for (const sl of slots) {
            const w = sl.cells.map(i => grid[i]).join("")
            assert.ok(w.length >= 3 && /^[A-Z]+$/.test(w), "bad word " + w)
            assert.ok(dict.clue[w], "word without a clue: " + w)
            assert.ok(!seen.has(w), "repeated word " + w)
            seen.add(w)
        }
        for (let i = 0; i < cfg.n * cfg.n; i++) assert.equal(grid[i] === "#", !!b[i])
    }
    assert.ok(filled >= 3, "only " + filled + " mini grids filled")
})

test("numbering follows the usual rule and clue order is across then down", () => {
    const puz = { w: 3, h: 3, solution: "CATARETEN", title: "", author: "", clueText: {} }
    const g = X.prepare(puz)
    assert.deepEqual(Array.from(g.numOf), [1, 2, 3, 4, 0, 0, 5, 0, 0])
    assert.deepEqual(g.slots.map(s => s.num + s.dir), ["1A", "1D", "2D", "3D", "4A", "5A"])
    assert.deepEqual(g.slots.map(s => s.answer), ["CAT", "CAT", "ARE", "TEN", "ARE", "TEN"])
})

test("fromBank gives each slot its clue, in slot order", () => {
    const entry = { s: "CATARETEN", c: ["one", "two", "three", "four", "five", "six"] }
    const puz = X.fromBank(entry, "Tiny")
    const g = X.prepare(puz)
    assert.equal(puz.title, "Tiny")
    assert.deepEqual(g.slots.map(s => s.clue), ["one", "two", "three", "four", "five", "six"])
})

test("bank data: every grid is valid and has one clue per word", () => {
    const bank = JSON.parse(BANK.DATA)
    for (const size of X.SIZE_ORDER) {
        const list = bank[size] || []
        for (const entry of list) {
            const n = X.SIZES[size].n
            assert.equal(entry.s.length, n * n)
            const puz = X.fromBank(entry, "t")
            const g = X.prepare(puz)
            assert.equal(entry.c.length, g.slots.length)
            g.slots.forEach(sl => assert.ok(sl.clue && sl.clue.length > 0 && dict.clue[sl.answer], "clue for " + sl.answer))
        }
    }
})

test("base64 and UTF-8 helpers decode", () => {
    const text = (bytes) => X.utf8(bytes, 0, bytes.length)
    const bytes = X.base64Bytes("SGVsbG8=\n")
    assert.equal(text(bytes), "Hello")
    assert.equal(text([0xC3, 0xA9, 0x21]), "é!")
    assert.equal(text([0x41, 0xFF, 0x42]), "AÿB")   // invalid byte falls back to Latin-1
})

// Builds the bytes of an Across Lite file for a small grid (no black squares), as the format describes it.
function puzBytes(w, h, solution, title, author, clues) {
    const N = w * h
    const head = new Array(0x34).fill(0)
    "ACROSS&DOWN\0".split("").forEach((c, i) => { head[2 + i] = c.charCodeAt(0) })
    head[0x2C] = w; head[0x2D] = h; head[0x2E] = clues.length & 255; head[0x2F] = clues.length >> 8
    const body = []
    for (const ch of solution) body.push(ch.charCodeAt(0))
    for (let i = 0; i < N; i++) body.push("-".charCodeAt(0))
    const cstr = (s) => [...Buffer.from(s, "utf8")].concat([0])
    for (const s of [title, author, ""]) body.push(...cstr(s))
    for (const c of clues) body.push(...cstr(c))
    body.push(0)
    return head.concat(body)
}

test("reads an Across Lite .puz file", () => {
    const clues = ["Across one", "Down one", "Down two", "Down three", "Across four", "Across five"]
    const bytes = puzBytes(3, 3, "CATARETEN", "Little grid", "Anon", clues)
    const puz = X.parsePuz(bytes)
    assert.equal(puz.title, "Little grid")
    assert.equal(puz.author, "Anon")
    assert.equal(puz.solution, "CATARETEN")
    assert.equal(puz.clueText["1A"], "Across one")
    assert.equal(puz.clueText["3D"], "Down three")
    assert.equal(puz.clueText["5A"], "Across five")
    const g = X.prepare(puz)
    assert.equal(g.slots.length, 6)
})

test("rejects files that are not puzzles, scrambled ones, and clue counts that do not fit", () => {
    const good = puzBytes(3, 3, "CATARETEN", "", "", ["a", "b", "c", "d", "e", "f"])
    const notPuz = good.slice(); notPuz[2] = 0x58
    assert.throws(() => X.parsePuz(notPuz), /Not a .puz file/)
    const scrambled = good.slice(); scrambled[0x32] = 4
    assert.throws(() => X.parsePuz(scrambled), /Scrambled/)
    const short = puzBytes(3, 3, "CATARETEN", "", "", ["a", "b", "c"])
    assert.throws(() => X.parsePuz(short))
})

test("play logic: typing moves along the word, check, reveal and solved", () => {
    const puz = X.fromBank({ s: "CATARETEN", c: ["one", "two", "three", "four", "five", "six"] }, "t")
    const g = X.prepare(puz)
    let entry = X.emptyEntry(g)
    assert.equal(entry, ".........")
    // type C A T into the across word at the top
    entry = X.setChar(entry, 0, "C")
    entry = X.setChar(entry, 1, "A")
    entry = X.setChar(entry, 2, "T")
    assert.equal(entry, "CAT......")
    assert.equal(X.stepInSlot(g, 2, "A", 1), -1)               // end of the word
    const cells = X.scopeCells(g, 1, "A", "word")
    assert.deepEqual(cells, [0, 1, 2])
    const wrong = X.wrongCells(g, "XAT......", [0, 1, 2])
    assert.deepEqual(wrong, [0])
    assert.equal(X.firstEmpty(g, entry, X.slotAt(g, 3, "A")), 3)
    assert.equal(X.isSolved(g, entry), false)
    const r = X.revealCells(g, entry, X.emptyFlags(9), X.scopeCells(g, 0, "D", "puzzle"))
    assert.equal(r.entry, "CATARETEN")
    assert.equal(X.isSolved(g, r.entry), true)
    assert.equal(r.rev, "rrrrrrrrr")
    assert.deepEqual(X.countFilled(g, r.entry), { filled: 9, total: 9 })
})

test("scope helpers pick the square, the word or the whole grid", () => {
    const g = X.prepare(X.fromBank({ s: "CATARETEN", c: ["", "", "", "", "", ""] }, "t"))
    assert.deepEqual(X.scopeCells(g, 4, "D", "letter"), [4])
    assert.deepEqual(X.scopeCells(g, 4, "D", "word"), [1, 4, 7])
    assert.equal(X.scopeCells(g, 4, "A", "puzzle").length, 9)
    assert.equal(X.slotLabel(X.slotAt(g, 4, "D")), "2 Down")
})
