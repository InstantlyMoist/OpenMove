.pragma library
// Text adventures: the games list, dfrotz (Frotz, Z-machine) settings and the clean-up of its plain output.
// Pure JavaScript; tests in tests/textadventures.test.js.

var LINE_WIDTH = 46          // dfrotz is started with -w 46, so its own lines fit the page
var PAGE_LINES = 15          // transcript lines on one page

// Games the app can download on request. Each one is redistributed only where its licence allows it.
// Curses: the story file says it "may be freely distributed and used provided no profit is involved and
// provided it is not modified in any way" (copyright Graham Nelson, 1993-1995). Source: the IF Archive.
var FREE_GAMES = [
    { id: "curses", file: "curses.z5", title: "Curses", author: "Graham Nelson, 1993",
      about: "A puzzle game in a house full of clutter. Written in Inform, one of the classic Z-machine systems.",
      url: "https://ifarchive.org/if-archive/games/zcode/curses.z5",
      sha256: "330100bf1c1ab8ed64065ceb58145ebb87cb6faef5b331fbc6684be4f14fe7da",
      licence: "Free to distribute, non-commercial, unmodified (author's notice in the story file)" }
]

var QUICK = [
    ["Look", "look"], ["Inventory", "inventory"], ["Wait", "wait"], ["Again", "again"],
    ["North", "north"], ["South", "south"], ["East", "east"], ["West", "west"],
    ["Up", "up"], ["Down", "down"]
]

// Keep only story files the interpreter can run, and a safe id made from the file name.
function isStoryFile(name) { return /\.(z3|z5|z8)$/i.test(String(name || "")) }
function gameId(name) {
    var id = String(name || "").replace(/\.(z3|z5|z8)$/i, "").replace(/[^A-Za-z0-9_-]+/g, "-").replace(/^-+|-+$/g, "")
    return id || "story"
}
function knownGame(name) {
    for (var i = 0; i < FREE_GAMES.length; i++) if (FREE_GAMES[i].file === name) return FREE_GAMES[i]
    return null
}
// List of { id, file, title, author } for the story files found in a folder listing (file names)
function gamesFrom(files) {
    var out = []
    for (var i = 0; i < files.length; i++) {
        var f = files[i]
        if (!isStoryFile(f)) continue
        var k = knownGame(f)
        out.push({ id: gameId(f), file: f, title: k ? k.title : gameId(f).replace(/[-_]+/g, " "), author: k ? k.author : "" })
    }
    return out
}
function missingFreeGames(files) {
    return FREE_GAMES.filter(function (g) { return files.indexOf(g.file) < 0 })
}

// Save files are written by dfrotz itself (Quetzal format). Each game has its own folder,
// <home>/if/saves/<id>/, and short names: dfrotz cuts long file names short.
function savesFolder(home, id) { return home + "/if/saves/" + id }
function autosaveName() { return "auto.qzl" }
function savefileName() { return "save.qzl" }

// Arguments for dfrotz. -q no start-up messages, -p plain text, -m no MORE prompts, -Z 0 no error text,
// -h a tall screen so nothing pauses, -R the only folder the game may read or write (its save folder).
function dfrotzArgs(storyPath, savesDir, restoreFile) {
    var a = ["-q", "-p", "-m", "-Z", "0", "-h", "1000", "-w", String(LINE_WIDTH), "-R", savesDir]
    if (restoreFile) a.push("-L", restoreFile)
    a.push(storyPath)
    return a
}

function isSavePrompt(t) { return /Please enter a filename/i.test(String(t || "")) }
function isOverwritePrompt(t) { return /Overwrite existing file/i.test(String(t || "")) }
function isSaveResult(t) { return /(^|\s)(Ok|Failed)\.\s*$/.test(String(t || "")) }
function saveSucceeded(t) { return /(^|\s)Ok\.\s*$/.test(String(t || "")) }

