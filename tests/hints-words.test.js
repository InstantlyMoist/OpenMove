const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const FL = load("FiveLettersLib"), WH = load("WordHiveLib"), WL = load("WordLadderLib"), JB = load("Jumble"),
      CR = load("Cryptogram"), WC = load("WordChain"), GH = load("Ghost"), TV = load("TriviaLib"), HT = load("WordHints")

// ---------- Five Letters ----------
test("Five Letters: first hint is an opener from the word list", () => {
    const h = FL.hint([], "piano", FL.answers)
    assert.ok(FL.answers.includes(h.word))
})
test("Five Letters: the hint fits every clue and is never a guess already made", () => {
    const answer = "piano", guesses = ["crane", "about"]
    const h = FL.hint(guesses, answer, FL.answers)
    assert.ok(FL.answers.includes(h.word))
    assert.ok(!guesses.includes(h.word))
    for (const g of guesses) assert.equal(FL.score(g, h.word).join(""), FL.score(g, answer).join(""))
    assert.ok(h.left >= 1)
})
test("Five Letters: repeated hints walk to the answer within 6 guesses", () => {
    for (const answer of ["piano", "zebra", "grape", "mercy", "scale"]) {
        const gs = []
        while (gs.length < 6) { const h = FL.hint(gs, answer, FL.answers); gs.push(h.word); if (h.word === answer) break }
        assert.equal(gs[gs.length - 1], answer, answer + " via " + gs.join(" "))
    }
})
test("Five Letters: hint is fast", () => {
    const t = Date.now(); FL.hint(["crane"], "piano", FL.answers); assert.ok(Date.now() - t < 100)
})

// ---------- Word Hive ----------
test("Word Hive: hint is an unfound word, shortest first, with its first two letters", () => {
    const list = ["tree", "tweet", "retire", "rete"]
    const h = WH.hint(list, ["rete"])
    assert.equal(h.word, "tree"); assert.equal(h.len, 4); assert.equal(h.start, "tr")
    assert.equal(WH.hint(list, list), null)
})

// ---------- Word Ladder ----------
const ladderSet = Object.fromEntries(["cold", "cord", "card", "ward", "warm", "worm", "word", "wold", "wild"].map(w => [w, true]))
test("Word Ladder: next step is one letter away and on a shortest path", () => {
    const n = WL.nextStep("cold", "warm", ladderSet, {}, 8)
    assert.equal(WL.diff("cold", n), 1)
    const full = WL.shortestPath("cold", "warm", ladderSet, 8)
    assert.equal(WL.shortestPath(n, "warm", ladderSet, 8).length, full.length - 1)
})
test("Word Ladder: next step avoids words already on the ladder", () => {
    const n = WL.nextStep("cold", "warm", ladderSet, { cord: true }, 8)
    assert.notEqual(n, "cord")
    assert.equal(WL.nextStep("cold", "warm", ladderSet, { cord: true, wold: true }, 8), null)
})

// ---------- Jumble ----------
test("Jumble: hint names the next correct tile, or the first wrong slot", () => {
    const scr = "lppea".split("")
    let h = JB.hint("apple", scr, [])
    assert.equal(scr[h.tile], "a"); assert.equal(h.slot, 0); assert.equal(h.wrong, false)
    h = JB.hint("apple", scr, [4])                  // a picked
    assert.equal(scr[h.tile], "p"); assert.equal(h.slot, 1)
    h = JB.hint("apple", scr, [4, 0])               // a, l: wrong at slot 1
    assert.deepEqual(h, { wrong: true, slot: 1 })
    h = JB.hint("apple", scr, [4, 1, 2])            // a p p: next is l
    assert.equal(scr[h.tile], "l")
})

