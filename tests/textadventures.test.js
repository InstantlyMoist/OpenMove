const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const TA = load("TextAdventures")

test("story files are recognised by extension", () => {
    assert.equal(TA.isStoryFile("zork.z5"), true)
    assert.equal(TA.isStoryFile("Game.Z8"), true)
    assert.equal(TA.isStoryFile("game.gblorb"), false)
    assert.equal(TA.isStoryFile("notes.txt"), false)
})

test("game ids are safe file-name parts", () => {
    assert.equal(TA.gameId("curses.z5"), "curses")
    assert.equal(TA.gameId("My Game (v2).z8"), "My-Game-v2")
    assert.equal(TA.gameId("../../evil.z3"), "evil")
    assert.equal(TA.gameId(".z5"), "story")
})

test("games list uses known titles and skips other files", () => {
    const g = TA.gamesFrom(["curses.z5", "readme.txt", "hunt.z3"])
    assert.equal(g.length, 2)
    assert.equal(g[0].title, "Curses")
    assert.equal(g[0].author, "Graham Nelson, 1993")
    assert.equal(g[1].title, "hunt")
})

test("free games not yet downloaded are offered", () => {
    assert.equal(TA.missingFreeGames(["curses.z5"]).length, 0)
    assert.equal(TA.missingFreeGames([]).length, TA.FREE_GAMES.length)
})

test("every free game has an https official URL, a checksum and a licence note", () => {
    for (const g of TA.FREE_GAMES) {
        assert.match(g.url, /^https:\/\/ifarchive\.org\//)
        assert.match(g.sha256, /^[0-9a-f]{64}$/)
        assert.ok(g.licence.length > 10)
        assert.ok(TA.isStoryFile(g.file))
    }
})

test("dfrotz arguments give plain output, no pauses and the save folder only", () => {
    const a = TA.dfrotzArgs("/h/if/games/curses.z5", "/h/if/saves/curses", null)
    assert.deepEqual(a.slice(0, 3), ["-q", "-p", "-m"])
    assert.ok(a.includes("-R") && a[a.indexOf("-R") + 1] === "/h/if/saves/curses")
    assert.equal(a[a.length - 1], "/h/if/games/curses.z5")
    assert.ok(!a.includes("-L"))
    const r = TA.dfrotzArgs("/h/if/games/curses.z5", "/h/if/saves/curses", "/h/if/saves/curses/auto.qzl")
    assert.equal(r[r.indexOf("-L") + 1], "/h/if/saves/curses/auto.qzl")
    assert.equal(r[r.length - 1], "/h/if/games/curses.z5")
})

test("save file names are short, one folder per game", () => {
    assert.equal(TA.autosaveName(), "auto.qzl")
    assert.equal(TA.savefileName(), "save.qzl")
    assert.equal(TA.savesFolder("/home/root/rmshell", "curses"), "/home/root/rmshell/if/saves/curses")
})

test("save and overwrite prompts and results", () => {
    assert.equal(TA.isSavePrompt("Please enter a filename [curses.qzl]: "), true)
    assert.equal(TA.isSavePrompt("You are in a room."), false)
    assert.equal(TA.isOverwritePrompt("Overwrite existing file? "), true)
    assert.equal(TA.saveSucceeded("Ok."), true)
    assert.equal(TA.saveSucceeded("Failed."), false)
    assert.equal(TA.isSaveResult("Failed."), true)
    assert.equal(TA.isSaveResult("Ok, then."), false)
})

test("status bar lines are removed from the story text", () => {
    assert.equal(TA.stripStatus(" Attic                                      Score: 0"), "")
    assert.equal(TA.stripStatus(" (in Meldrew Hall)                          Turns: 3           June 3rd, 1993"), "")
    assert.equal(TA.stripStatus("The attic is dusty."), "The attic is dusty.")
    assert.equal(TA.stripStatus("(in Meldrew Hall)           June 3rd, 1993"), "")
    assert.equal(TA.stripStatus("Please enter a filename [curses.qzl]:  Attic   Score: 0"), "Please enter a filename [curses.qzl]:")
})

test("a partial line loses its prompt", () => {
    assert.equal(TA.cleanPartial("Your choice >"), "Your choice")
    assert.equal(TA.cleanPartial(">"), "")
})

test("long lines are wrapped at word boundaries", () => {
    const lines = TA.wrapText("the quick brown fox jumps over the lazy dog again and again and again", 20)
    assert.ok(lines.every(l => l.length <= 20))
    assert.equal(lines.join(" "), "the quick brown fox jumps over the lazy dog again and again and again")
    assert.deepEqual(TA.wrapText("", 20), [""])
    assert.deepEqual(TA.wrapText("abcdefghijklmnop", 5), ["abcde", "fghij", "klmno", "p"])
})

test("display lines: pending text is last and blank lines do not repeat", () => {
    const d = TA.displayLines(["Hall", "", "", "Door", ""], "Your move")
    assert.deepEqual(d, ["Hall", "", "Door", "", "Your move"])
})

test("pages hold PAGE_LINES lines and the newest page is the last", () => {
    const lines = Array.from({ length: 40 }, (_, i) => "line " + i)
    assert.equal(TA.pageCount(lines), 3)
    assert.equal(TA.lastPage(lines), 2)
    assert.equal(TA.pageOf(lines, 2).length, 10)
    assert.equal(TA.pageOf(lines, 2)[9], "line 39")
    assert.equal(TA.pageOf(lines, 0)[0], "line 0")
    assert.equal(TA.pageOf(lines, 99)[0], "line 30")
    assert.equal(TA.pageCount([]), 1)
    assert.deepEqual(TA.pageOf([], 0), [])
})

test("the saved transcript is trimmed to the newest lines", () => {
    const lines = Array.from({ length: 10 }, (_, i) => String(i))
    assert.deepEqual(TA.trimTranscript(lines, 3), ["7", "8", "9"])
    assert.equal(TA.trimTranscript(lines).length, 10)
})
