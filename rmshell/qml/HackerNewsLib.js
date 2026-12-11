.pragma library
// Hacker News (Firebase API) helpers: URLs, HTML-to-text, domains and relative ages.
var TOP_URL = "https://hacker-news.firebaseio.com/v0/topstories.json";
function itemUrl(id) { return "https://hacker-news.firebaseio.com/v0/item/" + id + ".json" }
// HN text is HTML: paragraphs become blank lines, tags go, entities are decoded.
function htmlToText(h) {
    return String(h || "")
        .replace(/<p>/gi, "\n\n").replace(/<br\s*\/?>/gi, "\n")
        .replace(/<[^>]+>/g, "")
        .replace(/&#x27;|&#39;|&#x27/g, "'").replace(/&quot;/g, "\"")
        .replace(/&#x2F;|&#47;/g, "/").replace(/&lt;/g, "<").replace(/&gt;/g, ">")
        .replace(/&amp;/g, "&")
        .replace(/\n{3,}/g, "\n\n").trim();
}
function clip(t, n) { t = String(t || ""); return t.length > n ? t.slice(0, n).replace(/\s+\S*$/, "") + "…" : t }
function domainOf(url) {
    var m = /^https?:\/\/(?:www\.)?([^\/?#]+)/i.exec(String(url || ""));
    return m ? m[1].toLowerCase() : "";
}
// Unix seconds -> "now", "23m", "5h", "3d".
// t: "now"  // t: "%1m"  // t: "%1h"  // t: "%1d"
function age(unixSec, nowMs) {
    var mins = Math.floor((nowMs / 1000 - unixSec) / 60);
    if (mins < 1) return "now";
    if (mins < 60) return mins + "m";
    if (mins < 1440) return Math.floor(mins / 60) + "h";
    return Math.floor(mins / 1440) + "d";
}
// Raw item JSON -> story record used by the list.
function parseStory(it) {
    if (!it || it.deleted || it.dead || !it.title) return null;
    return {
        id: it.id, title: String(it.title), url: it.url || "", domain: domainOf(it.url),
        score: it.score || 0, by: it.by || "", descendants: it.descendants || 0,
        time: it.time || 0, text: htmlToText(it.text), kids: it.kids || []
    };
}
// Raw comment JSON -> comment record, or null for deleted/dead/empty ones.
function parseComment(it, nowMs) {
    if (!it || it.deleted || it.dead || !it.text) return null;
    return { id: it.id, by: it.by || "anon", text: clip(htmlToText(it.text), 420), age: age(it.time || 0, nowMs) };
}
