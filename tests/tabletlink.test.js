const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const TL = load("TabletLinkLib")

test("file kinds map to folders and back", () => {
    assert.equal(TL.categoryForFile("Tetris.GB").id, "games")
    assert.equal(TL.categoryForFile("song.mp3").id, "music")
    assert.equal(TL.categoryForFile("cover.JPEG").id, "pictures")
    assert.equal(TL.categoryForFile("novel.epub").id, "books")
    assert.equal(TL.categoryForFile("issue1.cbz").id, "comics")
    assert.equal(TL.categoryForFile("notes.docx"), null)
    assert.equal(TL.destRel("games"), "gb/roms")
    assert.equal(TL.destRel("nope"), "received")
    assert.ok(TL.listPatterns(TL.category("games")).includes("*.GBC"))
})

test("safeName strips folders and dots and never returns empty", () => {
    assert.equal(TL.safeName("../../etc/passwd"), "_.._etc_passwd")
    assert.equal(TL.safeName(".hidden.txt"), "hidden.txt")
    assert.equal(TL.safeName("   "), "file")
    assert.equal(TL.safeName(null), "file")
})

test("uniqueName adds a number when the name is taken", () => {
    const taken = new Set(["a.mp3", "a (2).mp3"])
    assert.equal(TL.uniqueName("b.mp3", (n) => taken.has(n)), "b.mp3")
    assert.equal(TL.uniqueName("a.mp3", (n) => taken.has(n)), "a (3).mp3")
    assert.equal(TL.uniqueName("noext", (n) => n === "noext"), "noext (2)")
})

test("sizes and warnings", () => {
    assert.equal(TL.formatSize(500), "500 bytes")
    assert.equal(TL.formatSize(2048), "2 KB")
    assert.equal(TL.formatSize(5 * 1024 * 1024), "5.0 MB")
    assert.equal(TL.sizeWarning(10 * 1024 * 1024), "")
    assert.match(TL.sizeWarning(201 * 1024 * 1024), /big/)
})

test("chunking covers the whole file exactly", () => {
    assert.equal(TL.chunkCount(0), 0)
    assert.equal(TL.chunkCount(1), 1)
    assert.equal(TL.chunkCount(TL.CHUNK), 1)
    assert.equal(TL.chunkCount(TL.CHUNK + 1), 2)
    assert.equal(TL.chunkOffset(3), 3 * TL.CHUNK)
    assert.equal(TL.percent(0, 0), 100)
    assert.equal(TL.percent(50, 200), 25)
    assert.equal(TL.percent(999, 200), 100)
})

test("host routes requests, broadcasts and private messages", () => {
    const peers = ["p1", "p2", "p3"]
    // a client asks the host
    assert.deepEqual(TL.routeAtHost({ to: "host" }, "p1", "host", peers), { local: true, forward: [] })
    // a client broadcasts: the host handles it and the others get it, but not the sender
    assert.deepEqual(TL.routeAtHost({ to: "all" }, "p1", "host", peers), { local: true, forward: ["p2", "p3"] })
    // a private message to another client is only forwarded
    assert.deepEqual(TL.routeAtHost({ to: "p3" }, "p1", "host", peers), { local: false, forward: ["p3"] })
    // unknown or self-addressed targets go nowhere
    assert.deepEqual(TL.routeAtHost({ to: "p9" }, "p1", "host", peers), { local: false, forward: [] })
    assert.deepEqual(TL.routeAtHost({ to: "p1" }, "p1", "host", peers), { local: false, forward: [] })
    assert.equal(TL.forTablet({ to: "p2" }, "p2"), true)
    assert.equal(TL.forTablet({ to: "all" }, "p2"), true)
    assert.equal(TL.forTablet({ to: "p3" }, "p2"), false)
    const e = TL.envelope("p1", "host", "board", { op: "next" })
    assert.deepEqual(e, { v: 1, from: "p1", to: "host", k: "board", p: { op: "next" } })
})

test("new board has the players at zero and the timer stopped", () => {
    const b = TL.newBoard(["Ann", "Ben"], 60, true, 1000)
    assert.deepEqual(b.players.map((p) => p.name), ["Ann", "Ben"])
    assert.equal(b.turn, 0)
    assert.equal(b.running, false)
    assert.equal(TL.remainingNow(b, 5000), 60)
    // a new game needs two players, and never more than six
    assert.equal(TL.reduceBoard(null, { op: "newGame", names: ["solo"], secs: 60, on: false }, 0).players.length, 2)
    assert.equal(TL.newBoard(["a", "b", "c", "d", "e", "f", "g"], 60, false, 0).players.length, 6)
})

