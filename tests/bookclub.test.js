const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const BC = load("BookClubLib")

test("peersFor keeps only the friends reading this book", () => {
    const peers = [
        { name: "Ann", host: "10.0.0.2", port: 5000, info: "Dracula" },
        { name: "Bo", host: "10.0.0.3", port: 5001, info: "Emma" },
        { name: "", host: "10.0.0.4", port: 5002, info: "Dracula" },
        null,
    ]
    assert.deepEqual(BC.peersFor(peers, "Dracula"), [
        { name: "Ann", host: "10.0.0.2", port: 5000 },
        { name: "Reader", host: "10.0.0.4", port: 5002 },
    ])
    assert.deepEqual(BC.peersFor(peers, ""), [])
    assert.deepEqual(BC.peersFor(undefined, "Dracula"), [])
})

test("followTarget applies a page only for the same title and length", () => {
    const m = BC.pageMessage("Dracula", 12, 300)
    assert.equal(BC.followTarget(m, "Dracula", 300), 12)
    assert.equal(BC.followTarget(m, "Emma", 300), -1)
    assert.equal(BC.followTarget(m, "Dracula", 299), -1)
    assert.equal(BC.followTarget({ type: "chat", text: "hi" }, "Dracula", 300), -1)
    assert.equal(BC.followTarget(null, "Dracula", 300), -1)
    assert.equal(BC.followTarget({ type: "page", title: "Dracula", pg: 300, pages: 300 }, "Dracula", 300), -1)
    assert.equal(BC.followTarget({ type: "page", title: "Dracula", pg: "x", pages: 300 }, "Dracula", 300), -1)
    assert.equal(BC.followTarget({ type: "page", title: "Dracula", pg: 4.7, pages: 300 }, "Dracula", 300), 4)
})

test("findByTitle returns the library entry or null", () => {
    const lib = [{ id: 1, title: "Dracula" }, { id: 2, title: "Emma" }]
    assert.equal(BC.findByTitle(lib, "Emma").id, 2)
    assert.equal(BC.findByTitle(lib, "Ulysses"), null)
    assert.equal(BC.findByTitle(undefined, "Emma"), null)
})
