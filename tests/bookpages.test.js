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
