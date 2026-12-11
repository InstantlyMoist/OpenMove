.pragma library
// Crossword helpers: a seeded random generator, American-style grid patterns (symmetric black squares,
// every white square in an across and a down word), a word filler with backtracking, clue numbering,
// the Across Lite (.puz) reader and the play logic (entries, checking, revealing). No Qt or root references.

// Grid sizes: side length and the range of black squares the pattern generator aims for.
// size names and slot labels are shown via root.t() in Crossword.qml:
// t: "Mini 5 × 5"  // t: "Medium 9 × 9"  // t: "Large 13 × 13"  // t: "%1 Across"  // t: "%1 Down"
var SIZES = {
    mini:   { n: 5,  minBlack: 2,  maxBlack: 6,  maxThree: 99, name: "Mini 5 × 5" },
    medium: { n: 9,  minBlack: 16, maxBlack: 24, maxThree: 4,  name: "Medium 9 × 9" },
    large:  { n: 13, minBlack: 40, maxBlack: 50, maxThree: 99,  name: "Large 13 × 13" }
}
var SIZE_ORDER = ["mini", "medium", "large"]

// Mulberry32: a small seeded generator, so the same seed always gives the same puzzle.
function rngFrom(seed) {
    var a = seed >>> 0
    return function () {
        a = (a + 0x6D2B79F5) >>> 0
        var t = a
        t = Math.imul(t ^ (t >>> 15), t | 1)
        t ^= t + Math.imul(t ^ (t >>> 7), t | 61)
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296
    }
}

// Seed for "today's puzzle" of a size: the date, then the size index. Same day, same puzzle.
function dailySeed(y, m, d, size) {
    return (y * 10000 + m * 100 + d) * 4 + SIZE_ORDER.indexOf(size)
}
function dailyKey(y, m, d, size) {
    return "daily-" + size + "-" + y + "-" + (m < 10 ? "0" : "") + m + "-" + (d < 10 ? "0" : "") + d
}

// ── word list ─────────────────────────────────────────────────────────────────

// text: lines of "ANSWER|Clue", most common words first (CrosswordClues.js).
function buildDict(text) {
    var dict = { words: [], clue: {}, byLen: {}, idx: {} }
    var lines = text.split("\n")
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i], k = line.indexOf("|")
        if (k < 3) continue
        var w = line.slice(0, k).toUpperCase()
        if (!/^[A-Z]{3,13}$/.test(w) || dict.clue.hasOwnProperty(w)) continue
        var n = w.length, wi = dict.words.length
        dict.words.push(w)
        dict.clue[w] = line.slice(k + 1)
        if (!dict.byLen[n]) { dict.byLen[n] = []; dict.idx[n] = [] }
        dict.byLen[n].push(wi)
        for (var p = 0; p < n; p++) {
            if (!dict.idx[n][p]) dict.idx[n][p] = []
            var c = w.charCodeAt(p) - 65
            if (!dict.idx[n][p][c]) dict.idx[n][p][c] = []
            dict.idx[n][p][c].push(wi)
        }
    }
    return dict
}

// ── grid patterns ─────────────────────────────────────────────────────────────

// Every white run (across and down) must be 3 or longer, and all white squares must be connected.
function validPattern(n, black) {
    var r, c
    for (r = 0; r < n; r++) {
        var run = 0
        for (c = 0; c <= n; c++) {
            if (c < n && !black[r * n + c]) run++
            else { if (run > 0 && run < 3) return false; run = 0 }
        }
    }
    for (c = 0; c < n; c++) {
        run = 0
        for (r = 0; r <= n; r++) {
            if (r < n && !black[r * n + c]) run++
            else { if (run > 0 && run < 3) return false; run = 0 }
        }
    }
    var first = -1, whites = 0
    for (var i = 0; i < n * n; i++) if (!black[i]) { whites++; if (first < 0) first = i }
    if (whites === 0) return false
    var seen = {}, stack = [first], count = 0
    seen[first] = true
    while (stack.length) {
        var cur = stack.pop(); count++
        var cr = Math.floor(cur / n), cc = cur % n
        var nb = [[cr - 1, cc], [cr + 1, cc], [cr, cc - 1], [cr, cc + 1]]
        for (var k = 0; k < 4; k++) {
            var nr = nb[k][0], nc = nb[k][1]
            if (nr < 0 || nc < 0 || nr >= n || nc >= n) continue
            var j = nr * n + nc
            if (!black[j] && !seen[j]) { seen[j] = true; stack.push(j) }
        }
    }
    return count === whites
}

