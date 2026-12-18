const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const F = load("FlashcardsImport")
const D = load("FlashcardsData")

const seeded = () => { let s = 7; return () => (s = (s * 16807) % 2147483647) / 2147483647 }

test("old data without sets is kept as it is", () => {
    const d = F.normalize('{"p":{"u1":[2,5]},"u":[{"k":"u1","f":"a","b":"b"},{"k":"u7","f":"c","b":"d"}],"n":3}')
    assert.equal(d.u.length, 2); assert.equal(d.n, 8); assert.deepEqual(d.s, []); assert.deepEqual(d.p, { u1: [2, 5] })
    assert.equal(F.normalize("garbage").u.length, 0)
    assert.ok(F.inSet(d.u[0], ""))
})
test("Quizlet tab export", () => {
    const r = F.parse("term\tdefinition\nhouse\thuis\nto go\tgaan\r\n\r\nbad line\nempty\t\n")
    assert.equal(r.sets.length, 1); assert.equal(r.sets[0].name, "")
    assert.deepEqual(r.sets[0].cards, [{ f: "house", b: "huis" }, { f: "to go", b: "gaan" }])
    assert.equal(r.skipped, 2)
})
test("comma separated, quotes and line breaks", () => {
    const r = F.parse('"Hello, world",Hallo wereld\nwater,"the ""wet"" stuff"\n"two\nlines",x')
    assert.deepEqual(r.sets[0].cards, [{ f: "Hello, world", b: "Hallo wereld" }, { f: "water", b: 'the "wet" stuff' }, { f: "two lines", b: "x" }])
})
test("multiple choice blocks, sets and explanation", () => {
    const t = "# Geo\nFrance\tParis\n\n? Capital of Italy?\n* Rome\n- Milan\n- Naples\n- Turin\n! Rome has been the capital since 1871.\n\n# Bio\n? Bad one\n* only right\n"
    const r = F.parse(t)
    assert.deepEqual(r.sets.map(s => s.name), ["Geo", "Bio"])
    assert.equal(r.sets[0].cards.length, 2)
    assert.deepEqual(r.sets[0].cards[1], { f: "Capital of Italy?", b: "Rome", w: ["Milan", "Naples", "Turin"], x: "Rome has been the capital since 1871." })
    assert.equal(r.sets[1].cards.length, 0); assert.equal(r.skipped, 1)
})
test("import into a named set, no duplicates, migration safe", () => {
    const old = JSON.stringify({ p: { u1: [1, 3] }, u: [{ k: "u1", f: "house", b: "huis" }], n: 2 })
    const a = JSON.parse(F.importJson(old, "house\thuis\ncat\tkat\ndog\thond", "Dutch"))
    assert.equal(a.added, 3); assert.equal(a.skipped, 0); assert.equal(a.total, 4)   // house/huis exists only in the default set
    assert.deepEqual(a.sets, ["Dutch"]) 
    assert.deepEqual(a.data.s, [{ id: "s1", name: "Dutch" }])
    assert.deepEqual(a.data.p, { u1: [1, 3] })
    const again = JSON.parse(F.importJson(JSON.stringify(a.data), "cat\tkat", "dutch"))
    assert.equal(again.added, 0); assert.equal(again.data.s.length, 1)
    const def = JSON.parse(F.importJson(old, "house\thuis\nbird\tvogel", ""))
    assert.equal(def.added, 1); assert.equal(def.data.u[1].s, undefined); assert.equal(def.data.u[1].k, "u2")
})
test("export text and json round trip", () => {
    let d = JSON.parse(F.importJson("{}", "a\tb\n? Q\n* r\n- w1\n- w2\n! why\n# Two\nx\ty", ""))
    const txt = F.exportText(JSON.stringify(d.data))
    assert.equal(txt, "# My cards\na\tb\n\n? Q\n* r\n- w1\n- w2\n! why\n\n# Two\nx\ty\n")
    assert.equal(F.exportText(JSON.stringify(d.data), "s1"), "x\ty\n")
    const back = JSON.parse(F.importJson("{}", txt, ""))
    assert.equal(back.added, 3); assert.deepEqual(back.data.u.map(c => [c.f, c.b, c.s || ""]), [["a", "b", ""], ["Q", "r", ""], ["x", "y", "s1"]])
    const js = F.exportJson(JSON.stringify(d.data))
    const back2 = JSON.parse(F.importJson("{}", js, ""))
    assert.equal(back2.added, 3); assert.equal(back2.data.u[1].x, "why"); assert.equal(back2.data.s[0].name, "Two")
    assert.deepEqual(JSON.parse(F.setsJson(JSON.stringify(d.data))).map(s => s.n), [2, 1])
    assert.equal(F.exportText("{}"), "")
})
test("tabs and breaks inside cards are flattened on export", () => {
    const d = JSON.stringify({ u: [{ k: "u1", f: "a\tb", b: "c\nd" }], n: 2 })
    assert.equal(F.exportText(d), "a b\tc d\n")
})
test("quiz: plain card gets 4 distinct answers, same set first", () => {
    const pool = [1, 2, 3, 4, 5].map(i => ({ k: "u" + i, f: "q" + i, b: "a" + i }))
    const all = pool.concat([{ k: "o1", f: "of", b: "other" }])
    const rnd = seeded(), seenPos = new Set()
    for (let i = 0; i < 40; i++) {
        const it = D.quizItem(pool[0], pool, all, false, rnd)
        assert.equal(it.q, "q1"); assert.equal(it.opts.length, 4); assert.equal(new Set(it.opts).size, 4)
        assert.equal(it.opts[it.ans], "a1"); assert.ok(!it.opts.includes("other")); seenPos.add(it.ans)
    }
    assert.ok(seenPos.size >= 3)
    const fl = D.quizItem(pool[0], pool, all, true, rnd); assert.equal(fl.q, "a1"); assert.equal(fl.opts[fl.ans], "q1")
})
test("quiz: falls back to all cards, then fewer options, written questions keep their choices", () => {
    const one = [{ k: "u1", f: "q", b: "a" }], all = one.concat([{ k: "u2", f: "q2", b: "a2" }, { k: "u3", f: "q3", b: "A" }])
    const it = D.quizItem(one[0], one, all, false, seeded())
    assert.deepEqual(it.opts.slice().sort(), ["a", "a2"])   // "A" is the same text as "a"
    assert.equal(D.quizItem(one[0], one, one, false, seeded()), null)
    const mc = { k: "u9", f: "Which?", b: "yes", w: ["no", "maybe"], x: "because" }
    const m = D.quizItem(mc, [], [], false, seeded())
    assert.equal(m.opts.length, 3); assert.equal(m.opts[m.ans], "yes"); assert.equal(m.x, "because")
    assert.equal(D.quizSet(all, all, all, 2, false, seeded()).length, 2)
})

