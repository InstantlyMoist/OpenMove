const test = require("node:test")
const assert = require("node:assert/strict")
const { execFileSync, spawnSync } = require("node:child_process")
const path = require("node:path")
const { load, QML_DIR } = require("./run.js")
const B = load("BrowserLib")

test("classify: gopher and gemini addresses open as they are", () => {
    assert.deepEqual(B.classify("gopher://gopher.floodgap.com/", "duckduckgo"), { url: "gopher://gopher.floodgap.com/", search: false })
    assert.deepEqual(B.classify("gemini://geminiprotocol.net/", "duckduckgo"), { url: "gemini://geminiprotocol.net/", search: false })
})
test("classify: addresses, bare domains and search words", () => {
    assert.deepEqual(B.classify("https://example.org/a?b=1", "duckduckgo"), { url: "https://example.org/a?b=1", search: false })
    assert.deepEqual(B.classify("example.org", "duckduckgo"), { url: "https://example.org", search: false })
    assert.deepEqual(B.classify("en.wikipedia.org/wiki/E_Ink", "duckduckgo"), { url: "https://en.wikipedia.org/wiki/E_Ink", search: false })
    assert.deepEqual(B.classify("192.168.1.1/login", "duckduckgo"), { url: "https://192.168.1.1/login", search: false })
    assert.equal(B.classify("e ink display", "duckduckgo").url, "https://html.duckduckgo.com/html/?q=e+ink+display")
    assert.equal(B.classify("octopus", "duckduckgo").search, true)
    assert.equal(B.classify("octopus", "wikipedia").url.indexOf("https://en.wikipedia.org/w/api.php?"), 0)
    assert.equal(B.classify("javascript:alert(1)", "duckduckgo").url, "")
    assert.equal(B.classify("   ", "duckduckgo").url, "")
})

test("search urls round trip to the typed query", () => {
    const u = B.searchUrl("duckduckgo", "café & tea")
    assert.equal(B.queryOf(u), "café & tea")
    assert.equal(B.shortUrl(u), "Search: café & tea")
    assert.equal(B.shortUrl("https://www.example.org/x/"), "example.org/x")
    assert.equal(B.host("https://www.example.org/x"), "example.org")
})

test("history: back, forward, and a new page drops the forward pages", () => {
    let n = B.newNav()
    n = B.navPush(n, { url: "a" }); n = B.navPush(n, { url: "b" }); n = B.navPush(n, { url: "c" })
    assert.equal(B.navCur(n).url, "c")
    n = B.navBack(B.navBack(n))
    assert.equal(B.navCur(n).url, "a")
    assert.equal(B.canBack(n), false)
    assert.equal(B.canFwd(n), true)
    n = B.navFwd(n)
    n = B.navPush(n, { url: "d" })
    assert.deepEqual(n.stack.map(e => e.url), ["a", "b", "d"])
    assert.equal(B.canFwd(n), false)
    n = B.navSet(n, { pg: 3 })
    assert.equal(B.navCur(n).pg, 3)
})

test("bookmarks and recent history: toggle, dedupe, caps, bad data", () => {
    let b = B.emptyStore().bookmarks
    assert.ok(b.length >= 6)
    assert.ok(B.hasBookmark(b, "https://wiby.me/"))
    b = B.toggleBookmark(b, { title: "X", url: "https://x.example/" })
    assert.equal(b[0].url, "https://x.example/")
    b = B.toggleBookmark(b, { title: "X", url: "https://x.example/" })
    assert.equal(B.hasBookmark(b, "https://x.example/"), false)
    let h = []
    for (let i = 0; i < 150; i++) h = B.addRecent(h, { title: "t" + i, url: "https://e.org/" + i })
    assert.equal(h.length, 100)
    h = B.addRecent(h, { title: "again", url: "https://e.org/120" })
    assert.equal(h[0].title, "again")
    assert.equal(h.filter(e => e.url === "https://e.org/120").length, 1)
    const s = B.parseStore(B.serializeStore({ bookmarks: b, history: h }))
    assert.equal(s.history.length, 100)
    assert.deepEqual(B.parseStore("not json").bookmarks, B.DEFAULT_BOOKMARKS)
    assert.deepEqual(B.parseStore('{"bookmarks":[{"url":"javascript:1"},{"title":"ok","url":"https://ok.org/"}]}').bookmarks, [{ title: "ok", url: "https://ok.org/" }])
})

