.pragma library
// Sheet music logic (no Qt): files, set lists and the page-view modes.

var SHEET_EXT = ["pdf", "png", "jpg", "jpeg"]

function ext(name) {
    var i = String(name).lastIndexOf(".")
    return i < 0 ? "" : String(name).slice(i + 1).toLowerCase()
}
function isSheetFile(name) { return SHEET_EXT.indexOf(ext(name)) >= 0 && String(name).charAt(0) !== "." }
function title(name) { return String(name).replace(/\.[^.]+$/, "").replace(/[_]+/g, " ").replace(/\s+/g, " ").trim() }

// Sets: { "Sunday service": ["hymn.pdf", "anthem.pdf"], ... }
function parseSets(text) {
    try { var o = JSON.parse(text || "{}"); return o && typeof o === "object" && !Array.isArray(o) ? o : {} } catch (e) { return {} }
}
function hasFile(list, file) { return list.indexOf(file) >= 0 }
function toggleInSet(sets, setName, file) {
    var out = {}, k
    for (k in sets) out[k] = sets[k].slice()
    var list = out[setName] || []
    var i = list.indexOf(file)
    if (i >= 0) list.splice(i, 1); else list.push(file)
    out[setName] = list
    return out
}
function moveInSet(sets, setName, i, d) {
    var out = {}, k
    for (k in sets) out[k] = sets[k].slice()
    var list = out[setName] || [], j = i + d
    if (j < 0 || j >= list.length) return out
    var t = list[i]; list[i] = list[j]; list[j] = t
    out[setName] = list
    return out
}
function addSet(sets, setName) {
    var out = {}, k
    for (k in sets) out[k] = sets[k].slice()
    if (setName && !out[setName]) out[setName] = []
    return out
}
function removeSet(sets, setName) {
    var out = {}, k
    for (k in sets) if (k !== setName) out[k] = sets[k].slice()
    return out
}

// View modes: "page" (whole page on screen), "width" (page at screen width, turned in screen-high pieces),
// "two" (two facing pages side by side, a turn moves on by one page).
var MODES = ["page", "width", "two"]
var MODE_LABEL = { page: "Whole page", width: "Fit width", two: "Two pages" }   // t: "Whole page"  // t: "Fit width"  // t: "Two pages"

// Position: { page, part } where part counts screen-high pieces of a page in "width" mode.
// pages: page count; partsOf(page) gives the number of screen-high pieces of that page (>= 1).
// d = +1 or -1. Returns the new position or null at either end.
function stepView(mode, pos, d, pages, partsOf) {
    if (mode === "two") {
        var np = pos.page + d * 1
        if (np < 0 || np >= pages) return null
        return { page: np, part: 0 }
    }
    if (mode === "width") {
        var parts = Math.max(1, partsOf(pos.page))
        var q = pos.part + d
        if (q >= 0 && q < parts) return { page: pos.page, part: q }
        var p2 = pos.page + d
        if (p2 < 0 || p2 >= pages) return null
        return { page: p2, part: d > 0 ? 0 : Math.max(1, partsOf(p2)) - 1 }
    }
    var n = pos.page + d
    if (n < 0 || n >= pages) return null
    return { page: n, part: 0 }
}

if (typeof module !== "undefined") module.exports = {
    ext: ext, isSheetFile: isSheetFile, title: title, parseSets: parseSets, hasFile: hasFile, toggleInSet: toggleInSet,
    moveInSet: moveInSet, addSet: addSet, removeSet: removeSet, MODES: MODES, MODE_LABEL: MODE_LABEL, stepView: stepView
}