// The status bar that Z-machine games print (room, score or turns, time) is not part of the story text.
// It shows up as a whole line, or glued to the end of a prompt ("...filename [x.qzl]:  Attic   Score: 0").
var STATUS_RE = /(Score: -?\d+|Turns?: \d+|Time: \d+:\d\d)/
function stripStatus(line) {
    var s = String(line || "")
    var roomLine = /^\s*\(in [^)]*\)\s{3,}/.test(s)
    if (!STATUS_RE.test(s) && !roomLine) return s
    var glued = s.match(/^(.*?:)\s{2,}\S.*?\s{2,}(Score|Turns?|Time):.*$/)
    if (glued) return glued[1]
    if (roomLine || /^\s\S/.test(s) || /^\s*\S[^]*\s{2,}/.test(s)) return ""
    return s
}

// Text that is still being written (no line break yet): drop the ">" prompt at the end, then the status.
function cleanPartial(text) {
    return stripStatus(String(text || "").replace(/\s*>\s*$/, ""))
}

// Break one line of text into lines no longer than `width`, at spaces where it can.
function wrapText(text, width) {
    var w = width || LINE_WIDTH
    var out = []
    var words = String(text || "").split(" ")
    var cur = ""
    for (var i = 0; i < words.length; i++) {
        var word = words[i]
        while (word.length > w) {                           // a very long word
            if (cur) { out.push(cur); cur = "" }
            out.push(word.slice(0, w)); word = word.slice(w)
        }
        if (!cur) cur = word
        else if (cur.length + 1 + word.length <= w) cur += " " + word
        else { out.push(cur); cur = word }
    }
    if (cur || !out.length) out.push(cur)
    return out
}

// Turn the transcript (committed lines + the unfinished line) into display lines.
// Blank lines are kept, but never two in a row, so the page stays short.
function displayLines(committed, pending) {
    var src = (committed || []).slice()
    if (pending) src.push(pending)
    var out = []
    for (var i = 0; i < src.length; i++) {
        var parts = wrapText(src[i], LINE_WIDTH)
        for (var j = 0; j < parts.length; j++) {
            var p = parts[j]
            if (p === "" && (out.length === 0 || out[out.length - 1] === "")) continue
            out.push(p)
        }
    }
    while (out.length && out[out.length - 1] === "") out.pop()
    return out
}

// `per` = lines that fit on the screen (default PAGE_LINES)
function pageCount(lines, per) { return Math.max(1, Math.ceil(lines.length / (per || PAGE_LINES))) }
// Page n (0-based) of display lines; the newest page is the last one.
function pageOf(lines, n, per) {
    var size = per || PAGE_LINES
    var last = pageCount(lines, size) - 1
    var i = Math.max(0, Math.min(last, n))
    return lines.slice(i * size, i * size + size)
}
function lastPage(lines, per) { return pageCount(lines, per) - 1 }

// Keep the saved transcript short (the data folder is small and e-ink reloads are slow).
function trimTranscript(lines, max) {
    var m = max || 400
    return lines.length > m ? lines.slice(lines.length - m) : lines.slice()
}

if (typeof module !== "undefined") module.exports = {
    LINE_WIDTH: LINE_WIDTH, PAGE_LINES: PAGE_LINES, FREE_GAMES: FREE_GAMES, QUICK: QUICK,
    isStoryFile: isStoryFile, gameId: gameId, gamesFrom: gamesFrom, missingFreeGames: missingFreeGames,
    autosaveName: autosaveName, savefileName: savefileName, savesFolder: savesFolder, dfrotzArgs: dfrotzArgs,
    isSavePrompt: isSavePrompt, isOverwritePrompt: isOverwritePrompt, isSaveResult: isSaveResult,
    saveSucceeded: saveSucceeded, stripStatus: stripStatus, cleanPartial: cleanPartial,
    wrapText: wrapText, displayLines: displayLines, pageCount: pageCount, pageOf: pageOf,
    lastPage: lastPage, trimTranscript: trimTranscript
}
