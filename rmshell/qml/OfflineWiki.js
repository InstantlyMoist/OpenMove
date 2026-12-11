.pragma library
// Offline Wikipedia (Kiwix): the download catalog, the kiwix-serve URLs and the text helpers for the OfflineWiki app.
// Pure: no Qt, no root. See docs/offline-wikipedia.md for the sources and licences.

var KIWIX_VERSION = "3.8.2"
var KIWIX_TAR = "kiwix-tools_linux-aarch64-musl-" + KIWIX_VERSION + ".tar.gz"
var KIWIX_URL = "https://download.kiwix.org/release/kiwix-tools/" + KIWIX_TAR
var KIWIX_MB = 20                       // size of the kiwix-tools archive, in MB (for the free-space check)
var ZIM_BASE = "https://download.kiwix.org/zim/wikipedia/"
var SERVE_PORT = 8095
var SERVE_BASE = "http://127.0.0.1:" + SERVE_PORT
var PAGE_LEN = 5                        // search results per page
var MB = 1000000

// Sizes are the file sizes listed on download.kiwix.org/zim/wikipedia/ (rounded), in MB.
var CATALOG = [
    { file: "wikipedia_en_top_mini_2026-09.zim",  lang: "en", mb: 283,   label: "Top articles, intro only",       note: "The most-read English articles. Only the first paragraphs of each." },
    { file: "wikipedia_en_top_nopic_2026-09.zim", lang: "en", mb: 2600,  label: "Top articles, full, no pictures", note: "The most-read English articles with the full text, without pictures." },
    { file: "wikipedia_en_top_maxi_2026-09.zim",  lang: "en", mb: 6500,  label: "Top articles, full, with pictures", note: "The most-read English articles with the full text and pictures." },
    { file: "wikipedia_en_all_mini_2026-09.zim",  lang: "en", mb: 13000, label: "All articles, intro only",       note: "Every English article, first paragraphs only. Very big." },
    { file: "wikipedia_nl_top_mini_2026-10.zim",  lang: "nl", mb: 116,   label: "Top articles, intro only",       note: "De meest gelezen Nederlandse artikelen. Alleen de eerste alinea's." },
    { file: "wikipedia_nl_top_nopic_2026-10.zim", lang: "nl", mb: 546,   label: "Top articles, full, no pictures", note: "The most-read Dutch articles with the full text, without pictures." },
    { file: "wikipedia_nl_top_maxi_2026-10.zim",  lang: "nl", mb: 1900,  label: "Top articles, full, with pictures", note: "The most-read Dutch articles with the full text and pictures." },
    { file: "wikipedia_nl_all_mini_2026-04.zim",  lang: "nl", mb: 2400,  label: "All articles, intro only",       note: "Every Dutch article, first paragraphs only." }
]

// labels and notes, shown through root.t:
// t: "Top articles, intro only"  // t: "Top articles, full, no pictures"  // t: "Top articles, full, with pictures"  // t: "All articles, intro only"
// t: "The most-read English articles. Only the first paragraphs of each."
// t: "The most-read English articles with the full text, without pictures."
// t: "The most-read English articles with the full text and pictures."
// t: "Every English article, first paragraphs only. Very big."
// t: "The most-read Dutch articles with the full text, without pictures."
// t: "The most-read Dutch articles with the full text and pictures."
// t: "Every Dutch article, first paragraphs only."
function catalogFor(lang) {
    var out = []
    for (var i = 0; i < CATALOG.length; i++) if (CATALOG[i].lang === lang) out.push(CATALOG[i])
    return out
}
function itemFor(file) {
    for (var i = 0; i < CATALOG.length; i++) if (CATALOG[i].file === file) return CATALOG[i]
    return null
}
function labelFor(file) {
    var it = itemFor(file)
    return it ? it.label : file
}
function zimUrl(file) { return ZIM_BASE + file }

// Free space needed before a download starts: the file, 5 % extra, the kiwix-tools archive and 150 MB spare.
function needMb(item) { return Math.ceil(item.mb * 1.05) + KIWIX_MB + 150 }
function fits(item, freeBytes) { return freeBytes >= needMb(item) * MB }

