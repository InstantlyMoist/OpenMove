.pragma library
// Your own quotes: parse a Kindle "My Clippings.txt" or a plain-text list, merge without duplicates, pick one for the home screen.
// A quote is {t: text, a: author, b: book}. Also run by the phone page upload (web.cpp) through QJSEngine, so keep it plain ES5.
var MAX_QUOTES = 5000, MAX_LEN = 2000

function trim(s) { return String(s || "").replace(/^[\s ﻿]+|[\s ﻿]+$/g, "") }
function squash(s) { return trim(s).replace(/\s+/g, " ") }
// "Orwell, George" -> "George Orwell"; "Smith, John; Doe, Jane" -> "John Smith & Jane Doe"
function authorName(s) {
    return String(s || "").split(/;|\s&\s|\sand\s/).map(function (p) {
        p = squash(p)
        var i = p.indexOf(",")
        return i > 0 && p.indexOf(",", i + 1) < 0 ? squash(p.slice(i + 1)) + " " + squash(p.slice(0, i)) : p
    }).filter(function (p) { return p }).join(" & ")
}
function unquote(t) {
    var m = /^(?:“([\s\S]*)”|"([^"]*)"|«([\s\S]*)»)$/.exec(t)
    return m ? trim(m[1] || m[2] || m[3]) : t
}
function make(t, a, b) {
    t = unquote(squash(t))
    return t ? { t: t.slice(0, MAX_LEN), a: squash(a).slice(0, 100), b: squash(b).slice(0, 200) } : null
}
function lines(text) { return String(text || "").replace(/^﻿/, "").replace(/\r\n?/g, "\n").split("\n") }

// Kindle: entries split by "==========": title line, "- Your Highlight ..." line, blank, text. Only highlights with text are kept.
function parseClippings(text) {
    var out = [], entries = lines(text).join("\n").split(/^={5,}[ \t]*$/m)
    entries.forEach(function (e) {
        var l = lines(e), i = 0
        while (i < l.length && !trim(l[i])) i++
        if (i + 1 >= l.length) return
        var title = trim(l[i]), meta = trim(l[i + 1])
        if (meta.charAt(0) !== "-" || meta.charAt(1) !== " ") return
        if (/^-\s+Your\s+(Note|Bookmark)\b/i.test(meta)) return
        var author = "", m = /^(.*\S)\s*\(([^()]*)\)$/.exec(title)
        if (m) { title = trim(m[1]); author = authorName(m[2]) }
        var q = make(l.slice(i + 2).join(" "), author, title)
        if (q) out.push(q)
    })
    return dedupe(out)
}

// Plain text: quotes separated by a blank line; an optional last line "— Author, Book" (also – or -).
function parsePlain(text) {
    var out = []
    lines(text).join("\n").split(/\n[ \t]*\n/).forEach(function (blk) {
        var l = lines(blk).map(trim).filter(function (x) { return x })
        var a = "", b = "", last = l.length > 1 ? l[l.length - 1] : ""
        if (/^[—–-]/.test(last)) {
            l.pop()
            var s = trim(last.replace(/^[—–-]+/, "")), k = s.indexOf(",")
            a = k >= 0 ? s.slice(0, k) : s; b = k >= 0 ? s.slice(k + 1) : ""
        }
        var q = make(l.join(" "), a, b)
        if (q) out.push(q)
    })
    return dedupe(out)
}

function parse(text) { return /^={5,}[ \t]*$/m.test(lines(text).join("\n")) ? parseClippings(text) : parsePlain(text) }

// drops exact duplicates and quotes fully contained in another quote of the same book
function dedupe(list) {
    var by = {}, drop = {}
    list.forEach(function (q, i) { (by[q.b.toLowerCase()] = by[q.b.toLowerCase()] || []).push(i) })
    for (var k in by) by[k].forEach(function (i) {
        for (var n = 0; n < by[k].length; n++) {
            var j = by[k][n], q = list[i], o = list[j]
            if (j !== i && !drop[j] && o.t.indexOf(q.t) >= 0 && (o.t.length > q.t.length || j < i)) { drop[i] = true; break }
        }
    })
    return list.filter(function (q, i) { return !drop[i] })
}
// cleans whatever was saved: a list of {t, a, b}
function load(raw) {
    var a; try { a = JSON.parse(raw || "[]") } catch (e) { a = [] }
    return Array.isArray(a) ? a.filter(function (q) { return q && typeof q.t === "string" && q.t }).map(function (q) { return { t: q.t, a: String(q.a || ""), b: String(q.b || "") } }) : []
}
// adds the new ones to the saved list (never removes): {list, added}
function merge(existing, incoming) {
    var list = existing.slice(), added = 0, have = {}
    list.forEach(function (o) { (have[o.b.toLowerCase()] = have[o.b.toLowerCase()] || []).push(o.t) })
    dedupe(incoming).forEach(function (q) {
        if (list.length >= MAX_QUOTES) return
        var k = q.b.toLowerCase()
        if (!have[k] || !have[k].some(function (t) { return t.indexOf(q.t) >= 0 })) added++, list.push(q)
    })
    return { list: list, added: added }
}
// text for the web server: JSON in, JSON out
function mergeJson(existingJson, text) { var r = merge(load(existingJson), parse(text)); return JSON.stringify({ list: r.list, added: r.added }) }

function dayOf(date) { var d = date || new Date(); return Math.floor((d - new Date(d.getFullYear(), 0, 0)) / 86400000) }
// quote of the day from the built-in bank ([text, author, year]) and/or the user's; source: builtin | mine | both. Falls back to the built-ins.
function pick(builtin, users, source, date) {
    var n = builtin.length, u = source === "builtin" ? 0 : users.length, day = dayOf(date)
    if (source === "mine" && u) return users[day % u]
    var i = day % (n + (source === "mine" ? 0 : u))
    return i < n ? { t: builtin[i][0], a: builtin[i][1], b: "" } : users[i - n]
}
// "— Book, Author" under a quote
function byline(q) { return [q.b, q.a].filter(function (x) { return x }).join(", ") }

if (typeof module !== "undefined") module.exports = { authorName: authorName, parseClippings: parseClippings, parsePlain: parsePlain, parse: parse, merge: merge, mergeJson: mergeJson, load: load, dedupe: dedupe, pick: pick, byline: byline, dayOf: dayOf }