// Runs of exactly three white squares, across and down. The word list has few of them, so the
// pattern generator keeps them rare.
function threeRuns(n, black) {
    var count = 0
    for (var s = 0; s < 2; s++) {
        for (var a = 0; a < n; a++) {
            var run = 0
            for (var b = 0; b <= n; b++) {
                var i = s === 0 ? a * n + b : b * n + a
                if (b < n && !black[i]) run++
                else { if (run === 3) count++; run = 0 }
            }
        }
    }
    return count
}

// Random symmetric pattern (black squares come in rotational pairs). null if none was found.
function makePattern(n, minBlack, maxBlack, rng, maxThree) {
    var total = n * n
    if (maxThree === undefined) maxThree = 999
    for (var attempt = 0; attempt < 400; attempt++) {
        var target = minBlack + Math.floor(rng() * (maxBlack - minBlack + 1))
        var black = new Array(total)
        for (var i = 0; i < total; i++) black[i] = false
        var order = []
        for (i = 0; i < total; i++) if (i <= total - 1 - i) order.push(i)
        for (i = order.length - 1; i > 0; i--) {
            var j = Math.floor(rng() * (i + 1)), t = order[i]; order[i] = order[j]; order[j] = t
        }
        var count = 0
        for (var o = 0; o < order.length && count < target; o++) {
            var a = order[o], b = total - 1 - a
            if (black[a]) continue
            var add = a === b ? 1 : 2
            if (count + add > maxBlack) continue
            black[a] = true; black[b] = true
            if (validPattern(n, black) && threeRuns(n, black) <= maxThree) count += add
            else { black[a] = false; black[b] = false }
        }
        if (count >= minBlack && count <= maxBlack && validPattern(n, black) && threeRuns(n, black) <= maxThree) return black
    }
    return null
}

// Word slots of a pattern: every run of 3+ white squares, across and down.
function slotsOf(n, black) {
    var slots = []
    var r, c
    for (r = 0; r < n; r++) {
        c = 0
        while (c < n) {
            if (black[r * n + c]) { c++; continue }
            var cells = []
            while (c < n && !black[r * n + c]) { cells.push(r * n + c); c++ }
            if (cells.length >= 3) slots.push({ dir: "A", cells: cells })
        }
    }
    for (c = 0; c < n; c++) {
        r = 0
        while (r < n) {
            if (black[r * n + c]) { r++; continue }
            cells = []
            while (r < n && !black[r * n + c]) { cells.push(r * n + c); r++ }
            if (cells.length >= 3) slots.push({ dir: "D", cells: cells })
        }
    }
    return slots
}

// ── filling ───────────────────────────────────────────────────────────────────

