.pragma library
// Flashcards: saved-data cleanup, sets, import of Quizlet-style text and export (text or JSON).
// Also run by the phone page (web.cpp) through QJSEngine, so keep it plain ES5.
//
// Saved data (data/flashcards.json): {p: progress, u: [card], n: next card id, d: flipped decks, r: review count,
//   s: [{id, name}] sets, sn: next set id, dn: name of the default set, cs: set shown in the app ("*" = all)}
// card: {k: "u12", f: front, b: back, s: set id ("" or missing = the default set),
//   w: [wrong answers] and x: explanation (only on multiple-choice cards: f = question, b = the right choice)}
var MAX_CARDS = 20000, MAX_LEN = 1000, DEFAULT_NAME = "My cards"

function trim(s) { return String(s === undefined || s === null ? "" : s).replace(/^[\s﻿]+|[\s﻿]+$/g, "") }
function one(s) { return trim(s).replace(/\s+/g, " ") }
function lower(s) { return one(s).toLowerCase() }
function cut(s) { return s.length > MAX_LEN ? s.slice(0, MAX_LEN) : s }

// cleans whatever was saved (old files have no sets) into the shape above
function normalize(raw) {
    var o; try { o = typeof raw === "string" ? JSON.parse(raw || "{}") : raw } catch (e) { o = {} }
    if (!o || typeof o !== "object" || Array.isArray(o)) o = {}
    var sets = [], seen = {}
    ;(Array.isArray(o.s) ? o.s : []).forEach(function (s) {
        if (s && s.id && String(s.id) && !seen[s.id]) { seen[s.id] = true; sets.push({ id: String(s.id), name: one(s.name) || "Set" }) }
    })
    var cards = []
    ;(Array.isArray(o.u) ? o.u : []).forEach(function (c) {
        if (!c || typeof c.f !== "string" || typeof c.b !== "string" || !c.k) return
        var r = { k: String(c.k), f: c.f, b: c.b }
        if (c.s && seen[c.s]) r.s = String(c.s)
        if (Array.isArray(c.w) && c.w.length) r.w = c.w.map(String)
        if (c.x) r.x = String(c.x)
        cards.push(r)
    })
    var n = o.n || 1
    cards.forEach(function (c) { var m = /^u(\d+)$/.exec(c.k); if (m && +m[1] >= n) n = +m[1] + 1 })
    var sn = o.sn || 1
    sets.forEach(function (s) { var m = /^s(\d+)$/.exec(s.id); if (m && +m[1] >= sn) sn = +m[1] + 1 })
    return { p: o.p || {}, u: cards, n: n, d: o.d || {}, r: o.r || { day: 0, n: 0 }, s: sets, sn: sn, dn: one(o.dn) || "", cs: o.cs === "*" || seen[o.cs] ? o.cs : "" }
}
function defaultName(d) { return d.dn || DEFAULT_NAME }
function setName(d, id) {
    if (!id) return defaultName(d)
    for (var i = 0; i < d.s.length; i++) if (d.s[i].id === id) return d.s[i].name
    return defaultName(d)
}
function findSet(d, name) {   // id of the set with this name ("" = the default set), or null
    var n = lower(name)
    if (n === lower(defaultName(d))) return ""
    for (var i = 0; i < d.s.length; i++) if (lower(d.s[i].name) === n) return d.s[i].id
    return null
}
function addSet(d, name) {    // makes (or finds) a set by name; returns its id
    var id = findSet(d, name)
    if (id !== null) return id
    id = "s" + d.sn; d.sn++
    d.s.push({ id: id, name: cut(one(name)) || "Set" })
    return id
}
function inSet(c, id) { return (c.s || "") === (id || "") }
// delete the default set: its cards and their progress go, other sets stay untouched
function dropDefault(u, prog) {
    var keep = [], p = {}, gone = {}
    u.forEach(function (c) { if (inSet(c, "")) gone[c.k] = true; else keep.push(c) })
    for (var k in prog) if (!gone[k]) p[k] = prog[k]
    return { u: keep, p: p }
}
function isMc(c) { return !!(c.w && c.w.length) }

