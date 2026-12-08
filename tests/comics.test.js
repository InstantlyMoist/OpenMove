const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const C = load("ComicsLib")
const S = load("SheetLib")

// Build a w x h grayscale grid: white page with black rectangles (x, y, w, h) drawn as panel art.
function page(w, h, blocks) {
    const g = new Uint8Array(w * h).fill(255)
    for (const [x, y, bw, bh] of blocks) for (let yy = y; yy < y + bh; yy++) for (let xx = x; xx < x + bw; xx++) g[yy * w + xx] = 0
    return g
}

test("natural order puts page 2 before page 10", () => {
    assert.deepEqual(C.sortNatural(["p10.jpg", "p2.jpg", "P1.jpg"]), ["P1.jpg", "p2.jpg", "p10.jpg"])
    assert.deepEqual(C.pageNames(["b/10.png", "__MACOSX/x.png", "a/2.png", "readme.txt", ".hidden.png"]), ["a/2.png", "b/10.png"])
})

test("comic files and titles", () => {
    assert.equal(C.isComicFile("Story_01.CBZ"), true)
    assert.equal(C.isComicFile("notes.txt"), false)
    assert.equal(C.title("Golden_Age__01.cbr"), "Golden Age 01")
})

test("manga is detected from the path", () => {
    assert.equal(C.isMangaPath("/home/root/rmshell/comics/Manga/vol1.cbz"), true)
    assert.equal(C.isMangaPath("/home/root/rmshell/comics/Donald Duck 12.cbz"), false)
})

test("progress is stored per book and merges", () => {
    let m = C.parseProgress("not json")
    assert.deepEqual(m, {})
    m = C.withProgress(m, "a.cbz", { page: 4 })
    m = C.withProgress(m, "a.cbz", { rtl: true })
    assert.deepEqual(C.progressFor(m, "a.cbz"), { page: 4, rtl: true })
    assert.deepEqual(C.progressFor(m, "b.cbz"), { page: 0 })
})

test("clamp keeps a page index in range", () => {
    assert.equal(C.clampPage(-3, 5), 0)
    assert.equal(C.clampPage(9, 5), 4)
    assert.equal(C.clampPage(2, 0), 0)
})

test("panels: two stacked panels with a white gutter", () => {
    const w = 100, h = 200
    const g = page(w, h, [[10, 10, 80, 80], [10, 110, 80, 80]])
    const p = C.findPanels(g, w, h, {})
    assert.equal(p.length, 2)
    assert.ok(p[0].y < p[1].y, "top panel first")
})

test("panels: right to left reading order for manga", () => {
    const w = 200, h = 100
    const g = page(w, h, [[10, 10, 80, 80], [110, 10, 80, 80]])
    const ltr = C.findPanels(g, w, h, { rtl: false })
    const rtl = C.findPanels(g, w, h, { rtl: true })
    assert.equal(ltr.length, 2)
    assert.ok(ltr[0].x < ltr[1].x)
    assert.ok(rtl[0].x > rtl[1].x)
})

test("a page with no gutters is one panel", () => {
    const w = 60, h = 60
    const g = page(w, h, [[0, 0, 60, 60]])
    assert.equal(C.findPanels(g, w, h, {}).length, 1)
})

test("stepPanel moves through the panels of a page and on to the next page", () => {
    const counts = [2, 1, 3]
    assert.deepEqual(C.stepPanel(0, 0, 1, counts), { page: 0, panel: 1 })
    assert.deepEqual(C.stepPanel(0, 1, 1, counts), { page: 1, panel: 0 })
    assert.deepEqual(C.stepPanel(1, 0, 1, counts), { page: 2, panel: 0 })
    assert.deepEqual(C.stepPanel(2, 0, -1, counts), { page: 1, panel: 0 })
    assert.equal(C.stepPanel(2, 2, 1, counts), null)
})

test("sheet set lists: toggle, reorder, add and remove", () => {
    let s = S.parseSets("")
    s = S.addSet(s, "Sunday")
    s = S.toggleInSet(s, "Sunday", "hymn.pdf")
    s = S.toggleInSet(s, "Sunday", "anthem.pdf")
    s = S.moveInSet(s, "Sunday", 1, -1)
    assert.deepEqual(s.Sunday, ["anthem.pdf", "hymn.pdf"])
    s = S.toggleInSet(s, "Sunday", "anthem.pdf")
    assert.deepEqual(s.Sunday, ["hymn.pdf"])
    assert.deepEqual(S.removeSet(s, "Sunday"), {})
})

test("sheet view: page turns and the two-page spread", () => {
    assert.deepEqual(S.stepView("page", { page: 0, part: 0 }, 1, 3, () => 1), { page: 1, part: 0 })
    assert.equal(S.stepView("page", { page: 2, part: 0 }, 1, 3, () => 1), null)
    assert.deepEqual(S.stepView("width", { page: 0, part: 0 }, 1, 2, () => 2), { page: 0, part: 1 })
    assert.deepEqual(S.stepView("width", { page: 0, part: 1 }, 1, 2, () => 2), { page: 1, part: 0 })
    assert.deepEqual(S.stepView("width", { page: 1, part: 0 }, -1, 2, () => 2), { page: 0, part: 1 })
})