function fmtSize(mb) {
    if (mb >= 1000) return parseFloat((mb / 1000).toFixed(1)) + " GB"
    return Math.round(mb) + " MB"
}
function fmtBytes(bytes) { return fmtSize(bytes / MB) }
function fmtItem(item) { return fmtSize(item.mb) }
// t: "%1 of %2 (%3%)"  // t: "%1 so far"
function progressText(received, total) {
    if (total > 0) return fmtBytes(received) + " of " + fmtBytes(total) + " (" + Math.min(100, Math.floor(received * 100 / total)) + "%)"
    return fmtBytes(received) + " so far"
}
function percent(received, total) { return total > 0 ? Math.min(1, received / total) : 0 }

// kiwix-serve 3.x endpoints (book names come from the catalog, see parseCatalog)
function searchUrl(base, q, start, n) {
    return base + "/search?pattern=" + encodeURIComponent(q) + "&format=xml&start=" + start + "&pageLength=" + n
}
function mainUrl(base, book) { return base + "/content/" + encodeURIComponent(book) + "/" }
function randomUrl(base, book) { return base + "/random?content=" + encodeURIComponent(book) }
function catalogUrl(base) { return base + "/catalog/v2/entries" }

function unescapeXml(s) {
    return s.replace(/&#(\d+);/g, function (m, n) { return String.fromCharCode(parseInt(n, 10)) })
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&apos;/g, "'").replace(/&amp;/g, "&")
}
function stripTags(s) { return s.replace(/<[^>]*>/g, "") }
function tagText(block, tag) {
    var m = new RegExp("<" + tag + ">([\\s\\S]*?)</" + tag + ">").exec(block)
    return m ? unescapeXml(stripTags(m[1])).replace(/\s+/g, " ").trim() : ""
}

// The RSS result list from /search?format=xml: { total, items: [{ title, url, snip }] } (url is the path on the server)
function parseSearch(xml) {
    var total = 0, m = /totalResults>\s*(\d+)\s*</.exec(xml || "")
    if (m) total = parseInt(m[1], 10)
    var items = [], parts = String(xml || "").split("<item>")
    for (var i = 1; i < parts.length; i++) {
        var b = parts[i].split("</item>")[0]
        var link = tagText(b, "link")
        if (link.indexOf("/content/") !== 0) continue
        items.push({ title: tagText(b, "title"), url: link, snip: tagText(b, "description") })
    }
    return { total: total, items: items }
}

// The books kiwix-serve offers, from /catalog/v2/entries: [{ name, title }]
function parseCatalog(xml) {
    var out = [], parts = String(xml || "").split("<entry>")
    for (var i = 1; i < parts.length; i++) {
        var m = /href="\/content\/([^"\/]+)"/.exec(parts[i])
        if (!m) continue
        out.push({ name: m[1], title: tagText(parts[i], "title") || m[1] })
    }
    return out
}
// t: "English"  // t: "Dutch"
function bookLabel(name) {
    if (/wikipedia_en/.test(name)) return "English"
    if (/wikipedia_nl/.test(name)) return "Dutch"
    return name
}
function pageCount(total, n) { return Math.max(1, Math.ceil(total / n)) }

if (typeof module !== "undefined") module.exports = {
    KIWIX_VERSION: KIWIX_VERSION, KIWIX_TAR: KIWIX_TAR, KIWIX_URL: KIWIX_URL, SERVE_PORT: SERVE_PORT, SERVE_BASE: SERVE_BASE,
    KIWIX_MB: KIWIX_MB, PAGE_LEN: PAGE_LEN, CATALOG: CATALOG, catalogFor: catalogFor, itemFor: itemFor, labelFor: labelFor, zimUrl: zimUrl,
    needMb: needMb, fits: fits, fmtSize: fmtSize, fmtBytes: fmtBytes, fmtItem: fmtItem, progressText: progressText,
    percent: percent, searchUrl: searchUrl, mainUrl: mainUrl, randomUrl: randomUrl, catalogUrl: catalogUrl,
    unescapeXml: unescapeXml, stripTags: stripTags, parseSearch: parseSearch, parseCatalog: parseCatalog,
    bookLabel: bookLabel, pageCount: pageCount
}