test("scores, next turn and reset", () => {
    let b = TL.newBoard(["Ann", "Ben", "Cy"], 60, false, 0)
    b = TL.reduceBoard(b, { op: "score", i: 0, d: 5 }, 0)
    b = TL.reduceBoard(b, { op: "score", i: 1, d: -2 }, 0)
    b = TL.reduceBoard(b, { op: "set", i: 2, v: 9 }, 0)
    assert.deepEqual(b.players.map((p) => p.score), [5, -2, 9])
    b = TL.reduceBoard(b, { op: "next" }, 0)
    assert.equal(b.turn, 1)
    b = TL.reduceBoard(b, { op: "next" }, 0)
    b = TL.reduceBoard(b, { op: "next" }, 0)
    assert.equal(b.turn, 0)
    b = TL.reduceBoard(b, { op: "reset" }, 0)
    assert.deepEqual(b.players.map((p) => p.score), [0, 0, 0])
    // out-of-range player index is ignored
    const same = TL.reduceBoard(b, { op: "score", i: 7, d: 1 }, 0)
    assert.deepEqual(same.players.map((p) => p.score), [0, 0, 0])
})

test("the turn timer counts down from the moment it started and pauses with the time left", () => {
    let b = TL.newBoard(["Ann", "Ben"], 60, true, 0)
    b = TL.reduceBoard(b, { op: "resume" }, 1000)
    assert.equal(b.running, true)
    assert.equal(TL.clock(TL.remainingNow(b, 11000)), "0:50")
    b = TL.reduceBoard(b, { op: "pause" }, 21000)
    assert.equal(b.running, false)
    assert.equal(TL.remainingNow(b, 99999), 40)
    // a turn change restarts the clock when the timer is on
    b = TL.reduceBoard(b, { op: "next" }, 30000)
    assert.equal(b.running, true)
    assert.equal(TL.clock(TL.remainingNow(b, 30000)), "1:00")
    assert.equal(TL.clock(TL.remainingNow(b, 99999999)), "0:00")
})

test("timer off means turns do not start the clock", () => {
    let b = TL.newBoard(["Ann", "Ben"], 30, false, 0)
    b = TL.reduceBoard(b, { op: "next" }, 0)
    assert.equal(b.running, false)
    b = TL.reduceBoard(b, { op: "resume" }, 0)
    assert.equal(b.running, false)
    b = TL.reduceBoard(b, { op: "timer", secs: 90, on: true }, 0)
    assert.equal(b.secs, 90)
    assert.equal(b.remaining, 90)
    assert.equal(b.on, true)
})

test("snapshots carry the time left, not the sender's clock", () => {
    let b = TL.newBoard(["Ann", "Ben"], 60, true, 0)
    b = TL.reduceBoard(b, { op: "resume" }, 0)
    const snap = TL.snapshot(b, 20000)
    assert.equal("at" in snap, false)
    assert.equal(snap.remaining, 40)
    const local = TL.adopt(snap, 500000)
    assert.equal(TL.clock(TL.remainingNow(local, 510000)), "0:30")
    assert.equal(TL.adopt(null, 0), null)
})

test("clock text", () => {
    assert.equal(TL.clock(0), "0:00")
    assert.equal(TL.clock(0.4), "0:01")
    assert.equal(TL.clock(65), "1:05")
    assert.equal(TL.clock(600), "10:00")
    assert.equal(TL.nextTimerChoice(120), 300)
    assert.equal(TL.nextTimerChoice(300), 0)
})

test("presenter deck clamps the slide number", () => {
    let d = TL.newDeck(["a.png", "b.png", "c.png"])
    assert.equal(d.slide, 0)
    d = TL.goSlide(d, 2)
    assert.equal(d.slide, 2)
    assert.equal(TL.goSlide(d, 9).slide, 2)
    assert.equal(TL.goSlide(d, -3).slide, 0)
    assert.equal(TL.goSlide(TL.newDeck([]), 1).slide, 0)
})
