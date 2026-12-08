const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const E = load("Emulator")

test("NES pads have A, B, Select and Start, Game Gear has 1, 2 and Start only", () => {
    const nes = E.padsFor(E.NES).map((p) => p.label).filter(Boolean)
    assert.ok(nes.includes("A") && nes.includes("B") && nes.includes("SELECT") && nes.includes("START"))
    const gg = E.padsFor(E.GG).map((p) => p.label).filter(Boolean)
    assert.ok(gg.includes("1") && gg.includes("2") && gg.includes("START"))
    assert.ok(!gg.includes("SELECT") && !gg.includes("A"))
    for (const kind of [E.NES, E.GG]) {
        for (const p of E.padsFor(kind)) {
            assert.ok(p.w >= 80 && p.h >= 80 || p.small, "touch target at least 80 px: " + JSON.stringify(p))
            assert.ok(p.x >= 0 && p.x + p.w <= 954 && p.y + p.h <= 1600)
        }
    }
})

test("a touch on a pad holds its codes, a touch between pads holds nothing", () => {
    const pads = E.padsFor(E.NES)
    const upLeft = E.heldFrom([{ x: 60, y: 160, pressed: true }], pads)
    assert.deepEqual(Object.keys(upLeft).sort(), ["1", "2"])
    assert.deepEqual(Object.keys(E.heldFrom([{ x: 30, y: 20, pressed: true }], pads)), [])
    assert.deepEqual(Object.keys(E.heldFrom([{ x: 60, y: 160, pressed: false }], pads)), [])
    const a = E.heldFrom([{ x: 820, y: 270, pressed: true }], pads)
    assert.deepEqual(Object.keys(a), ["4"])
    const gg = E.heldFrom([{ x: 820, y: 270, pressed: true }], E.padsFor(E.GG))
    assert.deepEqual(Object.keys(gg), ["4"])
})

test("several fingers hold several codes at once", () => {
    const pads = E.padsFor(E.NES)
    const held = E.heldFrom([{ x: 220, y: 200, pressed: true }, { x: 820, y: 270, pressed: true }], pads)
    assert.deepEqual(Object.keys(held).sort(), ["2", "4"])
})

test("pages cut a list into pieces of a fixed size", () => {
    assert.deepEqual(E.pageOf(0, 0, 8), { page: 0, pages: 1, start: 0, end: 0 })
    assert.deepEqual(E.pageOf(8, 0, 8), { page: 0, pages: 1, start: 0, end: 8 })
    assert.deepEqual(E.pageOf(9, 1, 8), { page: 1, pages: 2, start: 8, end: 9 })
    assert.equal(E.pageOf(9, 5, 8).page, 1)
    assert.equal(E.pageOf(9, -3, 8).page, 0)
})

test("ROM names become titles", () => {
    assert.equal(E.romTitle("robotfindskitten.nes"), "robotfindskitten")
    assert.equal(E.romTitle("Super_Thing.GG"), "Super Thing")
    assert.equal(E.romTitle("a.b.nes"), "a.b")
})

test("keyboard and text keys map to codes, Game Gear has no Select", () => {
    assert.equal(E.keyMapFor(E.NES).tab, 6)
    assert.equal(E.keyMapFor(E.GG).tab, undefined)
    assert.equal(E.keyMapFor(E.GG).enter, 7)
    assert.equal(E.textKeyCode(" "), 4)
    assert.equal(E.textKeyCode("Z"), 5)
    assert.equal(E.textKeyCode("q"), undefined)
})

test("modes and system names", () => {
    assert.equal(E.modeName(0), "B/W")
    assert.equal(E.modeName(2), "Colour")
    assert.equal(E.modeName(9), "Grey")
    assert.equal(E.systemName(E.GG), "Game Gear")
    assert.equal(E.systemName(E.NES), "NES")
})

test("free games are https links from the authors' own releases with a licence", () => {
    for (const kind of [E.NES, E.GG]) {
        for (const g of E.freeGames(kind)) {
            assert.match(g.url, /^https:\/\/github\.com\/pinobatch\/[a-z-]+\/releases\/download\//)
            assert.ok(g.file.endsWith(kind === E.NES ? ".nes" : ".gg"))
            assert.ok(g.licence && g.by)
        }
    }
    assert.ok(E.freeGames(E.NES).length >= 1)
})