// Fills every slot with a dictionary word, most constrained slot first. Returns the letter grid
// ('#' for black squares) or null when the node budget runs out.
function fillGrid(n, black, dict, rng, maxNodes) {
    var slots = slotsOf(n, black)
    var grid = new Array(n * n)
    for (var i = 0; i < n * n; i++) grid[i] = black[i] ? "#" : ""
    var used = new Array(dict.words.length)
    var assigned = new Array(slots.length)
    for (var s = 0; s < slots.length; s++) assigned[s] = -1
    var nodes = 0

    // The words that could still go in a slot: the shortest list among its fixed letters.
    function bound(sl) {
        var len = sl.cells.length, best = dict.byLen[len] || [], ix = dict.idx[len]
        if (!ix) return []
        for (var k = 0; k < len; k++) {
            var ch = grid[sl.cells[k]]
            if (!ch) continue
            var list = (ix[k] && ix[k][ch.charCodeAt(0) - 65]) || []
            if (list.length < best.length) best = list
        }
        return best
    }
    function candidates(sl, list) {
        var len = sl.cells.length, out = []
        for (var t = 0; t < list.length; t++) {
            var wi = list[t]
            if (used[wi] || dict.words[wi].length !== len) continue
            var w = dict.words[wi], ok = true
            for (var k = 0; k < len; k++) {
                var ch = grid[sl.cells[k]]
                if (ch && ch !== w[k]) { ok = false; break }
            }
            if (ok) out.push(wi)
        }
        return out
    }
    function countFits(sl, list, cap) {
        var len = sl.cells.length, n = 0
        for (var t = 0; t < list.length && n < cap; t++) {
            var wi = list[t]
            if (used[wi] || dict.words[wi].length !== len) continue
            var w = dict.words[wi], ok = true
            for (var k = 0; k < len; k++) {
                var ch = grid[sl.cells[k]]
                if (ch && ch !== w[k]) { ok = false; break }
            }
            if (ok) n++
        }
        return n
    }
    function solve() {
        if (++nodes > maxNodes) return false
        var pick = -1, pickList = null
        var cap = Infinity
        for (var q = 0; q < slots.length; q++) {
            if (assigned[q] >= 0) continue
            // Count the words that still fit this slot, stopping once it can't beat the best so far.
            var n2 = countFits(slots[q], bound(slots[q]), cap)
            if (n2 === 0) return false
            if (n2 < cap) { cap = n2; pick = q }
        }
        if (pick < 0) return true
        var sl = slots[pick]
        var cands = candidates(sl, bound(sl))
        if (cands.length === 0) return false
        // Start part way down the list, biased to the common words at the top, so puzzles vary.
        var off = Math.floor(Math.pow(rng(), 2) * cands.length)
        for (var t = 0; t < cands.length; t++) {
            var wi = cands[(t + off) % cands.length]
            var w = dict.words[wi], placed = []
            for (var k = 0; k < sl.cells.length; k++) {
                if (!grid[sl.cells[k]]) { grid[sl.cells[k]] = w[k]; placed.push(sl.cells[k]) }
            }
            used[wi] = true; assigned[pick] = wi
            if (solve()) return true
            used[wi] = false; assigned[pick] = -1
            for (k = 0; k < placed.length; k++) grid[placed[k]] = ""
        }
        return false
    }
    return solve() ? grid : null
}

// Makes a puzzle object ({ w, h, solution, title, author, clueText }) from a pattern and a filled grid.
// clueText is keyed "<number><A|D>", e.g. "1A".
function makePuzzle(n, grid, dict, title) {
    var prelim = { w: n, h: n, solution: grid.join(""), title: title || "", author: "", clueText: {} }
    var g = prepare(prelim)
    for (var s = 0; s < g.slots.length; s++) {
        var sl = g.slots[s]
        prelim.clueText[sl.num + sl.dir] = dict.clue[sl.answer] || ""
    }
    return prelim
}

// size: "mini" | "medium" | "large". Returns a puzzle object or null.
function generate(size, seed, dict) {
    var cfg = SIZES[size]
    if (!cfg || !dict) return null
    var rng = rngFrom(seed)
    for (var tries = 0; tries < 60; tries++) {
        var black = makePattern(cfg.n, cfg.minBlack, cfg.maxBlack, rng, cfg.maxThree)
        if (!black) continue
        var grid = fillGrid(cfg.n, black, dict, rng, 600)
        if (grid) return makePuzzle(cfg.n, grid, dict, cfg.name)
    }
    return null
}

// ── numbering and derived data ────────────────────────────────────────────────

// Works out the clue numbers and slots of a puzzle from its solution. Pure: call it again after loading.
function prepare(puz) {
    var w = puz.w, h = puz.h, N = w * h
    var black = new Array(N), numOf = new Array(N), acrossOf = new Array(N), downOf = new Array(N)
    var i
    for (i = 0; i < N; i++) { black[i] = puz.solution[i] === "#"; numOf[i] = 0; acrossOf[i] = -1; downOf[i] = -1 }
    var slots = [], num = 0, r, c
    for (r = 0; r < h; r++) {
        for (c = 0; c < w; c++) {
            i = r * w + c
            if (black[i]) continue
            var startA = (c === 0 || black[i - 1]) && c + 1 < w && !black[i + 1]
            var startD = (r === 0 || black[i - w]) && r + 1 < h && !black[i + w]
            if (!startA && !startD) continue
            num++
            numOf[i] = num
            if (startA) {
                var cells = [], j = c, k
                while (j < w && !black[r * w + j]) { cells.push(r * w + j); j++ }
                for (k = 0; k < cells.length; k++) acrossOf[cells[k]] = slots.length
                slots.push(slotObj("A", num, cells, puz.solution, puz.clueText))
            }
            if (startD) {
                cells = []
                k = r
                while (k < h && !black[k * w + c]) { cells.push(k * w + c); k++ }
                for (k = 0; k < cells.length; k++) downOf[cells[k]] = slots.length
                slots.push(slotObj("D", num, cells, puz.solution, puz.clueText))
            }
        }
    }
    return { w: w, h: h, N: N, black: black, numOf: numOf, slots: slots, acrossOf: acrossOf, downOf: downOf,
             title: puz.title || "", author: puz.author || "", solution: puz.solution }
}