// ---------- parsing ----------
// one CSV line (quoted fields, "" for a quote); returns null while a quote is still open
function csvLine(s) {
    var out = [], cur = "", q = false
    for (var i = 0; i < s.length; i++) {
        var ch = s.charAt(i)
        if (q) { if (ch === '"') { if (s.charAt(i + 1) === '"') { cur += '"'; i++ } else q = false } else cur += ch }
        else if (ch === '"' && cur === "") q = true
        else if (ch === ",") { out.push(cur); cur = "" }
        else cur += ch
    }
    if (q) return null
    out.push(cur)
    return out
}
function mcCard(m) {
    var f = one(m.q), b = one(m.c)
    if (!f || !b || !m.w.length) return null
    var w = [], seen = {}; seen[b.toLowerCase()] = true
    m.w.forEach(function (x) { x = cut(one(x)); if (x && !seen[x.toLowerCase()]) { seen[x.toLowerCase()] = true; w.push(x) } })
    if (!w.length) return null
    var c = { f: cut(f), b: cut(b), w: w.slice(0, 5) }
    if (one(m.x)) c.x = cut(one(m.x))
    return c
}
// Text: "term TAB definition" per line (Quizlet export; a comma-separated line works too), "# Set name" starts a set,
// and a multiple-choice block is "? question", "* right answer", "- wrong answer" (1 to 5), optional "! explanation".
// Returns {sets: [{name, cards: [{f, b, w?, x?}]}], skipped}; cards before any "# name" line go to the set named "".
function parseText(text) {
    var t = String(text || "").replace(/^﻿/, "").replace(/\r\n?/g, "\n")
    var res = { sets: [], skipped: 0 }, cur = null, mc = null, lines = t.split("\n"), i = 0
    function group(name) {
        for (var k = 0; k < res.sets.length; k++) if (res.sets[k].name === name) return res.sets[k]
        var g = { name: name, cards: [] }; res.sets.push(g); return g
    }
    function endMc() { if (mc) { var c = mcCard(mc); if (c) (cur || (cur = group(""))).cards.push(c); else res.skipped++; mc = null } }
    while (i < lines.length) {
        var line = lines[i++], tl = trim(line)
        if (!tl) { endMc(); continue }
        if (mc) {
            var ch = tl.charAt(0), rest = trim(tl.slice(1))
            if (ch === "*") { if (!mc.c) mc.c = rest; else mc.w.push(rest); continue }   // a second "*" is just another choice
            if (ch === "-" || ch === "+") { mc.w.push(rest); continue }
            if (ch === "!" || ch === "=") { mc.x = mc.x ? mc.x + " " + rest : rest; continue }
            endMc()
        }
        var tab = line.indexOf("\t") >= 0                // a card line: "#tag<TAB>x" is a card, not a set header
        if (!tab && tl.charAt(0) === "#") { endMc(); cur = group(one(tl.replace(/^#+/, ""))); continue }
        if (!tab && tl.charAt(0) === "?") { mc = { q: trim(tl.slice(1)), c: "", w: [], x: "" }; continue }
        var f, b
        if (line.indexOf("\t") >= 0) {
            var p = line.split("\t")
            f = p[0]; b = p.slice(1).join(" ")
        } else if (line.indexOf(",") >= 0 || tl.charAt(0) === '"') {
            var cols = csvLine(line), j = i, joined = line
            // a quoted field with line breaks: a few lines at most, never across a tab line
            while (cols === null && j < lines.length && j - i < 5 && lines[j].indexOf("\t") < 0) { joined += "\n" + lines[j++]; cols = csvLine(joined) }
            if (cols === null) { res.skipped++; continue }   // an unclosed quote: skip this line only
            i = j
            f = cols[0]; b = cols.slice(1).join(", ")
        } else { res.skipped++; continue }
        f = one(f); b = one(b)
        if (!f || !b) { res.skipped++; continue }
        if (!cur && !res.sets.length && /^(term|front|question|word)$/i.test(f) && /^(definition|back|answer|meaning)$/i.test(b)) continue   // header row
        ;(cur || (cur = group(""))).cards.push({ f: cut(f), b: cut(b) })
    }
    endMc()
    return res
}
// our own JSON export (or a plain list of {f, b} / {term, definition}) in the same shape as parseText
function parseJson(o) {
    var res = { sets: [], skipped: 0 }
    function cardOf(c) {
        if (!c || typeof c !== "object") return null
        var f = one(c.f !== undefined ? c.f : c.term !== undefined ? c.term : c.question), b = one(c.b !== undefined ? c.b : c.definition !== undefined ? c.definition : c.answer)
        if (!f || !b) return null
        var r = { f: cut(f), b: cut(b) }
        if (Array.isArray(c.w) && c.w.length) { var m = mcCard({ q: f, c: b, w: c.w.map(String), x: c.x }); if (!m) return null; r = m }
        return r
    }
    var groups = Array.isArray(o) ? [{ name: "", cards: o }] : (o && Array.isArray(o.sets) ? o.sets : (o && Array.isArray(o.cards) ? [o] : []))
    groups.forEach(function (g) {
        if (!g || !Array.isArray(g.cards)) return
        var cards = []
        g.cards.forEach(function (c) { var r = cardOf(c); if (r) cards.push(r); else res.skipped++ })
        res.sets.push({ name: one(g.name), cards: cards })
    })
    return res
}
function parse(text) {
    var t = trim(String(text || "").replace(/^﻿/, ""))
    if (t.charAt(0) === "{" || t.charAt(0) === "[") { try { return parseJson(JSON.parse(t)) } catch (e) { } }
    return parseText(text)
}

// ---------- import ----------
// Adds the parsed cards to the saved data. Cards from the text without a set name go to `into` ("" = the default set).
// Same front and back in the same set is skipped. Returns {data, added, skipped, sets: [names touched]}.
function addParsed(data, parsed, into) {
    var d = normalize(data), added = 0, skipped = parsed.skipped || 0, touched = []
    var have = {}
    d.u.forEach(function (c) { have[(c.s || "") + "\u0001" + lower(c.f) + "\u0001" + lower(c.b)] = true })
    parsed.sets.forEach(function (g) {
        var name = g.name || one(into)
        var id = name ? addSet(d, name) : ""
        g.cards.forEach(function (c) {
            var key = id + "\u0001" + lower(c.f) + "\u0001" + lower(c.b)
            if (have[key] || d.u.length >= MAX_CARDS) { skipped++; return }
            have[key] = true
            var r = { k: "u" + d.n, f: c.f, b: c.b }; d.n++
            if (id) r.s = id
            if (c.w) { r.w = c.w; if (c.x) r.x = c.x }
            d.u.push(r); added++
            var nm = setName(d, id); if (touched.indexOf(nm) < 0) touched.push(nm)
        })
    })
    return { data: d, added: added, skipped: skipped, sets: touched }
}
// for the web server: saved JSON + uploaded text + set name in, JSON {data, added, skipped, sets, total} out
function importJson(existingJson, text, setNameIn) {
    var r = addParsed(existingJson, parse(text), setNameIn)
    return JSON.stringify({ data: r.data, added: r.added, skipped: r.skipped, sets: r.sets, total: r.data.u.length })
}

// ---------- export ----------
function flat(s) { return String(s).replace(/[\t\r\n]+/g, " ") }
function cardLines(c) {
    if (isMc(c)) {
        var l = ["? " + flat(c.f), "* " + flat(c.b)]
        c.w.forEach(function (w) { l.push("- " + flat(w)) })
        if (c.x) l.push("! " + flat(c.x))
        return l.join("\n") + "\n"
    }
    return flat(c.f) + "\t" + flat(c.b) + "\n"
}
// set: "*" or missing = every set (with "# Set name" headers when there is more than one), else one set id ("" = default)
function exportText(dataJson, set) {
    var d = normalize(dataJson), all = set === undefined || set === "*", out = ""
    var ids = all ? [""].concat(d.s.map(function (s) { return s.id })) : [set]
    var withCards = ids.filter(function (id) { return d.u.some(function (c) { return inSet(c, id) }) })
    var head = all && withCards.some(function (id) { return id !== "" })   // a named set keeps its name
    withCards.forEach(function (id) {
        if (head) out += (out ? "\n" : "") + "# " + flat(setName(d, id)) + "\n"
        var prevMc = false
        d.u.forEach(function (c) {
            if (!inSet(c, id)) return
            if (prevMc || isMc(c)) out += out.slice(-2) === "\n\n" || !out ? "" : "\n"   // blank line around choice blocks
            out += cardLines(c); prevMc = isMc(c)
        })
    })
    return out
}
function exportJson(dataJson, set) {
    var d = normalize(dataJson), all = set === undefined || set === "*"
    var ids = all ? [""].concat(d.s.map(function (s) { return s.id })) : [set], sets = []
    ids.forEach(function (id) {
        var cards = d.u.filter(function (c) { return inSet(c, id) }).map(function (c) {
            var r = { f: c.f, b: c.b }
            if (isMc(c)) { r.w = c.w; if (c.x) r.x = c.x }
            return r
        })
        if (cards.length || (all && id)) sets.push({ name: setName(d, id), cards: cards })
    })
    return JSON.stringify({ format: "openmove-flashcards", version: 1, sets: sets }, null, 1)
}
// the sets for the phone page's list: JSON [{id, name, n}] (default set first, only if it has cards or there are no others)
function setsJson(dataJson) {
    var d = normalize(dataJson), out = [], n0 = d.u.filter(function (c) { return inSet(c, "") }).length
    if (n0 || !d.s.length) out.push({ id: "", name: defaultName(d), n: n0 })
    d.s.forEach(function (s) { out.push({ id: s.id, name: s.name, n: d.u.filter(function (c) { return inSet(c, s.id) }).length }) })
    return JSON.stringify(out)
}
function fileBase(dataJson, set) {
    var d = normalize(dataJson), n = set === undefined || set === "*" ? "flashcards" : "flashcards-" + setName(d, set)
    return n.replace(/[^A-Za-z0-9._-]+/g, "_").slice(0, 60)
}

if (typeof module !== "undefined") module.exports = { normalize: normalize, parse: parse, parseText: parseText, parseJson: parseJson, addParsed: addParsed, importJson: importJson,
    exportText: exportText, exportJson: exportJson, setsJson: setsJson, fileBase: fileBase, addSet: addSet, findSet: findSet, setName: setName, defaultName: defaultName, inSet: inSet, dropDefault: dropDefault, isMc: isMc, csvLine: csvLine }
