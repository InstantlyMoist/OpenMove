.pragma library
// Project Gutenberg helpers: catalogue URLs, plain-text cleaning and reader pagination.
// Project Gutenberg's own OPDS (Atom) catalogue: fast and official (Gutendex was unreachable).
var POPULAR_URL = "https://www.gutenberg.org/ebooks/search.opds/?sort_order=downloads";
function searchUrl(q) { return "https://www.gutenberg.org/ebooks/search.opds/?query=" + encodeURIComponent(q) }
function unxml(t) {
    return String(t || "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'")
        .replace(/&#(\d+);/g, function (m, n) { return String.fromCharCode(+n) }).replace(/&amp;/g, "&").replace(/\s+/g, " ").trim();
}
// OPDS feed -> [{id, title, author, url}]; skips the "Authors"/"Subjects" navigation entries.
function summarizeOpds(xml) {
    var out = [], parts = String(xml || "").split("<entry>");
    for (var i = 1; i < parts.length; i++) {
        var e = parts[i], m = /<id>[^<]*\/ebooks\/(\d+)\.opds<\/id>/.exec(e);
        if (!m) continue;
        var t = /<title>([^<]*)<\/title>/.exec(e), a = /<content[^>]*>([^<]*)<\/content>/.exec(e);
        var id = +m[1];
        out.push({ id: id, title: unxml(t ? t[1] : "Untitled") || "Untitled", author: unxml(a ? a[1] : "") || "Unknown author",
                   url: "https://www.gutenberg.org/cache/epub/" + id + "/pg" + id + ".txt" });
    }
    return out;
}

// Gutendex result -> small record for lists and the library.
function summarize(results) {
    return (results || []).map(function (b) {
        var a = b.authors && b.authors.length ? b.authors[0].name : "Unknown author";
        return { id: b.id, title: String(b.title || "Untitled").replace(/\s+/g, " ").trim(), author: a, url: textUrl(b.formats) };
    }).filter(function (b) { return b.url });
}
// Prefer the UTF-8 plain-text edition, then any other plain-text edition.
function textUrl(formats) {
    if (!formats) return "";
    var keys = Object.keys(formats);
    for (var i = 0; i < keys.length; i++) if (/^text\/plain;.*utf-8/i.test(keys[i])) return formats[keys[i]];
    for (var j = 0; j < keys.length; j++) if (/^text\/plain/i.test(keys[j])) return formats[keys[j]];
    return "";
}
// Strip the Gutenberg licence header/footer and re-flow lines into paragraphs ("\n\n" between).
function clean(raw) {
    var t = String(raw || "").replace(/^﻿/, "").replace(/\r\n?/g, "\n");
    var s = t.search(/\*\*\*\s*START OF (THE|THIS) PROJECT GUTENBERG/i);
    if (s >= 0) { var nl = t.indexOf("\n", s); t = t.slice(nl < 0 ? s : nl + 1) }
    var e = t.search(/\*\*\*\s*END OF (THE|THIS) PROJECT GUTENBERG/i);
    if (e >= 0) t = t.slice(0, e);
    var paras = t.split(/\n\s*\n/), out = [];
    for (var i = 0; i < paras.length; i++) {
        var p = paras[i].replace(/\s*\n\s*/g, " ").replace(/[ \t]+/g, " ").trim();
        if (p) out.push(p);
    }
    return out.join("\n\n");
}
// Split cleaned text into pages of at most n characters that fit `lines` rendered lines of width `maxW`.
// Line wrapping is simulated token by token: words wrap at spaces; CJK characters (no spaces between them) wrap
// anywhere, with closing punctuation kept on the character before it and opening punctuation on the one after
// (the text box does the same). `measure(s)` gives a token's width; the reader passes the real font's advance
// widths, so pages come out exactly full. Without it, widths are columns: 1 per letter, 2 per CJK character.
// Paragraph breaks ("\n\n") are kept, cost a gap line, and never start a page; a single "\n" stays a line break.
var PAGEV = 5;           // pagination version: stored with library entries so old page numbers can be migrated
var CPL = 55, LINES = 24;
var CJK = "\u1100-\u115F\u2E80-\u303E\u3041-\u33FF\u3400-\u4DBF\u4E00-\u9FFF\uA000-\uA4CF\uAC00-\uD7A3\uF900-\uFAFF\uFE30-\uFE4F\uFF00-\uFF60\uFFE0-\uFFE6";
var OPEN = "「『（《〈【〔“‘", CLOSE = "」』）》〉】〕”’，。、；：！？…—";
var WIDE = new RegExp("[" + CJK + "]");
var TOKEN = new RegExp("[" + OPEN + "]*[" + CJK + "][" + CLOSE + "]*|[^\\s" + CJK + "]+", "g");
// Table rows (from EPUB tables, see booktext.cpp): a paragraph "\x1E" (header row: "\x1D") + cells joined by "\x1F".
function isRow(p) { var c = p.charAt(0); return c === "\u001E" || c === "\u001D" }
function parseRow(p) { return { head: p.charAt(0) === "\u001D", cells: p.slice(1).split("\u001F") } }
// A page as blocks for the reader: { s: text } (paragraphs joined by "\n\n") or { rows: [row, ...] } (one table).
function blocks(page) {
    var out = [], ps = String(page || "").split("\n\n");
    for (var i = 0; i < ps.length; i++) {
        var q = ps[i], last = out[out.length - 1];
        if (isRow(q)) { var r = parseRow(q); if (last && last.rows) last.rows.push(r); else out.push({ rows: [r] }) }
        else if (last && !last.rows) last.s += "\n\n" + q;
        else out.push({ s: q });
    }
    return out;
}
// How many lines `text` takes when wrapped at width w (same rules as the page text).
function wrapCount(text, w, measure, space) {
    var re = new RegExp(TOKEN.source, "g"), m, lw = 0, n = 1, prev = 0;
    while ((m = re.exec(text)) !== null) {
        var gap = text.slice(prev, m.index), tw = measure(m[0]);
        prev = m.index + m[0].length;
        var nlw = lw + (lw > 0 && gap.length ? space : 0) + tw;
        if (lw > 0 && nlw > w) { n++; nlw = tw }
        lw = nlw;
    }
    return n;
}
// The character under point (x, y) of a text laid out at width w with line height lineH (the same wrapping as
// paginate), or -1. Text items have no positionAt(), so the reader's word lookup uses this.
function charAt(text, x, y, w, lineH, measure) {
    measure = measure || columns;
    var space = measure === columns ? 1 : measure(" ");
    var target = Math.floor(y / lineH), line = 0, best = -1, off = 0, paras = String(text || "").split("\n\n");
    for (var p = 0; p < paras.length; p++) {
        var para = paras[p], re = new RegExp(TOKEN.source, "g"), m, lw = 0, prev = 0, first = true;
        while ((m = re.exec(para)) !== null) {
            var gap = para.slice(prev, m.index), hard = !first && gap.indexOf("\n") >= 0, tw = measure(m[0]);
            prev = m.index + m[0].length;
            var start = lw + (lw > 0 && !first && !hard && gap.length ? space : 0);
            if (hard || (lw > 0 && start + tw > w)) { line++; start = 0 }
            lw = start + tw; first = false;
            if (line > target) return best;
            if (line === target) { best = off + m.index; if (x < start + tw) return best }
        }
        line += 2; off += para.length + 2;
        if (line > target) return best;
    }
    return best;
}
function columns(s) { var w = 0; for (var i = 0; i < s.length; i++) w += WIDE.test(s.charAt(i)) ? 2 : 1; return w }
// A table row costs its tallest cell's lines + half a line (cell padding), `pad` is a cell's side padding; rows are
// never split, and a gap line follows the table.
function paginate(text, n, maxW, lines, measure, pad) {
    maxW = maxW || CPL; lines = lines || LINES; measure = measure || columns; pad = pad === undefined ? 1 : pad;
    var space = measure === columns ? 1 : measure(" ");
    var paras = String(text || "").split("\n\n"), pages = [], cur = "", used = 0;    // used: full lines on this page
    for (var p = 0; p < paras.length; p++) {
        var para = paras[p], m, lw = 0, pstart = true, prev = 0;
        if (isRow(para)) {
            var row = parseRow(para), cw = maxW / row.cells.length - 2 * pad, rl = 1;
            for (var c = 0; c < row.cells.length; c++) rl = Math.max(rl, wrapCount(row.cells[c], cw, measure, space));
            if (cur.length && used + rl + 0.5 > lines) { pages.push(cur.replace(/\s+$/, "")); cur = ""; used = 0 }
            cur += (cur.length ? "\n\n" : "") + para;
            used += rl + 0.5;
            if (!(p + 1 < paras.length && isRow(paras[p + 1]))) used += 1;          // the gap after the table
            if (used >= lines) { pages.push(cur); cur = ""; used = 0 }
            continue;
        }
        TOKEN.lastIndex = 0;
        while ((m = TOKEN.exec(para)) !== null) {
            // what stands between this token and the last one: a line break (kept), a space, or nothing (CJK).
            // The ideographic space "　" is a token itself (a paragraph indent), not a gap.
            var w = m[0], gapTxt = para.slice(prev, m.index);
            prev = m.index + w.length;
            var hard = !pstart && gapTxt.indexOf("\n") >= 0, spaced = !pstart && !hard && gapTxt.length > 0;
            var tw = measure(w), nused = used, nlw = lw + (lw > 0 && spaced ? space : 0) + tw;
            if (hard || (lw > 0 && nlw > maxW)) { nused = used + 1; nlw = tw }  // a new line
            // the page is full when this token's line would be line `lines + 1`, or the page has n characters
            if (cur.length && (nused + 1 > lines || cur.length + w.length + 1 > n)) {
                pages.push(cur.replace(/\s+$/, "")); cur = w; used = 0; lw = tw; pstart = false; continue;
            }
            cur += (pstart ? (cur.length ? "\n\n" : "") : hard ? "\n" : spaced ? " " : "") + w;
            used = nused; lw = nlw; pstart = false;
        }
        if (!pstart) used += 2;                                    // the paragraph's last line and the gap after it
        if (used >= lines && cur.length) { pages.push(cur.replace(/\s+$/, "")); cur = ""; used = 0 }
    }
    if (cur.length) pages.push(cur.replace(/\s+$/, ""));
    return pages.length ? pages : [""];
}

if (typeof module !== "undefined") module.exports = { charAt: charAt, isRow: isRow, parseRow: parseRow, blocks: blocks, paginate: paginate, clean: clean, PAGEV: PAGEV, CPL: CPL, LINES: LINES };
