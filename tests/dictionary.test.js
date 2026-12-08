const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const D = load("DictLib")

test("normalize keeps letters, apostrophes and hyphens, trims the edges", () => {
    assert.equal(D.normalize("  Hello,"), "hello")
    assert.equal(D.normalize("“well-known”"), "well-known")
    assert.equal(D.normalize("don’t"), "don't")
    assert.equal(D.normalize("123"), "")
})

test("shardOf uses the first two letters and marks the rest with _", () => {
    assert.equal(D.shardOf("house"), "ho")
    assert.equal(D.shardOf("a"), "a_")
    assert.equal(D.shardOf("ice cream"), "ic")
    assert.equal(D.shardOf("x-ray"), "x_")
})

test("candidates cover plurals, -ed, -ing, -er and -est", () => {
    assert.ok(D.candidates("boxes").includes("box"))
    assert.ok(D.candidates("cities").includes("city"))
    assert.ok(D.candidates("walked").includes("walk"))
    assert.ok(D.candidates("liked").includes("like"))
    assert.ok(D.candidates("stopped").includes("stop"))
    assert.ok(D.candidates("running").includes("run"))
    assert.ok(D.candidates("making").includes("make"))
    assert.ok(D.candidates("bigger").includes("big"))
    assert.ok(D.candidates("happiest").includes("happy"))
    assert.equal(D.candidates("cats")[0], "cats")
    assert.deepEqual(D.candidates("is"), ["is"])
})

test("candidates do not repeat and always start with the word itself", () => {
    const c = D.candidates("stopped")
    assert.equal(c[0], "stopped")
    assert.equal(new Set(c).size, c.length)
})

const table = {
    box: [["n", "a rectangular container", ["a box of tools"]]],
    run: [["v", "move fast on foot", []], ["n", "an act of running", []]],
    city: [["n", "a large town", []]],
    ran: "run",
}
const get = (w) => table[w]

test("lookup finds the headword, the base of an inflection and redirects", () => {
    assert.equal(D.lookup("box", get).word, "box")
    assert.equal(D.lookup("boxes", get).word, "box")
    assert.equal(D.lookup("running", get).word, "run")
    assert.equal(D.lookup("ran", get).word, "run")
    assert.equal(D.lookup("ran", get).via, "ran")
    assert.equal(D.lookup("cities", get).senses[0][1], "a large town")
    assert.equal(D.lookup("zyxw", get), null)
    assert.equal(D.lookup("", get), null)
})

test("shardsFor lists the shard files a lookup needs", () => {
    const s = D.shardsFor("boxes")
    assert.ok(s.includes("bo"))
    assert.deepEqual(s, ["bo"])
})

test("sense paging, headline and flashcard text", () => {
    const senses = [["n", "d1", []], ["v", "d2", ["ex"]], ["adj", "d3", []]]
    assert.equal(D.pageCount(senses, 2), 2)
    const p1 = D.sensePage(senses, 1, 2)
    assert.deepEqual(p1.map((s) => s.n), [3])
    assert.equal(p1[0].pos, "adjective")
    assert.equal(D.sensePage(senses, 0, 2)[1].ex, "ex")
    assert.equal(D.headline(senses), "noun: d1")
    assert.equal(D.headline([]), "")
    const long = "word ".repeat(80)
    assert.ok(D.flashBack([["n", long, []]]).length <= 160)
})

test("wordAt finds the word under a character index", () => {
    const t = "The quick, brown fox isn't here."
    assert.equal(D.wordAt(t, 5), "quick")
    assert.equal(D.wordAt(t, 11), "brown")
    assert.equal(D.wordAt(t, 9), "quick")      // on the comma after quick: the word before it
    assert.equal(D.wordAt(t, 18), "fox")
    assert.equal(D.wordAt(t, 22), "isn't")
    assert.equal(D.wordAt("", 0), "")
})