test("deleting the default set drops only its cards and their progress", () => {
    const u = [{ k: "u1", f: "a", b: "b" }, { k: "u2", f: "c", b: "d", s: "s1" }, { k: "u3", f: "e", b: "f", s: "" }]
    const r = F.dropDefault(u, { u1: [2, 5], u2: [1, 3], u3: [4, 9], e1: [1, 1] })
    assert.deepEqual(r.u.map(c => c.k), ["u2"]); assert.deepEqual(r.p, { u2: [1, 3], e1: [1, 1] })
    assert.equal(u.length, 3)
})

const S = load("FlashcardsSets")
const cardsAll = [{ k: "u1", f: "a", b: "1" }, { k: "u2", f: "b", b: "2", s: "s1" }, { k: "u3", f: "c", b: "3", s: "s2" }, { k: "u4", f: "d", b: "4", s: "s2" }]
test("several sets: encoding and union of their cards", () => {
    assert.equal(S.encode(["s1", "", "s1"]), "+s1,~")
    assert.deepEqual(S.decode("+s1,~"), ["s1", ""])
    assert.deepEqual(S.decode("s1"), []); assert.ok(!S.isMulti("*")); assert.ok(S.isMulti("+s1,s2"))
    assert.deepEqual(S.cardsIn(cardsAll, "+s1,s2").map(c => c.k), ["u2", "u3", "u4"])
    assert.deepEqual(S.cardsIn(cardsAll, "+~,s2").map(c => c.k), ["u1", "u3", "u4"])
    assert.deepEqual(S.cardsIn(cardsAll, "*").length, 4)
    assert.deepEqual(S.cardsIn(cardsAll, "s2").map(c => c.k), ["u3", "u4"])
    assert.deepEqual(S.cardsIn(cardsAll, "").map(c => c.k), ["u1"])
    assert.equal(S.count(cardsAll, "+s1,s2"), 3)
})
test("several sets: toggling and choice", () => {
    assert.deepEqual(S.toggle([], "s1"), ["s1"]); assert.deepEqual(S.toggle(["s1", ""], ""), ["s1"])
    assert.equal(S.normalizeChoice([]), ""); assert.equal(S.normalizeChoice(["s2"]), "s2"); assert.equal(S.normalizeChoice(["", "s2"]), "+~,s2")
})
test("several sets: saved choice drops deleted sets and survives garbage", () => {
    const raw = S.saveSel("+s1,~,s9")
    assert.equal(S.loadSel(raw, ["", "s1", "s2"]), "+s1,~")
    assert.equal(S.loadSel(raw, ["", "s2"]), "")          // only one left: not a multi choice any more
    assert.equal(S.loadSel("nonsense", [""]), ""); assert.equal(S.loadSel(undefined, [""]), "")
    assert.equal(S.loadSel(S.saveSel("s1"), ["", "s1"]), "")
})
test("several sets: quiz built from the union only uses those cards", () => {
    const cs = "+s1,s2", src = S.cardsIn(cardsAll, cs)
    const q = D.quizSet(src, src, cardsAll, 99, false, seeded())
    assert.deepEqual(q.map(x => x.k).sort(), ["u2", "u3", "u4"])
})
