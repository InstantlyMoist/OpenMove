const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const B = load("BooksLib")

// How many lines a page really needs: wrap at `cpl` columns like a text box does (words at spaces, CJK anywhere).
function linesNeeded(page, cpl, wide) {
    let total = 0
    for (const para of page.split("\n\n")) {
        let lw = 0, n = 1
        for (const m of para.matchAll(/[⺀-鿿＀-｠]|[^\s⺀-鿿＀-｠]+|\s/g)) {
            const t = m[0]
            if (t === "\n") { n++; lw = 0; continue }
            if (/^\s$/.test(t)) { if (lw) lw += 1; continue }
            const w = /[⺀-鿿＀-｠]/.test(t) ? wide : t.length
            if (lw && lw + w > cpl) { n++; lw = w } else lw += w
        }
        total += n + 1
    }
    return total - 1
}
const en = Array.from({ length: 400 }, (_, i) => "word" + (i % 7) + (i % 11 ? "" : " longerword")).join(" ")
const zh = "世界上有很多不可思議的消失，有的是一個人，有的是一羣人，甚至有整個帝國的消失，更奇的是，死人也會突然消失。".repeat(30)

test("pages never need more lines than fit (English)", () => {
    const text = [en, en.slice(0, 900), en].join("\n\n")
    for (const p of B.paginate(text, 5000, 40, 12)) assert.ok(linesNeeded(p, 40, 2) <= 12, p)
})
test("pages never need more lines than fit (Chinese, no spaces)", () => {
    const text = [zh, "消失", zh].join("\n\n")
    const pages = B.paginate(text, 5000, 40, 12)
    assert.ok(pages.length > 5)
    for (const p of pages) { assert.ok(linesNeeded(p, 40, 2) <= 12, p); assert.ok(!/ /.test(p), "no spaces added between CJK") }
})
// The pages, put back together, are exactly the text: same characters, spaces, line breaks and paragraphs.
// A page boundary inside a paragraph stands where a space (or nothing, between CJK characters) was.
function rejoin(pages, text) {
    let out = pages[0]
    for (let i = 1; i < pages.length; i++) {
        const at = text.indexOf(pages[i], out.length)
        assert.ok(at >= 0, "page " + i + " is not in the text")
        const between = text.slice(out.length, at)
        assert.ok(/^(\n\n| |\n|)$/.test(between), "unexpected gap " + JSON.stringify(between))
        out += between + pages[i]
    }
    return out
}
test("pages put back together are the exact text (English, Chinese, mixed)", () => {
    const texts = [
        [en.slice(0, 700), zh.slice(0, 300), "Hello 世界 again"].join("\n\n"),
        ["　　" + zh.slice(0, 200), "　　「你好。」他說。", "　　" + zh.slice(0, 120)].join("\n\n"),
        "First line\nsecond line\n\n" + en.slice(0, 500) + "\nlast line",
    ]
    for (const text of texts)
        for (const [w, l] of [[30, 8], [41, 12], [60, 24]])
            assert.equal(rejoin(B.paginate(text, 5000, w, l), text), text)
})
test("paragraph indents (ideographic spaces) get no spaces added", () => {
    assert.deepEqual(B.paginate("　　他說：「好。」\n\n　　她笑了。", 5000, 40, 12), ["　　他說：「好。」\n\n　　她笑了。"])
})
test("a single line break counts as a line", () => {
    // 3 lines of text + 1 gap line = 4: fits in 4 lines, not in 3
    assert.equal(B.paginate("a\nb\n\nc", 5000, 40, 4).length, 1)
    assert.equal(B.paginate("a\nb\n\nc", 5000, 40, 3).length, 2)
})
test("the character cap still splits pages", () => {
    for (const p of B.paginate(en, 300, 1000, 1000)) assert.ok(p.length <= 300)
})

