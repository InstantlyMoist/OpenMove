.pragma library
// Countdowns: data/countdowns.json is {"custom": [{id, name, m, d, y, yearly}], "hidden": ["Winter", ...]}.
// m = month 0-11, d = day 1-31. yearly entries repeat every year (birthdays; y is 0); one-off entries
// (a holiday trip) use the year y and count as done once that day has passed.
// "hidden" holds the English keys of built-in countdowns the user switched off.
// A Feb 29 birthday is counted on Feb 28 in years without a Feb 29.
var MAX = 60
function clean(s) { return String(s || "").replace(/\s+/g, " ").trim().slice(0, 40) }
function isLeap(y) { return (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0 }
function daysInMonth(y, m) { return [31, isLeap(y) ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m] }
function dayStart(d) { d = new Date(d); return new Date(d.getFullYear(), d.getMonth(), d.getDate()) }
function daysBetween(a, b) { return Math.round((dayStart(b).getTime() - dayStart(a).getTime()) / 86400000) }
function inYear(y, m, d) { return new Date(y, m, m === 1 && d === 29 && !isLeap(y) ? 28 : d) }
// the date a countdown points at: the next one for yearly entries, the fixed day for one-off ones
function occurrence(e, today) {
    today = dayStart(today)
    if (!e.yearly) return new Date(e.y, e.m, e.d)
    var t = inYear(today.getFullYear(), e.m, e.d)
    return t < today ? inYear(today.getFullYear() + 1, e.m, e.d) : t
}
function parse(txt) {
    var a
    try { a = JSON.parse(txt || "{}") } catch (e) { return { custom: [], hidden: [] } }
    if (!a || typeof a !== "object" || Array.isArray(a)) return { custom: [], hidden: [] }
    var out = [], seen = {}, src = Array.isArray(a.custom) ? a.custom : []
    for (var i = 0; i < src.length && out.length < MAX; i++) {
        var r = src[i]
        if (!r || typeof r !== "object") continue
        var name = clean(r.name), m = Math.floor(Number(r.m)), d = Math.floor(Number(r.d)), yearly = r.yearly === true
        var y = yearly ? 0 : Math.floor(Number(r.y))
        if (!name || !(m >= 0 && m <= 11) || !(d >= 1 && d <= 31)) continue
        if (!yearly && (!(y >= 1900 && y <= 2200) || d > daysInMonth(y, m))) continue
        if (yearly && d > daysInMonth(2024, m)) continue
        var id = Number(r.id)
        if (!isFinite(id) || id < 1 || seen[id]) id = nextId(out)
        seen[id] = true
        out.push({ id: id, name: name, m: m, d: d, y: y, yearly: yearly })
    }
    var hidden = []
    if (Array.isArray(a.hidden)) for (var j = 0; j < a.hidden.length; j++)
        if (typeof a.hidden[j] === "string" && hidden.indexOf(a.hidden[j]) < 0) hidden.push(a.hidden[j])
    return { custom: out, hidden: hidden }
}
function nextId(list) { var m = 0; for (var i = 0; i < list.length; i++) m = Math.max(m, list[i].id); return m + 1 }
function make(id, name, m, d, y, yearly) {
    var n = clean(name)
    if (!n) return null
    yearly = yearly === true
    if (!(m >= 0 && m <= 11) || !(d >= 1 && d <= daysInMonth(yearly ? 2024 : y, m))) return null
    return { id: id, name: n, m: m, d: d, y: yearly ? 0 : y, yearly: yearly }
}
// each of these returns a new data object, or null when the input is not acceptable
function add(data, name, m, d, y, yearly) {
    if (data.custom.length >= MAX) return null
    var e = make(nextId(data.custom), name, m, d, y, yearly)
    return e ? { custom: data.custom.concat([e]), hidden: data.hidden } : null
}
function update(data, id, name, m, d, y, yearly) {
    var e = make(id, name, m, d, y, yearly)
    if (!e) return null
    return { custom: data.custom.map(function (c) { return c.id === id ? e : c }), hidden: data.hidden }
}
function remove(data, id) { return { custom: data.custom.filter(function (c) { return c.id !== id }), hidden: data.hidden } }
function hide(data, key) { return data.hidden.indexOf(key) >= 0 ? data : { custom: data.custom, hidden: data.hidden.concat([key]) } }
function restoreAll(data) { return { custom: data.custom, hidden: [] } }
// builtins: [[key, Date or null], ...]. Returns [{key, id, name, builtin, yearly, date, days, done}] sorted by
// days left; one-off countdowns whose day has passed (days < 0, done) go to the end, most recent first.
function build(builtins, data, today) {
    var l = [], i
    for (i = 0; i < builtins.length; i++) {
        var b = builtins[i]
        if (!b[1] || data.hidden.indexOf(b[0]) >= 0) continue
        l.push({ key: b[0], id: 0, name: b[0], builtin: true, yearly: true, date: b[1], days: daysBetween(today, b[1]) })
    }
    for (i = 0; i < data.custom.length; i++) {
        var c = data.custom[i], dt = occurrence(c, today)
        l.push({ key: "c" + c.id, id: c.id, name: c.name, builtin: false, yearly: c.yearly, date: dt, days: daysBetween(today, dt) })
    }
    var order = l.map(function (e, n) { e.order = n; e.done = e.days < 0; return e })
    order.sort(function (a, b) {
        if (a.done !== b.done) return a.done ? 1 : -1
        return a.done ? (b.days - a.days || a.order - b.order) : (a.days - b.days || a.order - b.order)
    })
    return order
}
if (typeof module !== "undefined") module.exports = { MAX: MAX, clean: clean, isLeap: isLeap, daysInMonth: daysInMonth, daysBetween: daysBetween, occurrence: occurrence,
    parse: parse, add: add, update: update, remove: remove, hide: hide, restoreAll: restoreAll, build: build }
