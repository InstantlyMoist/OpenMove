const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const B = load("BooksLib")

// How many lines a page really needs: wrap at `cpl` columns like a text box does (words at spaces, CJK anywhere).
function linesNeeded(page, cpl, wide) {
    let total = 0
    for (const para of page.split("\n\n")) {
        let lw = 0, n = 1
        for (const m of para.matchAll(/[⺀-鿿＀-｠]|\S+|\s/g)) {
            const t = m[0]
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
test("mixed text keeps every character, in order", () => {
    const text = [en.slice(0, 700), zh.slice(0, 300), "Hello 世界 again"].join("\n\n")
    const strip = s => s.replace(/\s+/g, "")
    assert.equal(strip(B.paginate(text, 5000, 30, 8).join("")), strip(text))
})
test("the character cap still splits pages", () => {
    for (const p of B.paginate(en, 300, 1000, 1000)) assert.ok(p.length <= 300)
})
