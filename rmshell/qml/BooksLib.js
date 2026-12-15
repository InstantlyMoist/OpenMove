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
var PAGEV = 6;           // pagination version: stored with library entries so old page numbers can be migrated
var CPL = 55, LINES = 24;
var CJK = "\u1100-\u115F\u2E80-\u303E\u3041-\u33FF\u3400-\u4DBF\u4E00-\u9FFF\uA000-\uA4CF\uAC00-\uD7A3\uF900-\uFAFF\uFE30-\uFE4F\uFF00-\uFF60\uFFE0-\uFFE6";
var OPEN = "「『（《〈【〔“‘", CLOSE = "」』）》〉】〕”’，。、；：！？…—";
var WIDE = new RegExp("[" + CJK + "]");
var TOKEN = new RegExp("[" + OPEN + "]*[" + CJK + "][" + CLOSE + "]*|[^\\s" + CJK + "]+", "g");
// Inline marks from EPUBs (booktext.cpp): \uE000/\uE001 italic on/off, \uE002/\uE003 bold on/off,
// \uE004 n \uE005 ... \uE006 a link to target n (no n: a web link), \uE007 n \uE005 target n.
var MARKS = /[\uE004\uE007][0-9]*\uE005|[\uE000-\uE007]/g;
function plain(s) { return String(s || "").replace(MARKS, "") }
// the styles open after the marks in s (starting from st): { i, b, l: link target or null }
function markState(s, st) {
    st = st ? { i: st.i, b: st.b, l: st.l } : { i: 0, b: 0, l: null };
    var re = /\uE004[0-9]*\uE005|[\uE000-\uE003\uE006]/g, m;
    while ((m = re.exec(s)) !== null) {
        var c = m[0].charAt(0);
        if (c === "\uE000") st.i = 1; else if (c === "\uE001") st.i = 0;
        else if (c === "\uE002") st.b = 1; else if (c === "\uE003") st.b = 0;
        else if (c === "\uE004") st.l = m[0].slice(1, -1); else st.l = null;
    }
    return st;
}
function openMarks(st) { return (st.i ? "\uE000" : "") + (st.b ? "\uE002" : "") + (st.l !== null ? "\uE004" + st.l + "\uE005" : "") }
function closeMarks(st) { return (st.l !== null ? "\uE006" : "") + (st.b ? "\uE003" : "") + (st.i ? "\uE001" : "") }
function esc(t) { return t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }
// Text with marks as StyledText for a Text item: <i>, <b>, links in `linkColor`. Not <a>: Qt draws a link's
// underline at the wrong height with a fixed line height, so links are found with linkAt() instead. Styles end with
// their paragraph; line breaks become <br>.
function styled(s, linkColor) {
    var lc = linkColor || "#1a5fb4";
    var paras = String(s || "").split("\n\n"), out = [];
    for (var p = 0; p < paras.length; p++) {
        var para = paras[p], re = /[\uE004\uE007][0-9]*\uE005|[\uE000-\uE006]/g, m, last = 0, h = "", i = 0, b = 0, l = null;
        while ((m = re.exec(para)) !== null) {
            h += esc(para.slice(last, m.index)); last = re.lastIndex;
            var c = m[0].charAt(0);
            if (c === "\uE000" && !i) { h += "<i>"; i = 1 }
            else if (c === "\uE001" && i) { h += "</i>"; i = 0 }
            else if (c === "\uE002" && !b) { h += "<b>"; b = 1 }
            else if (c === "\uE003" && b) { h += "</b>"; b = 0 }
            else if (c === "\uE004") { if (l !== null) h += "</font>"; l = m[0].slice(1, -1); h += '<font color="' + lc + '">' }
            else if (c === "\uE006" && l !== null) { h += "</font>"; l = null }
        }
        h += esc(para.slice(last)) + (l !== null ? "</font>" : "") + (b ? "</b>" : "") + (i ? "</i>" : "");
        out.push(h.replace(/\n/g, "<br>"));
    }
    return out.join("<br><br>");
}
// The link at character i of plain(s): its target number, "web" for a web link, or "" when there is none.
function linkAt(s, i) {
    var re = /[\uE004\uE007][0-9]*\uE005|[\uE000-\uE006]/g, m, last = 0, pos = 0, l = null;
    s = String(s || "");
    while ((m = re.exec(s)) !== null) {
        var seg = m.index - last;                     // visible characters before this mark
        if (pos + seg > i) break;                     // character i is among them: the link state is l
        pos += seg; last = re.lastIndex;
        var c = m[0].charAt(0);
        if (c === "\uE004") l = m[0].slice(1, -1); else if (c === "\uE006") l = null;
    }
    if (m === null && i >= pos + s.length - last) return "";
    return l === null ? "" : l || "web";
}
// the page that holds link target n, or -1
function findAnchor(pages, n) {
    var k = "\uE007" + n + "\uE005";
    for (var i = 0; i < pages.length; i++) if (pages[i].indexOf(k) >= 0) return i;
    return -1;
}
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
// Where line k (0-based) of `text` wrapped at width w starts: the index of its first token (or the text's length).
function cutAt(text, w, measure, space, k) {
    var re = new RegExp(TOKEN.source, "g"), m, lw = 0, n = 0, prev = 0;
    while ((m = re.exec(text)) !== null) {
        var gap = text.slice(prev, m.index), tw = measure(m[0]);
        prev = m.index + m[0].length;
        var nlw = lw + (lw > 0 && gap.length ? space : 0) + tw;
        if (lw > 0 && nlw > w) { n++; nlw = tw }
        if (n >= k) return m.index;
        lw = nlw;
    }
    return text.length;
}
function columns(s) { var w = 0; for (var i = 0; i < s.length; i++) w += WIDE.test(s.charAt(i)) ? 2 : 1; return w }
// A table row costs its tallest cell's lines + half a line (cell padding), `pad` is a cell's side padding; rows are
// never split, and a gap line follows the table.
function paginate(text, n, maxW, lines, measure, pad) {
    maxW = maxW || CPL; lines = lines || LINES; measure = measure || columns; pad = pad === undefined ? 1 : pad;
    var space = measure === columns ? 1 : measure(" ");
    var base = measure, st = null;
    measure = function (t) { var q = plain(t); return q ? base(q) * (st && st.b || t.indexOf("\uE002") >= 0 ? 1.08 : 1) : 0 };
    var paras = String(text || "").split("\n\n"), pages = [], cur = "", used = 0;    // used: full lines on this page
    for (var p = 0; p < paras.length; p++) {
        var para = paras[p], m, lw = 0, pstart = true, prev = 0;
        st = null;
        if (isRow(para)) {
            var row = parseRow(para), cw = maxW / row.cells.length - 2 * pad, rl = 1, c;
            for (c = 0; c < row.cells.length; c++) rl = Math.max(rl, wrapCount(row.cells[c], cw, measure, space));
            var room = Math.floor(lines - used - 0.5 + 1e-9);                     // whole lines left here for a row
            // a table's first row (its header, mostly) does not stay alone at the bottom of a page
            if (cur.length && rl <= room && (p === 0 || !isRow(paras[p - 1])) && p + 1 < paras.length && isRow(paras[p + 1])) {
                var nx = parseRow(paras[p + 1]), nl = 1, ncw = maxW / nx.cells.length - 2 * pad;
                for (c = 0; c < nx.cells.length; c++) nl = Math.max(nl, wrapCount(nx.cells[c], ncw, measure, space));
                if (used + rl + 0.5 + Math.min(nl, 3) + 0.5 > lines) { pages.push(cur.replace(/\s+$/, "")); cur = ""; used = 0; p--; continue }
            }
            if (rl > room) {
                if (room >= 3 || (!cur.length && room >= 1)) {                       // split the row: what fits here, the rest after
                    var here = [], rest = [];
                    for (c = 0; c < row.cells.length; c++) {
                        var t = row.cells[c], at = cutAt(t, cw, measure, space, room), a = t.slice(0, at).replace(/\s+$/, ""), cs = markState(a);
                        here.push(a + closeMarks(cs)); rest.push(openMarks(cs) + t.slice(at).replace(/^\s+/, ""));
                    }
                    paras.splice(p + 1, 0, para.charAt(0) + rest.join("\u001F"));
                    para = para.charAt(0) + here.join("\u001F"); rl = room;
                } else { pages.push(cur.replace(/\s+$/, "")); cur = ""; used = 0; p--; continue }   // the row starts the next page
            }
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
                // a page ends inside a styled run: close it here and open it again on the next page
                var open = st && !pstart ? st : { i: 0, b: 0, l: null };
                pages.push(cur.replace(/\s+$/, "") + closeMarks(open)); cur = openMarks(open) + w; used = 0; lw = tw; pstart = false;
                st = markState(w, open); continue;
            }
            cur += (pstart ? (cur.length ? "\n\n" : "") : hard ? "\n" : spaced ? " " : "") + w;
            used = nused; lw = nlw; pstart = false; st = markState(w, st);
        }
        if (!pstart) used += 2;                                    // the paragraph's last line and the gap after it
        if (used >= lines && cur.length) { pages.push(cur.replace(/\s+$/, "")); cur = ""; used = 0 }
    }
    if (cur.length) pages.push(cur.replace(/\s+$/, ""));
    return pages.length ? pages : [""];
}

// The page of newPages that holds the start of oldPages[pg]: the same text, split for another size or text area.
function samePlace(oldPages, pg, newPages) {
    var at = 0, i
    for (i = 0; i < pg && i < oldPages.length; i++) at += plain(oldPages[i]).length
    for (i = 0; i < newPages.length - 1; i++) { var n = plain(newPages[i]).length; if (at < n) break; at -= n }
    return i
}
if (typeof module !== "undefined") module.exports = { samePlace: samePlace, plain: plain, styled: styled, linkAt: linkAt, markState: markState, findAnchor: findAnchor, charAt: charAt, isRow: isRow, parseRow: parseRow, blocks: blocks, paginate: paginate, clean: clean, PAGEV: PAGEV, CPL: CPL, LINES: LINES };