const form = (method, extra) => ({
    action: "https://portal.example/login", method,
    fields: [
        { name: "token", kind: "hidden", value: "a b&c" },
        { name: "user", kind: "text", value: "" },
        { name: "pw", kind: "password", value: "" },
        { name: "plan", kind: "select", value: "free", options: [{ v: "free", t: "Free" }, { v: "fast", t: "Fast" }] },
        { name: "terms", kind: "checkbox", value: "yes", checked: false },
        { name: "news", kind: "checkbox", value: "1", checked: true },
        { name: "go", kind: "submit", value: "Connect" },
        { name: "other", kind: "submit", value: "Cancel" }
    ].concat(extra || [])
})

test("forms: POST body has hidden fields, typed values, select default, ticked boxes and only the pressed button", () => {
    const f = form("post")
    const v = B.initialValues(f)
    assert.equal(v[3], "free")
    assert.equal(v[4], false)
    assert.equal(v[5], true)
    v[1] = "room 412"; v[2] = "p&ss=wörd!"; v[4] = true
    const r = B.encodeForm(f, v, 6)
    assert.equal(r.method, "post")
    assert.equal(r.url, "https://portal.example/login")
    assert.equal(r.body, "token=a+b%26c&user=room+412&pw=p%26ss%3Dw%C3%B6rd%21&plan=free&terms=yes&news=1&go=Connect")
})

test("forms: unticked boxes are left out, untouched fields use their defaults", () => {
    const f = form("post")
    const v = B.initialValues(f)
    v[5] = false
    assert.equal(B.encodeForm(f, v, -1).body, "token=a+b%26c&user=&pw=&plan=free")
    assert.equal(B.encodeForm(f, {}, 7).body, "token=a+b%26c&user=&pw=&plan=free&news=1&other=Cancel")
})

test("forms: GET puts the fields in the query and replaces the action's own query", () => {
    const f = form("get"); f.action = "https://portal.example/go?old=1#top"
    const r = B.encodeForm(f, { 1: "x y", 3: "fast" }, 6)
    assert.equal(r.method, "get")
    assert.equal(r.url, "https://portal.example/go?token=a+b%26c&user=x+y&pw=&plan=fast&news=1&go=Connect")
    assert.equal(r.body, "")
})

test("forms: radio buttons switch within their group only", () => {
    const f = { action: "https://e.org/", method: "post", fields: [
        { name: "size", kind: "radio", value: "s", checked: true }, { name: "size", kind: "radio", value: "l", checked: false },
        { name: "color", kind: "radio", value: "r", checked: true } ] }
    const v = B.pickRadio(f, B.initialValues(f), 1)
    assert.deepEqual([v[0], v[1], v[2]], [false, true, true])
    assert.equal(B.encodeForm(f, v, -1).body, "size=l&color=r")
})

test("pageBreaks: whole lines per page, nothing cut", () => {
    const lines = []
    for (let i = 0; i < 25; i++) lines.push([i * 40, i * 40 + 40, Math.floor(i / 5)])
    const pages = B.pageBreaks(lines, 450)             // 11 lines of 40 px fit
    assert.equal(pages.length, 3)
    assert.deepEqual(pages[0], { start: 0, end: 440, block: 0 })
    assert.equal(pages[1].start, 440)
    assert.equal(pages[2].end, 1000)
    assert.equal(B.pageAt(pages, 441), 1)
    assert.equal(B.pageAt(pages, 0), 0)
})

test("pageBreaks: gaps between blocks are skipped, tall items get their own page, empty input is one page", () => {
    const lines = [[0, 40, 0], [60, 100, 1], [120, 1500, 2], [1520, 1560, 3]]
    const pages = B.pageBreaks(lines, 600)
    assert.deepEqual(pages.map(p => p.start), [0, 120, 1520])
    assert.equal(B.pageBreaks([], 600).length, 1)
})

// The C++ parser, built and run in the Lima VM (skipped where there is no VM).
const R = path.join(__dirname, "..")
const hasVm = spawnSync("limactl", ["list", "--quiet"], { encoding: "utf8" }).stdout?.includes("rmbuild")
const parse = (args) => execFileSync(path.join(__dirname, "browser-parse.sh"), args, { encoding: "utf8" })