function slotObj(dir, num, cells, solution, clueText) {
    var answer = ""
    for (var k = 0; k < cells.length; k++) answer += solution[cells[k]]
    return { dir: dir, num: num, cells: cells, answer: answer, clue: (clueText && clueText[num + dir]) || "" }
}

// A puzzle from the shipped bank: entry = { s: solution, c: clues in slot order }.
function fromBank(entry, title) {
    var n = Math.round(Math.sqrt(entry.s.length))
    var puz = { w: n, h: n, solution: entry.s, title: title || "", author: "", clueText: {} }
    var g = prepare(puz)
    for (var i = 0; i < g.slots.length; i++) {
        puz.clueText[g.slots[i].num + g.slots[i].dir] = entry.c[i] || ""
    }
    return puz
}

// "3 Across" / "3 Down"
function slotLabel(sl) {
    return sl.num + (sl.dir === "A" ? " Across" : " Down")
}

// The slot of a square in a direction ("A" or "D").
function slotAt(g, cell, dir) {
    var k = dir === "A" ? g.acrossOf[cell] : g.downOf[cell]
    return k >= 0 ? g.slots[k] : null
}

// Next (step = 1) or previous (step = -1) square in the slot, or -1 at its end.
function stepInSlot(g, cell, dir, step) {
    var sl = slotAt(g, cell, dir)
    if (!sl) return -1
    var p = sl.cells.indexOf(cell) + step
    return p >= 0 && p < sl.cells.length ? sl.cells[p] : -1
}

// The first square of the slot that is still empty, or -1 when the slot is full.
function firstEmpty(g, entry, sl) {
    for (var k = 0; k < sl.cells.length; k++) if (entry[sl.cells[k]] === ".") return sl.cells[k]
    return -1
}

function setChar(s, i, ch) {
    return s.substring(0, i) + ch + s.substring(i + 1)
}

// A fresh entry string: "." for an empty white square, "#" for a black one.
function emptyEntry(g) {
    var s = ""
    for (var i = 0; i < g.N; i++) s += g.black[i] ? "#" : "."
    return s
}

// cells to check or reveal for a scope: "letter" (the square), "word" (the slot) or "puzzle".
function scopeCells(g, cell, dir, scope) {
    if (scope === "letter") return [cell]
    if (scope === "word") { var sl = slotAt(g, cell, dir); return sl ? sl.cells.slice() : [] }
    var all = []
    for (var i = 0; i < g.N; i++) if (!g.black[i]) all.push(i)
    return all
}

// Filled squares in cells that differ from the solution.
function wrongCells(g, entry, cells) {
    var out = []
    for (var k = 0; k < cells.length; k++) {
        var i = cells[k]
        if (entry[i] !== "." && entry[i] !== g.solution[i]) out.push(i)
    }
    return out
}

// Fills the cells with the right letters. rev is a string flagged "r" for revealed squares.
function revealCells(g, entry, rev, cells) {
    for (var k = 0; k < cells.length; k++) {
        var i = cells[k]
        entry = setChar(entry, i, g.solution[i])
        rev = setChar(rev, i, "r")
    }
    return { entry: entry, rev: rev }
}

function emptyFlags(N) {
    var s = ""
    for (var i = 0; i < N; i++) s += "."
    return s
}

function isSolved(g, entry) {
    for (var i = 0; i < g.N; i++) if (!g.black[i] && entry[i] !== g.solution[i]) return false
    return true
}

function countFilled(g, entry) {
    var n = 0, m = 0
    for (var i = 0; i < g.N; i++) if (!g.black[i]) { m++; if (entry[i] !== ".") n++ }
    return { filled: n, total: m }
}

// All clues in list order: across by number, then down.
function clueList(g) {
    return g.slots.slice()
}

// ── Across Lite (.puz) reader ─────────────────────────────────────────────────

