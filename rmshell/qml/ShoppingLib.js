.pragma library
// Shopping: data/shopping.json is {item: true} for what is needed right now (the phone page and the Today panel read it).
// The tablet's own list of things to pick from is data/shopping_items.json: {extra: [names added by hand or from the
// phone], hidden: [standard names taken off the grid]}.
var MAX_EXTRA = 300
function clean(s) { return String(s || "").replace(/\s+/g, " ").trim().slice(0, 60) }
function same(a, b) { return String(a).toLowerCase() === String(b).toLowerCase() }
function has(list, name) { for (var i = 0; i < list.length; i++) if (same(list[i], name)) return true; return false }
function strings(a) { var out = []; if (Array.isArray(a)) for (var i = 0; i < a.length; i++) { var n = clean(a[i]); if (n && !has(out, n)) out.push(n) } return out }
function parseOwn(txt) {
    var o
    try { o = JSON.parse(txt || "{}") } catch (e) { o = {} }
    if (!o || typeof o !== "object") o = {}
    return { extra: strings(o.extra), hidden: strings(o.hidden) }
}
// names found in the needed list that the grid doesn't know yet (added from the phone) become permanent items
function merge(own, base, needKeys) {
    var extra = own.extra.filter(function (n) { return !has(base, n) }), changed = extra.length !== own.extra.length
    for (var i = 0; i < needKeys.length; i++) {
        var n = clean(needKeys[i])
        if (n && !has(base, n) && !has(extra, n) && extra.length < MAX_EXTRA) { extra.push(n); changed = true }
    }
    return { own: { extra: extra, hidden: own.hidden }, changed: changed }
}
function items(base, own) { return base.filter(function (n) { return !has(own.hidden, n) }).concat(own.extra) }
// a new name: null when empty or already on the grid (also under its translation, `tr`); a hidden standard item comes back instead
function add(own, base, name, tr) {
    var n = clean(name)
    if (!n) return null
    for (var i = 0; i < base.length; i++) if (same(base[i], n) || (tr && same(tr(base[i]), n))) {
        if (!has(own.hidden, base[i])) return null
        return { own: { extra: own.extra, hidden: own.hidden.filter(function (h) { return !same(h, base[i]) }) }, name: base[i] }
    }
    if (has(own.extra, n) || own.extra.length >= MAX_EXTRA) return null
    return { own: { extra: own.extra.concat([n]), hidden: own.hidden }, name: n }
}
function remove(own, base, name) {
    if (has(base, name)) return { extra: own.extra, hidden: has(own.hidden, name) ? own.hidden : own.hidden.concat([name]) }
    return { extra: own.extra.filter(function (n) { return !same(n, name) }), hidden: own.hidden }
}
function restore(own) { return { extra: own.extra, hidden: [] } }
