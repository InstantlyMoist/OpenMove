const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const DT = load("DrawTogetherLib")

test("guesses ignore case, spaces and punctuation", () => {
    assert.equal(DT.matches("Light House!", "lighthouse"), false)
    assert.equal(DT.matches("  Lighthouse. ", "lighthouse"), true)
    assert.equal(DT.matches("CAT", "cat"), true)
    assert.equal(DT.matches("", "cat"), false)
    assert.equal(DT.matches("   ", "cat"), false)
})

test("blanks show one underscore per letter", () => {
    assert.equal(DT.blanks("cat"), "_ _ _")
    assert.equal(DT.blanks("ice cream"), "_ _ _ / _ _ _ _ _")
})

test("a correct guess is worth more the sooner it comes", () => {
    assert.equal(DT.guessPoints(60), 70)
    assert.equal(DT.guessPoints(0), 10)
    assert.equal(DT.guessPoints(-5), 10)
    assert.equal(DT.guessPoints(999), 70)
    assert.ok(DT.guessPoints(30) > DT.guessPoints(10))
    assert.equal(DT.DRAWER_POINTS, 5)
})

test("random words come from the level and avoid words already used", () => {
    for (let i = 0; i < 50; i++) {
        const w = DT.randomWord("easy", [])
        assert.ok(DT.WORDS.easy.includes(w))
        assert.match(w, /^[a-z]+$/)
    }
    const used = DT.WORDS.easy.slice(0, DT.WORDS.easy.length - 1)
    for (let i = 0; i < 20; i++) assert.equal(DT.randomWord("easy", used), DT.WORDS.easy[DT.WORDS.easy.length - 1])
    // every word used: the list is reused rather than failing
    assert.ok(DT.WORDS.hard.includes(DT.randomWord("hard", DT.WORDS.hard)))
    assert.ok(DT.WORDS.easy.includes(DT.randomWord("nonsense", [])))
})

test("word lists have only plain lowercase words, no duplicates", () => {
    for (const level of ["easy", "hard"]) {
        const list = DT.WORDS[level]
        assert.ok(list.length >= 30)
        for (const w of list) assert.match(w, /^[a-z]+$/)
        assert.equal(new Set(list).size, list.length, level + " has duplicates")
    }
})

test("cleanStroke drops junk from the network and clamps points", () => {
    assert.equal(DT.cleanStroke(null), null)
    assert.equal(DT.cleanStroke({ id: "a" }), null)
    assert.equal(DT.cleanStroke({ id: "a", pts: [["x", 1]] }), null)
    const s = DT.cleanStroke({ id: "a1", by: "p2", col: "#1f5fbf", pts: [[-0.5, 2], [0.25, 0.5], "bad"] })
    assert.deepEqual(s.pts, [[0, 1], [0.25, 0.5]])
    assert.equal(s.by, "p2")
    assert.equal(s.col, "#1f5fbf")
})

test("adding a stroke twice keeps one copy (the sender hears its own stroke back)", () => {
    const st = { id: "p1-1", by: "p1", col: "#000000", pts: [[0.1, 0.1], [0.2, 0.2]] }
    let list = DT.addStroke([], st)
    list = DT.addStroke(list, st)
    assert.equal(list.length, 1)
    assert.equal(DT.addStroke(list, { id: "bad" }).length, 1)
})

test("undo and wipe only remove a player's own strokes", () => {
    let list = []
    list = DT.applyShared(list, { t: "stroke", s: { id: "a-1", by: "a", pts: [[0, 0]] } }, "a")
    list = DT.applyShared(list, { t: "stroke", s: { id: "b-1", by: "b", pts: [[0, 0]] } }, "b")
    assert.equal(list.length, 2)
    // b tries to undo a's stroke: refused
    assert.equal(DT.applyShared(list, { t: "undo", id: "a-1" }, "b").length, 2)
    // b undoes its own
    list = DT.applyShared(list, { t: "undo", id: "b-1" }, "b")
    assert.deepEqual(list.map((s) => s.id), ["a-1"])
    // a clears its own strokes; b cannot clear a's
    assert.equal(DT.applyShared(list, { t: "wipe", by: "a" }, "b").length, 1)
    assert.equal(DT.applyShared(list, { t: "wipe", by: "a" }, "a").length, 0)
    // a stroke claimed for someone else is refused
    assert.equal(DT.applyShared([], { t: "stroke", s: { id: "x", by: "a", pts: [[0, 0]] } }, "b").length, 0)
    // the host relays anything
    assert.equal(DT.applyShared(list, { t: "wipe", by: "a" }, "host").length, 0)
    // unknown messages change nothing
    assert.equal(DT.applyShared(list, { t: "other" }, "a"), list)
})

test("telephone: every chain gets exactly one player per step, with no repeats", () => {
    for (let n = 2; n <= 7; n++) {
        for (let step = 0; step < n; step++) {
            const seen = new Set()
            for (let p = 0; p < n; p++) seen.add(DT.chainFor(p, step, n))
            assert.equal(seen.size, n, "n=" + n + " step=" + step)
        }
        // each chain visits every player exactly once over the game
        for (let c = 0; c < n; c++) {
            const visitors = new Set()
            for (let step = 0; step < n; step++) {
                for (let p = 0; p < n; p++) if (DT.chainFor(p, step, n) === c) visitors.add(p)
            }
            assert.equal(visitors.size, n)
        }
        // the player at step s gets the chain the left neighbour worked on at step s-1
        for (let p = 0; p < n; p++) {
            for (let step = 1; step < n; step++) {
                assert.equal(DT.chainFor(p, step, n), DT.chainFor((p - 1 + n) % n, step - 1, n))
            }
        }
    }
})

test("telephone: writing and drawing alternate", () => {
    assert.equal(DT.kindAt(0), "text")
    assert.equal(DT.kindAt(1), "draw")
    assert.equal(DT.kindAt(2), "text")
    assert.equal(DT.kindAt(3), "draw")
})

test("telephone reveal goes chain by chain, entry by entry", () => {
    const chains = [
        { owner: "Ann", e: [{ kind: "text", text: "a" }, { kind: "draw", strokes: [] }] },
        { owner: "Ben", e: [{ kind: "text", text: "b" }, undefined] }
    ]
    const pages = DT.revealPages(chains)
    assert.equal(pages.length, 3)
    assert.deepEqual(pages.map((p) => [p.chain, p.step, p.owner]), [[0, 0, "Ann"], [0, 1, "Ann"], [1, 0, "Ben"]])
    assert.deepEqual(DT.revealPages([]), [])
})

test("missing lists the players who have not sent their part", () => {
    assert.deepEqual(DT.missing(["a", "b", "c"], { a: true, c: true }), ["b"])
    assert.deepEqual(DT.missing(["a"], {}), ["a"])
})

test("inbox keeps the newest notes first, capped", () => {
    let inbox = []
    for (let i = 0; i < 25; i++) inbox = DT.inboxAdd(inbox, { n: i }, 20)
    assert.equal(inbox.length, 20)
    assert.equal(inbox[0].n, 24)
    assert.equal(inbox[19].n, 5)
    assert.equal(DT.inboxAdd(undefined, { n: 1 }).length, 1)
})

test("page counts never drop below one page", () => {
    assert.equal(DT.pageCount(0, 4), 1)
    assert.equal(DT.pageCount(4, 4), 1)
    assert.equal(DT.pageCount(5, 4), 2)
    assert.equal(DT.pageCount(5, 0), 5)
})
