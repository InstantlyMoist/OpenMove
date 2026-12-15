const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const Q = load("QuoteImport")

const clip = [
"Excuse Me While I Disappear: Tales of Midlife Mayhem (Notaro, Laurie)",
"- Your Highlight on page 91 | Location 1079-1080 | Added on Sunday, June 29, 2025 11:01:01 AM",
"",
"The brilliance of growing older is that with each passing day, you lose an equivalent amount of fear.",
"==========",
"Junie B. Jones #7: Junie B. Jones Loves Handsome Warren  ",
"- Your Highlight on page 15 | Location 182-183 | Added on Friday, July 18, 2025 8:13:55 AM",
"",
"Just then, I heard a different voice. “JUNIE B. JONES! WHAT DO YOU THINK YOU ARE DOING?”",
"==========",
"1984 (Orwell, George)",
"- Your Highlight on page 4 | Location 116-117 | Added on Sunday, August 17, 2025 12:26:59 PM",
"",
"Either the future would resemble the present, in which case it would not listen to him: or it would be different from it, and his predicament would be meaningless.",
"==========",
"1984 (Orwell, George)",
"- Your Highlight on page 9 | Location 277-278 | Added on Sunday, August 17, 2025 10:34:22 PM"].join("\n")

test("Kindle clippings: truncated entry skipped, authors flipped", () => {
    const r = Q.parse(clip)
    assert.equal(r.length, 3)
    assert.deepEqual(r[0], { t: "The brilliance of growing older is that with each passing day, you lose an equivalent amount of fear.", a: "Laurie Notaro", b: "Excuse Me While I Disappear: Tales of Midlife Mayhem" })
    assert.equal(r[1].a, ""); assert.equal(r[1].b, "Junie B. Jones #7: Junie B. Jones Loves Handsome Warren")
    assert.equal(r[2].a, "George Orwell"); assert.equal(r[2].b, "1984")
})
test("BOM, CRLF, other languages, notes and bookmarks", () => {
    const t = "﻿" + clip.replace(/\n/g, "\r\n") + "\r\n==========\r\nDune (Herbert, Frank)\r\n- Ihre Markierung bei Position 5\r\n\r\nFear is the mind-killer.\r\n==========\r\nDune (Herbert, Frank)\r\n- Your Note on page 2\r\n\r\nmy note\r\n==========\r\nDune (Herbert, Frank)\r\n- Your Bookmark on page 3\r\n\r\n"
    const r = Q.parse(t)
    assert.equal(r.length, 4)
    assert.equal(r[3].t, "Fear is the mind-killer."); assert.equal(r[3].a, "Frank Herbert")
    assert.ok(!r.some(q => q.t === "my note"))
})
test("duplicates and contained highlights", () => {
    const e = (t, b) => b + " (A, B)\n- Your Highlight on page 1\n\n" + t
    const r = Q.parse([e("It was a bright cold day in April", "X"), e("It was a bright cold day in April, and the clocks were striking thirteen.", "X"), e("It was a bright cold day in April", "X"), e("It was a bright cold day in April", "Y")].join("\n==========\n"))
    assert.equal(r.length, 2)
    assert.deepEqual(r.map(q => q.b), ["X", "Y"])
    assert.ok(r[0].t.endsWith("thirteen."))
})
test("plain text format", () => {
    const r = Q.parse("Be yourself.\n— Oscar Wilde\n\n“Two lines\nof a quote”\n- Jane Austen, Emma\n\nNo author here.\n\n\n  \nLast one\n– Someone, Some Book")
    assert.deepEqual(r, [
        { t: "Be yourself.", a: "Oscar Wilde", b: "" },
        { t: "Two lines of a quote", a: "Jane Austen", b: "Emma" },
        { t: "No author here.", a: "", b: "" },
        { t: "Last one", a: "Someone", b: "Some Book" }])
})
test("merge never duplicates and counts", () => {
    const a = Q.merge([], Q.parse(clip)); assert.equal(a.added, 3)
    const b = Q.merge(a.list, Q.parse(clip)); assert.equal(b.added, 0); assert.equal(b.list.length, 3)
    const c = JSON.parse(Q.mergeJson(JSON.stringify(a.list), "Brand new.\n— Me")); assert.equal(c.added, 1); assert.equal(c.list.length, 4)
    assert.deepEqual(Q.load("garbage"), [])
})
test("authorName", () => {
    assert.equal(Q.authorName("Orwell, George"), "George Orwell")
    assert.equal(Q.authorName("Plato"), "Plato")
    assert.equal(Q.authorName("Smith, John; Doe, Jane"), "John Smith & Jane Doe")
})
test("pick: both is the built-in sequence without user quotes", () => {
    const bi = [["a", "A", "1"], ["b", "B", "2"], ["c", "C", "3"]], d = new Date(2026, 2, 5)
    const day = Q.dayOf(d)
    assert.equal(Q.pick(bi, [], "both", d).t, bi[day % 3][0])
    assert.equal(Q.pick(bi, [], "mine", d).t, bi[day % 3][0])
    const u = [{ t: "u1", a: "", b: "" }, { t: "u2", a: "", b: "" }]
    assert.ok(u.includes(Q.pick(bi, u, "mine", d)))
    assert.equal(Q.pick(bi, u, "builtin", d).t, bi[day % 3][0])
    const seen = new Set(); for (let i = 0; i < 5; i++) seen.add(Q.pick(bi, u, "both", new Date(2026, 0, 1 + i)).t)
    assert.ok(seen.has("u1") || seen.has("u2"))
    assert.equal(Q.byline({ t: "x", a: "George Orwell", b: "1984" }), "1984, George Orwell")
})
