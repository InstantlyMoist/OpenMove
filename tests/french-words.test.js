const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const { load, QML_DIR } = require("./run.js")

const read = (f) => fs.readFileSync(path.join(QML_DIR, "words", f), "utf8").split("\n").filter(Boolean)
const fr = new Set(read("fr.txt"))
const common = read("fr-common.txt")
const FR = load("FiveLettersFr")
const FL = load("FiveLettersLib")
const JB = load("Jumble")
const CG = load("Cryptogram")
const WC = load("WordChain")
const T = load("PartyWords")
const norm = (s) => s.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "")

test("French word list is plain a-z, 2 to 12 letters, and big enough", () => {
    assert.ok(fr.size > 200000)
    for (const w of fr) assert.match(w, /^[a-z]{2,12}$/)
    for (const w of ["maison", "chateau", "mangeaient", "oiseaux", "ecureuil"]) assert.ok(fr.has(w), w)
})

test("everyday French words are 3 to 8 letters and valid", () => {
    assert.ok(common.length > 10000)
    for (const w of common) { assert.match(w, /^[a-z]{3,8}$/); assert.ok(fr.has(w), w) }
})

test("Five Letters French answers are valid 5-letter words, no duplicates", () => {
    assert.ok(FR.answers.length >= 1000)
    assert.equal(new Set(FR.answers).size, FR.answers.length)
    for (const w of FR.answers) { assert.equal(w.length, 5); assert.ok(fr.has(w), w) }
    assert.ok(FR.answers.includes("noire"))
    const a = FL.dailyWord(new Date(2026, 11, 12), FR.answers)
    assert.ok(FR.answers.includes(a))
    assert.equal(FL.dailyWord(new Date(2026, 11, 12)), FL.dailyWord(new Date(2026, 11, 12), FL.answers))
})

test("the French Jumble bank is spellable and in the dictionary", () => {
    for (const w of JB.BANK_FR) { assert.match(w, /^[a-z]{4,8}$/); assert.ok(fr.has(w), w) }
    assert.equal(JB.pick(6, Math.random, JB.BANK_FR).length, 6)
    assert.ok(JB.pick(3, Math.random).every((w) => JB.BANK.includes(w)))
})

test("Cryptogram enciphers accented letters like their plain letter", () => {
    const key = CG.randomKey(() => 0.3)
    const enc = CG.encrypt("Où est l'œuf, Éléonore ?", key)
    assert.ok(!/[ÀÂÄÇÉÈÊËÎÏÔÖÙÛÜŒ]/.test(enc))
    assert.equal(CG.encrypt("é", key), CG.encrypt("e", key))
    assert.ok(CG.QUOTES_FR.length >= 40)
    for (const [q, a] of CG.QUOTES_FR) { assert.ok(q.length <= 112, q); assert.ok(a.length > 0) }
    const i = CG.pickIndex([], () => 0, CG.QUOTES_FR)
    assert.ok(CG.QUOTES_FR[i])
})

test("Word Chain with an everyday list: tablet plays those, player may use any word", () => {
    const idx = WC.build("abc\nabcd\nzzz\nbcd\ncde", "abcd\nbcd")
    assert.equal(WC.check(idx, "zzz", "", {}), "")
    assert.deepEqual(Object.keys(idx.by).sort(), ["a", "b"])
    assert.equal(WC.reply(idx, "c", {}, "easy", Math.random), null)
    assert.equal(WC.build("abc\nabd").size, 2)
})

test("Tessera uses the French bag and values after setLanguage('fr')", () => {
    T.setLanguage("fr")
    try {
        const g = T.create(["a", "b"], Math.random)
        assert.equal(g.bag.length + 14, 100)
        const count = {}
        for (const l of T.bagOf()) count[l] = (count[l] || 0) + 1
        assert.equal(count.e, 15)
        assert.equal(count.k, 1)
    } finally { T.setLanguage("en") }
    const en = {}
    for (const l of T.bagOf()) en[l] = (en[l] || 0) + 1
    assert.equal(en.e, 14)
})

test("French game words are all spelled like dictionary words", () => {
    const src = (f) => fs.readFileSync(path.join(QML_DIR, f), "utf8")
    const hang = src("Hangman.qml"), ws = src("WordSearch.qml")
    const block = (s, from, to) => s.slice(s.indexOf(from), s.indexOf(to, s.indexOf(from)))
    const words = (s) => [...s.matchAll(/"([A-Z]{3,})"/g)].map((m) => m[1].toLowerCase())
    const hangFr = words(block(hang, "readonly property var wordsFr:", "readonly property var wordsEn:"))
    const wsFr = words(block(ws, "themesFr", "readonly property var themes:"))
    assert.ok(hangFr.length > 100 && wsFr.length >= 120)
    // every word must be in the dictionary (Gouda is a cheese, a plain word there)
    assert.deepEqual([...hangFr, ...wsFr].filter((w) => !fr.has(norm(w))), [])
})
