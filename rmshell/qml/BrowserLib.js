.pragma library
// Browser app logic that needs no UI: address bar input, history, bookmarks, form encoding, page breaks.

var DEFAULT_BOOKMARKS = [
    { title: "Wikipedia", url: "https://en.wikipedia.org/" },
    { title: "Hacker News", url: "https://news.ycombinator.com/" },
    { title: "CNN Lite", url: "https://lite.cnn.com/" },
    { title: "NPR Text", url: "https://text.npr.org/" },
    { title: "Wiby: random old web", url: "https://wiby.me/" },
    { title: "OpenMove on GitHub", url: "https://github.com/InstantlyMoist/OpenMove" }
]
var HISTORY_CAP = 100, BOOKMARK_CAP = 200, NAV_CAP = 60

function searchUrl(engine, q) {
    q = String(q).trim()
    if (engine === "wikipedia")
        return "https://en.wikipedia.org/w/api.php?action=query&list=search&format=json&srlimit=10&srsearch=" + encodeURIComponent(q)
    return "https://html.duckduckgo.com/html/?q=" + encodeURIComponent(q).replace(/%20/g, "+")
}

// Address bar text -> { url, search }. Words are a search, a bare domain gets https://.
function classify(input, engine) {
    var s = String(input || "").trim()
    if (!s) return { url: "", search: false }
    if (/^(https?|gopher|gemini):\/\/\S+$/i.test(s)) return { url: s, search: false }
    if (/^[a-z][a-z0-9+.-]*:\/\//i.test(s) || /^(javascript|data|mailto|file):/i.test(s)) return { url: "", search: false }
    if (/\s/.test(s)) return { url: searchUrl(engine, s), search: true }
    var hostPart = s.split(/[\/?#]/)[0]
    if (/^(localhost|(\d{1,3}\.){3}\d{1,3})(:\d+)?$/i.test(hostPart) || /^[^\s.\/]+(\.[^\s.\/]+)+(:\d+)?$/.test(hostPart))
        return { url: "https://" + s, search: false }
    return { url: searchUrl(engine, s), search: true }
}

// "https://html.duckduckgo.com/html/?q=a+b" -> "a b" (the typed query of a search page), else ""
function queryOf(url) {
    var m = /^https:\/\/html\.duckduckgo\.com\/html\/\?q=([^&]*)/.exec(url || "") || /^https:\/\/en\.wikipedia\.org\/w\/api\.php\?.*srsearch=([^&]*)/.exec(url || "")
    if (!m) return ""
    try { return decodeURIComponent(m[1].replace(/\+/g, " ")) } catch (e) { return m[1] }
}
function host(url) {
    var m = /^[a-z]+:\/\/([^\/?#]+)/i.exec(url || "")
    return m ? m[1].replace(/^www\./, "") : ""
}
function shortUrl(url) {
    var q = queryOf(url)
    if (q) return "Search: " + q
    return String(url || "").replace(/^https?:\/\/(www\.)?/, "").replace(/\/$/, "")
}

// ── back / forward stack ────────────────────────────────────────────────────
function newNav() { return { stack: [], idx: -1 } }
function navPush(nav, entry) {
    var st = nav.stack.slice(0, nav.idx + 1)
    st.push(entry)
    if (st.length > NAV_CAP) st = st.slice(st.length - NAV_CAP)
    return { stack: st, idx: st.length - 1 }
}
function navCur(nav) { return nav.idx >= 0 ? nav.stack[nav.idx] : null }
function canBack(nav) { return nav.idx > 0 }
function canFwd(nav) { return nav.idx < nav.stack.length - 1 }
function navBack(nav) { return canBack(nav) ? { stack: nav.stack, idx: nav.idx - 1 } : nav }
function navFwd(nav) { return canFwd(nav) ? { stack: nav.stack, idx: nav.idx + 1 } : nav }
function navSet(nav, patch) {         // update the current entry (page number, title)
    if (nav.idx < 0) return nav
    var st = nav.stack.slice(), e = {}
    for (var k in st[nav.idx]) e[k] = st[nav.idx][k]
    for (var p in patch) e[p] = patch[p]
    st[nav.idx] = e
    return { stack: st, idx: nav.idx }
}

// ── bookmarks and recent history (data/browser.json) ────────────────────────
function emptyStore() { return { bookmarks: DEFAULT_BOOKMARKS.slice(), history: [] } }
function cleanList(a, cap) {
    var out = []
    if (!Array.isArray(a)) return out
    for (var i = 0; i < a.length && out.length < cap; i++) {
        var e = a[i]
        if (e && typeof e.url === "string" && /^https?:\/\//.test(e.url)) out.push({ title: String(e.title || e.url).slice(0, 200), url: e.url.slice(0, 1000) })
    }
    return out
}
function parseStore(text) {
    var o
    try { o = JSON.parse(text) } catch (e) { return emptyStore() }
    if (!o || typeof o !== "object") return emptyStore()
    return { bookmarks: Array.isArray(o.bookmarks) ? cleanList(o.bookmarks, BOOKMARK_CAP) : DEFAULT_BOOKMARKS.slice(), history: cleanList(o.history, HISTORY_CAP) }
}
function serializeStore(store) {
    return JSON.stringify({ bookmarks: cleanList(store.bookmarks, BOOKMARK_CAP), history: cleanList(store.history, HISTORY_CAP) })
}
function hasBookmark(list, url) {
    for (var i = 0; i < list.length; i++) if (list[i].url === url) return true
    return false
}
function toggleBookmark(list, entry) {
    if (hasBookmark(list, entry.url)) return list.filter(function (b) { return b.url !== entry.url })
    var out = [{ title: entry.title || entry.url, url: entry.url }].concat(list)
    return out.slice(0, BOOKMARK_CAP)
}
function removeAt(list, i) { var o = list.slice(); o.splice(i, 1); return o }
function addRecent(list, entry) {        // newest first, one row per address, capped
    var out = [{ title: entry.title || entry.url, url: entry.url }]
    for (var i = 0; i < list.length; i++) if (list[i].url !== entry.url) out.push(list[i])
    return out.slice(0, HISTORY_CAP)
}

// ── forms ───────────────────────────────────────────────────────────────────
function urlencode(s) {
    return encodeURIComponent(String(s)).replace(/%20/g, "+").replace(/[!'()~]/g, function (c) { return "%" + c.charCodeAt(0).toString(16).toUpperCase() })
}
// form: { action, method, fields:[{name, kind, value, checked}] } as parsed; vals: { fi: value } overrides typed or ticked by the user
// (strings for text and select fields, true/false for checkbox/radio). submitFi: index of the pressed button, or -1.
function initialValues(form) {
    var v = {}
    for (var i = 0; i < form.fields.length; i++) {
        var f = form.fields[i]
        if (f.kind === "checkbox" || f.kind === "radio") v[i] = !!f.checked
        else if (f.kind !== "submit" && f.kind !== "hidden") v[i] = f.value || ""
    }
    return v
}
function formPairs(form, vals, submitFi) {
    var pairs = []
    for (var i = 0; i < form.fields.length; i++) {
        var f = form.fields[i]
        if (!f.name) continue
        if (f.kind === "submit") { if (i === submitFi) pairs.push([f.name, f.value || ""]); continue }
        if (f.kind === "hidden") { pairs.push([f.name, f.value || ""]); continue }
        var v = vals && vals[i] !== undefined ? vals[i] : (f.kind === "checkbox" || f.kind === "radio" ? !!f.checked : f.value || "")
        if (f.kind === "checkbox" || f.kind === "radio") { if (v) pairs.push([f.name, f.value || "on"]) }
        else pairs.push([f.name, v])
    }
    return pairs
}
function encodeForm(form, vals, submitFi) {
    var body = formPairs(form, vals, submitFi).map(function (p) { return urlencode(p[0]) + "=" + urlencode(p[1]) }).join("&")
    if (String(form.method).toLowerCase() === "post") return { method: "post", url: form.action, body: body }
    var base = String(form.action).replace(/#.*$/, "").replace(/\?.*$/, "")
    return { method: "get", url: body ? base + "?" + body : base, body: "" }
}
// Tick a radio button: the others of its group (same name) go off.
function pickRadio(form, vals, fi) {
    var out = {}
    for (var k in vals) out[k] = vals[k]
    var name = form.fields[fi].name
    for (var i = 0; i < form.fields.length; i++) if (form.fields[i].kind === "radio" && form.fields[i].name === name) out[i] = false
    out[fi] = true
    return out
}

// ── page breaks ─────────────────────────────────────────────────────────────
// lines: [[top, bottom, blockIndex], ...] in reading order; pageH: page height in px.
// Returns pages [{ start, end, block }]: a page shows y in [start, end) and holds whole lines only.
function pageBreaks(lines, pageH) {
    var pages = [], i = 0, n = lines.length
    while (i < n) {
        var s = lines[i][0], lim = s + pageH, j = i
        while (j < n && lines[j][1] <= lim) j++
        if (j === i) j = i + 1                 // a single line taller than the page: show it anyway
        pages.push({ start: s, end: Math.max(lines[j - 1][1], s + 1), block: lines[i][2] })
        i = j
    }
    if (!pages.length) pages.push({ start: 0, end: 1, block: 0 })
    return pages
}
// Index of the page that holds y (used to keep the place when the font size changes).
function pageAt(pages, y) {
    var p = 0
    for (var i = 0; i < pages.length; i++) if (pages[i].start <= y + 0.5) p = i
    return p
}

if (typeof module !== "undefined") module.exports = { DEFAULT_BOOKMARKS: DEFAULT_BOOKMARKS, HISTORY_CAP: HISTORY_CAP, searchUrl: searchUrl, classify: classify, queryOf: queryOf, host: host,
    shortUrl: shortUrl, newNav: newNav, navPush: navPush, navCur: navCur, canBack: canBack, canFwd: canFwd, navBack: navBack, navFwd: navFwd, navSet: navSet,
    emptyStore: emptyStore, parseStore: parseStore, serializeStore: serializeStore, hasBookmark: hasBookmark, toggleBookmark: toggleBookmark, removeAt: removeAt,
    addRecent: addRecent, urlencode: urlencode, initialValues: initialValues, formPairs: formPairs, encodeForm: encodeForm, pickRadio: pickRadio,
    pageBreaks: pageBreaks, pageAt: pageAt }
