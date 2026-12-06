.pragma library
function strip(h) { return String(h || "").replace(/<[^>]+>/g, "").replace(/&quot;/g, "\"").replace(/&amp;/g, "&").replace(/&#039;/g, "'").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/\s+/g, " ").trim() }
// split text into pages of about n characters on sentence/word boundaries
function paginate(t, n) {
    t = String(t || "").trim(); var pages = []
    while (t.length > n) {
        var cut = -1, re = /[.!?]["”')]?\s/g, m
        while ((m = re.exec(t)) && m.index < n) cut = m.index + m[0].length
        if (cut < n * 0.4) { cut = t.lastIndexOf(" ", n); if (cut < 1) cut = n }
        pages.push(t.slice(0, cut).trim()); t = t.slice(cut).trim()
    }
    if (t) pages.push(t)
    return pages.length ? pages : [""]
}
function searchUrl(lang, q) { return "https://" + lang + ".wikipedia.org/w/api.php?action=query&list=search&format=json&srlimit=7&srsearch=" + encodeURIComponent(q) }
function summaryUrl(lang, title) { return "https://" + lang + ".wikipedia.org/api/rest_v1/page/summary/" + encodeURIComponent(String(title).replace(/ /g, "_")) }