test("C++ parser: demo article keeps the text, drops nav/footer/aside/cookie banner", { skip: !hasVm }, () => {
    const out = parse(["--base", "https://example.org/a/b", path.join(QML_DIR, "browser", "demo.html")])
    assert.match(out, /"type":"h1"/)
    assert.match(out, /Tiny capsules/)
    assert.match(out, /"type":"quote"/)
    assert.match(out, /"type":"tr"/)
    assert.match(out, /"type":"pre"/)
    assert.match(out, /L1 https:\/\/example\.org\/maker\/guide/)
    assert.doesNotMatch(out, /cookies|Privacy|Related|Ten phones/)
    const full = parse(["--full", "--base", "https://example.org/a/b", path.join(QML_DIR, "browser", "demo.html")])
    assert.match(full, /Privacy/)
})

test("C++ parser: a login page keeps its form in reader mode", { skip: !hasVm }, () => {
    const out = parse(["--base", "https://portal.example/start", path.join(QML_DIR, "browser", "portal.html")])
    assert.match(out, /forms: 1/)
    assert.match(out, /FORM 0 post https:\/\/portal\.example\/login/)
    assert.match(out, /"kind":"password"/)
    assert.match(out, /"kind":"select"/)
    assert.match(out, /"label":"I accept the terms of use"/)
    assert.match(out, /"kind":"submit"/)
    assert.doesNotMatch(out, /"name":"token"/)             // hidden fields are not shown, they are sent
})

test("C++ parser: DuckDuckGo results are unwrapped", { skip: !hasVm }, () => {
    const out = parse(["--search", path.join(QML_DIR, "browser", "search.html")])
    assert.match(out, /"href":"https:\/\/www\.eink\.com\/"/)
    assert.doesNotMatch(out, /duckduckgo\.com\/l\//)
})

test("C++ parser: a Gopher menu (prose, art, links, search, web and binary items)", { skip: !hasVm }, () => {
    const out = parse(["--gopher", "--base", "gopher://example.org/", path.join(__dirname, "fixtures", "small-menu.gopher")])
    assert.match(out, /\{"text":"Welcome to the test hole\. This line is long prose that should wrap at words on the small screen of the tablet\.","type":"p"\}/)
    assert.match(out, /\{"text":"  _____  \\n \|_____\| art","type":"pre"\}/)
    assert.match(out, /L0 gopher:\/\/example\.org\/1\/phlog/)
    assert.match(out, /L1 gopher:\/\/example\.org:7070\/0\/about\.txt/)
    assert.match(out, /L2 gopher:\/\/other\.example\/7\/search/)
    assert.match(out, /L3 https:\/\/example\.com\/page/)
    assert.match(out, /A binary file  <i>\(file, can't be opened here\)<\/i>/)
    assert.match(out, /links: 4/)
})

test("C++ parser: a Gemini page (headings, links resolved, list, quote, preformatted, no emoji)", { skip: !hasVm }, () => {
    const out = parse(["--gemini", "--base", "gemini://capsule.example/dir/index.gmi", path.join(__dirname, "fixtures", "small-page.gmi")])
    assert.match(out, /title: Hello capsule/)
    assert.match(out, /\{"text":"Hello capsule","type":"h1"\}/)
    assert.match(out, /\{"text":"Some text &amp; more\.","type":"p"\}/)
    assert.match(out, /L0 gemini:\/\/capsule\.example\/next\.gmi/)
    assert.match(out, /L1 gemini:\/\/other\.example\//)
    assert.match(out, /L2 https:\/\/example\.com\//)
    assert.match(out, /L3 gemini:\/\/capsule\.example\/dir\/plain\.gmi/)
    assert.match(out, /A web page<\/a>  <i>\(example\.com\)<\/i>/)
    assert.match(out, /\{"text":"a list item","type":"li"\}/)
    assert.match(out, /\{"text":"a quote","type":"quote"\}/)
    assert.match(out, /\{"text":"Sub","type":"h2"\}/)
    assert.match(out, /\{"text":"  \/\\\\_\/\\\\\\n \( o\.o \)","type":"pre"\}/)
})
