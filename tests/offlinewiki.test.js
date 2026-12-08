const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const W = load("OfflineWiki")

const SEARCH_XML = `<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0"
     xmlns:opensearch="http://a9.com/-/spec/opensearch/1.1/"
     xmlns:atom="http://www.w3.org/2005/Atom">
  <channel>
    <title>Search: linux</title>
    <link>/search?pattern=linux&amp;&amp;format=xml&amp;start=0&amp;pageLength=25</link>
    <description>Search result for linux</description>
    <opensearch:totalResults>471</opensearch:totalResults>
    <opensearch:startIndex>0</opensearch:startIndex>
    <opensearch:itemsPerPage>25</opensearch:itemsPerPage>
    <item>
      <title>Hardened linux</title>
      <link>/content/alpine/Hardened_linux</link>
        <description>.../<b>linux</b>-lts), gather &lt;b&gt;linux&lt;/b&gt; &amp; patches......</description>
        <book>
          <title>Alpine Linux Wiki</title>
        </book>
    </item>
    <item>
      <title>Kernels</title>
      <link>/content/alpine/Kernels</link>
        <description><b>linux</b>-stable, the kernel for Alpine <b>Linux</b>.</description>
    </item>
  </channel>
</rss>`

const CATALOG_XML = `<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <entry>
    <title>Alpine Linux Wiki</title>
    <link type="text/html" href="/content/alpine" />
  </entry>
  <entry>
    <title>Wikipedia</title>
    <link type="text/html" href="/content/wikipedia_en_top_mini" />
  </entry>
</feed>`

test("catalog: every file is a dated Wikipedia ZIM from the official listing", () => {
    assert.ok(W.CATALOG.length >= 4)
    for (const it of W.CATALOG) {
        assert.match(it.file, /^wikipedia_(en|nl)_(top|all)_(mini|nopic|maxi)_\d{4}-\d{2}\.zim$/)
        assert.ok(it.mb > 0)
        assert.ok(it.label && it.note)
        assert.ok(["en", "nl"].includes(it.lang))
        assert.match(W.zimUrl(it.file), /^https:\/\/download\.kiwix\.org\/zim\/wikipedia\/wikipedia_/)
    }
    const files = W.CATALOG.map(x => x.file)
    assert.equal(new Set(files).size, files.length, "no duplicates")
})

test("catalog: English and Dutch choices, and the small ones come first", () => {
    assert.ok(W.catalogFor("en").length >= 3)
    assert.ok(W.catalogFor("nl").length >= 3)
    assert.equal(W.catalogFor("en")[0].file, "wikipedia_en_top_mini_2026-09.zim")
    assert.equal(W.itemFor("nope.zim"), null)
    assert.equal(W.labelFor("nope.zim"), "nope.zim")
})

test("kiwix-tools: pinned static aarch64 musl release", () => {
    assert.equal(W.KIWIX_TAR, "kiwix-tools_linux-aarch64-musl-3.8.2.tar.gz")
    assert.equal(W.KIWIX_URL, "https://download.kiwix.org/release/kiwix-tools/kiwix-tools_linux-aarch64-musl-3.8.2.tar.gz")
})

test("sizes: formatted in MB below 1000 and GB above", () => {
    assert.equal(W.fmtSize(283), "283 MB")
    assert.equal(W.fmtSize(2600), "2.6 GB")
    assert.equal(W.fmtSize(13000), "13 GB")
    assert.equal(W.fmtBytes(45 * 1000000), "45 MB")
    assert.equal(W.fmtBytes(1500 * 1000000), "1.5 GB")
    assert.equal(W.fmtItem(W.itemFor(W.CATALOG[0].file)), "283 MB")
})

test("progress: text and fraction", () => {
    assert.equal(W.progressText(45 * 1000000, 283 * 1000000), "45 MB of 283 MB (15%)")
    assert.equal(W.progressText(10 * 1000000, 0), "10 MB so far")
    assert.equal(W.percent(0, 0), 0)
    assert.equal(W.percent(50, 100), 0.5)
    assert.equal(W.percent(200, 100), 1)
})

test("free space: a download needs its size plus spare room", () => {
    const top = W.itemFor("wikipedia_en_top_mini_2026-09.zim")
    assert.ok(W.needMb(top) > top.mb)
    assert.equal(W.fits(top, 10 * 1000000000), true)
    assert.equal(W.fits(top, 200 * 1000000), false)
    const all = W.itemFor("wikipedia_en_all_mini_2026-09.zim")
    assert.equal(W.fits(all, 5 * 1000000000), false)
})

test("urls: search keeps the query intact", () => {
    const u = W.searchUrl(W.SERVE_BASE, "black holes & stars", 10, 5)
    assert.equal(u, "http://127.0.0.1:8095/search?pattern=black%20holes%20%26%20stars&format=xml&start=10&pageLength=5")
    assert.equal(W.mainUrl(W.SERVE_BASE, "wikipedia_en_top_mini"), "http://127.0.0.1:8095/content/wikipedia_en_top_mini/")
    assert.equal(W.randomUrl(W.SERVE_BASE, "alpine"), "http://127.0.0.1:8095/random?content=alpine")
    assert.equal(W.catalogUrl(W.SERVE_BASE), "http://127.0.0.1:8095/catalog/v2/entries")
})

test("search results: titles, paths and snippets are cleaned", () => {
    const r = W.parseSearch(SEARCH_XML)
    assert.equal(r.total, 471)
    assert.equal(r.items.length, 2)
    assert.equal(r.items[0].title, "Hardened linux")
    assert.equal(r.items[0].url, "/content/alpine/Hardened_linux")
    assert.equal(r.items[0].snip, ".../linux-lts), gather <b>linux</b> & patches......")
    assert.equal(r.items[1].snip, "linux-stable, the kernel for Alpine Linux.")
})

test("search results: empty and broken input give no items", () => {
    assert.deepEqual(W.parseSearch(""), { total: 0, items: [] })
    assert.deepEqual(W.parseSearch(null), { total: 0, items: [] })
    assert.equal(W.parseSearch("<html>nope</html>").items.length, 0)
    const odd = W.parseSearch(SEARCH_XML.replace("/content/alpine/Kernels", "/search?x=1"))
    assert.equal(odd.items.length, 1)
})

test("catalog: book names come from the served links", () => {
    assert.deepEqual(W.parseCatalog(CATALOG_XML), [
        { name: "alpine", title: "Alpine Linux Wiki" },
        { name: "wikipedia_en_top_mini", title: "Wikipedia" }
    ])
    assert.deepEqual(W.parseCatalog(""), [])
})

test("labels and paging", () => {
    assert.equal(W.bookLabel("wikipedia_en_top_mini"), "English")
    assert.equal(W.bookLabel("wikipedia_nl_top_mini"), "Dutch")
    assert.equal(W.bookLabel("alpine"), "alpine")
    assert.equal(W.pageCount(0, 5), 1)
    assert.equal(W.pageCount(11, 5), 3)
    assert.equal(W.unescapeXml("a &lt; b &#65; &amp;amp;"), "a < b A &amp;")
})