// Base64 text to an array of bytes (the app reads the file with base64 and decodes it here).
function base64Bytes(text) {
    var chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    var clean = text.replace(/[^A-Za-z0-9+\/]/g, "")
    var out = []
    var bits = 0, acc = 0
    for (var i = 0; i < clean.length; i++) {
        acc = (acc << 6) | chars.indexOf(clean[i])
        bits += 6
        if (bits >= 8) { bits -= 8; out.push((acc >> bits) & 255) }
    }
    return out
}

// Reads one null-terminated string from bytes at pos. Returns { s, next }.
function readCString(bytes, pos) {
    var end = pos
    while (end < bytes.length && bytes[end] !== 0) end++
    var s = utf8(bytes, pos, end)
    return { s: s, next: end + 1 }
}

// UTF-8 decode of bytes[from, to), falling back to Latin-1 for invalid sequences.
function utf8(bytes, from, to) {
    var out = "", i = from
    while (i < to) {
        var b = bytes[i]
        var need = b < 128 ? 0 : (b >> 5) === 6 ? 1 : (b >> 4) === 14 ? 2 : (b >> 3) === 30 ? 3 : -1
        if (need < 0 || i + need > to - 1) {
            out += String.fromCharCode(b); i++; continue
        }
        var cp = need === 0 ? b : b & (0xFF >> (need + 2))
        var ok = true
        for (var k = 1; k <= need; k++) {
            if (i + k >= to || (bytes[i + k] & 0xC0) !== 0x80) { ok = false; break }
            cp = (cp << 6) | (bytes[i + k] & 0x3F)
        }
        if (!ok) { out += String.fromCharCode(b); i++; continue }
        out += String.fromCodePoint(cp)
        i += need + 1
    }
    return out
}

// Parses an Across Lite .puz file (byte array). Returns a puzzle object or throws an Error with a message.
// t: "Not a .puz file"  // t: "Scrambled puzzles are not supported"  // t: "Unusual grid size"
// t: "File is cut short"  // t: "Clue count does not match the grid"
function parsePuz(bytes) {
    var magic = utf8(bytes, 2, 13)
    if (magic !== "ACROSS&DOWN") throw new Error("Not a .puz file")
    var w = bytes[0x2C], h = bytes[0x2D]
    var nclues = bytes[0x2E] | (bytes[0x2F] << 8)
    if (bytes[0x32] !== 0) throw new Error("Scrambled puzzles are not supported")
    if (w < 3 || h < 3 || w > 25 || h > 25) throw new Error("Unusual grid size")
    var N = w * h, pos = 0x34
    if (pos + 2 * N > bytes.length) throw new Error("File is cut short")
    var sol = ""
    for (var i = 0; i < N; i++) {
        var ch = String.fromCharCode(bytes[pos + i])
        sol += ch === "." ? "#" : ch.toUpperCase()
    }
    pos += 2 * N
    var t = readCString(bytes, pos); pos = t.next
    var a = readCString(bytes, pos); pos = a.next
    var c = readCString(bytes, pos); pos = c.next
    var raw = []
    for (var k = 0; k < nclues; k++) {
        var r = readCString(bytes, pos); pos = r.next
        raw.push(r.s)
    }
    var puz = { w: w, h: h, solution: sol, title: t.s, author: a.s, clueText: {} }
    var g = prepare(puz)
    if (g.slots.length !== raw.length) throw new Error("Clue count does not match the grid")
    for (var s = 0; s < g.slots.length; s++) {
        puz.clueText[g.slots[s].num + g.slots[s].dir] = raw[s]
    }
    return puz
}

if (typeof module !== "undefined") module.exports = {
    SIZES: SIZES, SIZE_ORDER: SIZE_ORDER, rngFrom: rngFrom, dailySeed: dailySeed, dailyKey: dailyKey,
    buildDict: buildDict, fromBank: fromBank, validPattern: validPattern, makePattern: makePattern, slotsOf: slotsOf,
    fillGrid: fillGrid, makePuzzle: makePuzzle, generate: generate, prepare: prepare, slotLabel: slotLabel,
    slotAt: slotAt, stepInSlot: stepInSlot, firstEmpty: firstEmpty, setChar: setChar, emptyEntry: emptyEntry,
    scopeCells: scopeCells, wrongCells: wrongCells, revealCells: revealCells, emptyFlags: emptyFlags,
    isSolved: isSolved, countFilled: countFilled, clueList: clueList, base64Bytes: base64Bytes, parsePuz: parsePuz,
    utf8: utf8
}