// Tables: rows "\x1E" + cells joined by "\x1F" ("\x1D" for a header row)
const row = (head, ...cells) => (head ? "\x1D" : "\x1E") + cells.join("\x1F")
// lines a page needs: text lines and gaps, each row its tallest cell + 0.5 (cell width w / columns - 2)
function pageLines(p, w) {
    let used = 0
    const parts = p.split("\n\n")
    parts.forEach((q, i) => {
        if (B.isRow(q)) {
            const r = B.parseRow(q)
            used += Math.max(...r.cells.map(c => linesNeeded(B.plain(c), w / r.cells.length - 2, 2))) + 0.5
            if (!(i + 1 < parts.length && B.isRow(parts[i + 1]))) used += 1
        } else used += linesNeeded(B.plain(q), w, 2) + 1
    })
    return used - 1
}
// every column's words, in order, over all rows of all pages
function columnWords(pages) {
    const cols = []
    for (const p of pages) for (const q of p.split("\n\n")) if (B.isRow(q))
        B.parseRow(q).cells.forEach((c, i) => { cols[i] = (cols[i] || []).concat(B.plain(c).split(/\s+/).filter(Boolean)) })
    return cols
}
test("table rows: pages fit, rows split only where needed, every column keeps its words in order", () => {
    const rows = [row(true, "In Scope", "Out of Scope")]
    for (let i = 0; i < 20; i++) rows.push(row(false, "Implementing agile approaches at a project or team level " + i, "short " + i))
    const text = ["Intro paragraph.", ...rows, "After the table."].join("\n\n")
    const pages = B.paginate(text, 5000, 40, 12, undefined, 1)
    assert.ok(pages.length > 2)
    for (const p of pages) assert.ok(pageLines(p, 40) <= 12, JSON.stringify(p))
    assert.deepEqual(columnWords(pages), columnWords([rows.join("\n\n")]))
    assert.ok(pages[0].startsWith("Intro paragraph.") && pages[pages.length - 1].endsWith("After the table."))
})
test("a row taller than a page is split over pages", () => {
    const long = Array.from({ length: 120 }, (_, i) => "w" + i).join(" ")
    const text = ["Before.", row(false, long, "x"), "After."].join("\n\n")
    const pages = B.paginate(text, 5000, 40, 12, undefined, 1)
    assert.ok(pages.length >= 4)
    for (const p of pages) assert.ok(pageLines(p, 40) <= 12, JSON.stringify(p))
    assert.deepEqual(columnWords(pages)[0], long.split(" "))
})
test("italics and links that run over a page break are closed and opened again", () => {
    const t = "\uE000" + Array.from({ length: 60 }, (_, i) => "it" + i).join(" ") + "\uE001 then \uE0047\uE005" + Array.from({ length: 60 }, (_, i) => "ln" + i).join(" ") + "\uE006 end"
    const pages = B.paginate(t, 5000, 40, 6)
    assert.equal(pages.length, 3)
    for (const p of pages) {
        const st = B.markState(p)
        assert.deepEqual([st.i, st.b, st.l], [0, 0, null], "every page ends with its styles closed: " + JSON.stringify(p))
    }
    assert.equal(B.plain(pages.join(" ")).replace(/\s+/g, " "), B.plain(t))
    assert.ok(pages.some(p => p.startsWith("\uE0047\uE005ln")), "a page starts inside the link, with the link open")
})
test("styled text and plain text", () => {
    const t = "a \uE000b\uE001 <c> & \uE0043\uE005d\uE006 \uE004\uE005web\uE006\uE0079\uE005\n\ne \uE002f"
    assert.equal(B.styled(t, "blue"), 'a <i>b</i> &lt;c&gt; &amp; <font color="blue">d</font> <font color="blue">web</font><br><br>e <b>f</b>')
    // plain: "a b <c> & d web\n\ne f"; d is character 10, "web" 12-14
    assert.deepEqual([0, 2, 9, 10, 11, 12, 14, 15].map(i => B.linkAt(t, i)), ["", "", "", "3", "", "web", "web", ""])
    assert.equal(B.plain(t), "a b <c> & d web\n\ne f")
    assert.equal(B.findAnchor(["x", "y\uE0079\uE005"], 9), 1)
    assert.equal(B.findAnchor(["x"], 9), -1)
})
test("blocks: text and tables apart, rows of one table together", () => {
    const b = B.blocks(["a", "b", row(true, "h1", "h2"), row(false, "x", ""), "c"].join("\n\n"))
    assert.deepEqual(b, [{ s: "a\n\nb" }, { rows: [{ head: true, cells: ["h1", "h2"] }, { head: false, cells: ["x", ""] }] }, { s: "c" }])
})
test("charAt finds the tapped character (lines, paragraphs, wrapping)", () => {
    const t = "aaa bbb ccc\n\ndd eee"          // width 8: "aaa bbb" / "ccc" / gap / "dd eee"
    assert.equal(B.charAt(t, 0, 0, 8, 10), 0)
    assert.equal(B.charAt(t, 5, 5, 8, 10), 4)       // bbb
    assert.equal(B.charAt(t, 1, 12, 8, 10), 8)      // ccc on line 2
    assert.equal(B.charAt(t, 4, 31, 8, 10), 16)     // eee on line 4 (line 3 is the gap)
    assert.equal(B.charAt("世界你好", 5, 1, 40, 10), 2)  // CJK: 2 columns per character
})
test("a table's first row is not left alone at the bottom of a page", () => {
    // filler of 1 to 12 lines: the header row lands on every line of the page
    for (let k = 1; k <= 120; k++) {
        const filler = Array.from({ length: k }, () => "word").join(" ")
        const text = [filler, row(true, "In Scope", "Out of Scope"), row(false, "aaaa bbbb cccc dddd eeee ffff gggg", "i j"), row(false, "k", "l")].join("\n\n")
        const pages = B.paginate(text, 5000, 40, 12, undefined, 1)
        for (const p of pages) {
            const parts = p.split("\n\n")
            if (B.isRow(parts[parts.length - 1]) && B.parseRow(parts[parts.length - 1]).head) assert.fail("header row alone at a page end: " + JSON.stringify(pages))
            assert.ok(pageLines(p, 40) <= 12)
        }
    }
})
test("samePlace finds the same text after a re-split", () => {
    const text = Array.from({ length: 300 }, (_, i) => "Paragraph " + i + " has some words in it to fill the lines of a page.").join("\n\n")
    const a = B.paginate(text, 5000, 30, 12), b = B.paginate(text, 5000, 22, 9)
    for (const pg of [0, 5, 17, a.length - 1]) {
        const head = B.plain(a[pg]).slice(0, 13), j = B.samePlace(a, pg, b)   // e.g. "Paragraph 51 "
        assert.ok(B.plain(b[j]).includes(head), "page " + pg + " starts with " + head + ", not on new page " + j)
    }
    assert.equal(B.samePlace(a, 0, b), 0)
})