// ---------- Cryptogram ----------
test("Cryptogram: hint picks the most frequent unsolved cipher letter", () => {
    const key = "QWERTYUIOPASDFGHJKLZXCVBNM", enc = CR.encrypt("EEE TTT E", key), inv = CR.inverse(key)
    const guess = new Array(26).fill("")
    const ci = CR.hintLetter(enc, inv, guess)
    assert.equal(inv[ci], "E")                       // E occurs 4 times, T 3
    guess[ci] = "E"
    assert.equal(inv[CR.hintLetter(enc, inv, guess)], "T")
    guess[CR.hintLetter(enc, inv, guess)] = "T"
    assert.equal(CR.hintLetter(enc, inv, guess), -1)
})
test("Cryptogram: a wrong guess counts as unsolved", () => {
    const key = "QWERTYUIOPASDFGHJKLZXCVBNM", enc = CR.encrypt("EEE T", key), inv = CR.inverse(key)
    const guess = new Array(26).fill(""); const e = CR.hintLetter(enc, inv, guess); guess[e] = "Z"
    assert.equal(CR.hintLetter(enc, inv, guess), e)
})

// ---------- Word Chain ----------
test("Word Chain: suggestion is playable", () => {
    const idx = WC.build("apple\nelder\nrobin\nechoes\nenter\nrinse\nnoble\neaten")
    const used = { apple: true }
    const w = WC.suggest(idx, "e", used)
    assert.equal(WC.check(idx, w, "e", used), "")
    assert.equal(WC.check(idx, WC.suggest(idx, "", {}), "", {}), "")
    assert.equal(WC.suggest(idx, "z", {}), null)
    assert.equal(WC.suggest(idx, "e", {}, ["eaten"]), "eaten")          // everyday words come first
    assert.equal(WC.suggest(idx, "e", {}, ["zzz"]), WC.suggest(idx, "e", {}))   // unknown common words: fall back
})

// ---------- Ghost ----------
test("Ghost: hint letter is safe and leaves the tablet the fewest replies", () => {
    const idx = GH.build("cat\ncart\ncarton\ncarp\ncarpet\ncoat\ncow\ncowl\ncows")
    const h = GH.hint(idx, "ca")
    assert.ok(h.safe.includes(h.letter))
    assert.ok(GH.isPrefix(idx, "ca" + h.letter)); assert.ok(!GH.completes(idx, "ca" + h.letter))
    assert.equal(h.left, Math.min(...h.safe.map(c => GH.safeLetters(idx, "ca" + c).length)))
})
test("Ghost: no hint when every letter loses", () => {
    const idx = GH.build("cats")
    assert.equal(GH.hint(idx, "cat"), null)
})

// ---------- Trivia ----------
test("Trivia: 50/50 strikes two different wrong options and never the answer", () => {
    const q = { opts: ["a", "b", "c", "d"], ans: 2 }
    for (let i = 0; i < 30; i++) {
        const s = TV.fifty(q, Math.random)
        assert.equal(s.length, 2); assert.notEqual(s[0], s[1]); assert.ok(!s.includes(2))
    }
})

// ---------- Word Grid ----------
test("Word Grid: hint is an unfound word that can be traced from the shown path", () => {
    const tiles = ["T", "A", "N", "S", "E", "R", "O", "P", "L", "I", "D", "E", "M", "U", "G", "H"]
    const h = HT.gridWord(tiles, ["tan", "tear", "zzzz", "tern", "rope"], ["tan"])
    assert.ok(h)
    assert.equal(h.path.map(i => tiles[i]).join("").toLowerCase(), h.word)
    for (let i = 1; i < h.path.length; i++) {
        const a = h.path[i - 1], b = h.path[i]
        assert.ok(Math.abs(Math.floor(a / 4) - Math.floor(b / 4)) <= 1 && Math.abs(a % 4 - b % 4) <= 1)
    }
    assert.notEqual(h.word, "tan")
    assert.equal(HT.gridWord(tiles, ["zzzz"], []), null)
})
test("Word Grid: Qu tile is one tile", () => {
    const tiles = ["QU", "I", "T", "E", "X", "X", "X", "X", "X", "X", "X", "X", "X", "X", "X", "X"]
    assert.deepEqual(HT.tracePath(tiles.map(t => t.toLowerCase()), "quit"), [0, 1, 2])
})

// ---------- Hangman ----------
test("Hangman: reveals the most common missing letter, not a guessed one, not the last letter", () => {
    assert.equal(HT.hangmanLetter("BALLOON", ["B"]), "L")
    assert.equal(HT.hangmanLetter("BALLOON", ["L", "O"]), "B")
    assert.equal(HT.hangmanLetter("BALLOON", ["L", "O", "B", "A"]), "")
})
