.pragma library
// Reminders: data/reminders.json is an array of {id, text, due, time, done}.
// due = local midnight (ms) of the day, plus the time of day when `time` is true; 0 = no date.
var MAX = 200
function clean(s) { return String(s || "").replace(/\s+/g, " ").trim().slice(0, 80) }
function dayStart(ms) { var d = new Date(ms); return new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime() }
function parse(txt) {
    var a
    try { a = JSON.parse(txt || "[]") } catch (e) { return [] }
    if (!Array.isArray(a)) return []
    var out = [], seen = {}
    for (var i = 0; i < a.length; i++) {
        var r = a[i]
        if (!r || typeof r !== "object") continue
        var t = clean(r.text)
        if (!t) continue
        var id = Number(r.id)
        if (!isFinite(id) || seen[id]) id = (out.length ? Math.max.apply(null, out.map(function (x) { return x.id })) : 0) + 1
        seen[id] = true
        var due = Number(r.due)
        if (!isFinite(due) || due < 0) due = 0
        out.push({ id: id, text: t, due: due, time: due > 0 && r.time === true, done: r.done === true })
    }
    return out
}
function nextId(list) { var m = 0; for (var i = 0; i < list.length; i++) m = Math.max(m, list[i].id); return m + 1 }
function add(list, text, due, time) {
    var t = clean(text)
    if (!t || list.length >= MAX) return null
    due = Number(due) > 0 ? Number(due) : 0
    return list.concat([{ id: nextId(list), text: t, due: due, time: due > 0 && time === true, done: false }])
}
function update(list, id, text, due, time) {
    var t = clean(text)
    if (!t) return null
    due = Number(due) > 0 ? Number(due) : 0
    return list.map(function (r) { return r.id === id ? { id: id, text: t, due: due, time: due > 0 && time === true, done: r.done } : r })
}
function toggle(list, id) { return list.map(function (r) { return r.id === id ? { id: r.id, text: r.text, due: r.due, time: r.time, done: !r.done } : r }) }
function remove(list, id) { return list.filter(function (r) { return r.id !== id }) }
function clearDone(list) { return list.filter(function (r) { return !r.done }) }
// open and dated soonest first, then open undated, then done (dated ones first as well); ties keep the saved order
function sort(list) {
    var rank = function (r) { return (r.done ? 2 : 0) + (r.due > 0 ? 0 : 1) }
    return list.map(function (r, i) { return [r, i] }).sort(function (a, b) {
        var x = a[0], y = b[0], d = rank(x) - rank(y)
        if (d) return d
        if (x.due !== y.due && x.due > 0 && y.due > 0) return x.due - y.due
        return a[1] - b[1]
    }).map(function (p) { return p[0] })
}
function overdue(r, now) { return !r.done && r.due > 0 && (r.time ? r.due < now : r.due < dayStart(now)) }
function openList(list) { return sort(list).filter(function (r) { return !r.done }) }
function next(txt, now, n) { return openList(parse(txt)).slice(0, n) }
function pad(n) { return (n < 10 ? "0" : "") + n }
function clock(ms) { var d = new Date(ms); return pad(d.getHours()) + ":" + pad(d.getMinutes()) }
// "today 14:00", "tomorrow", "overdue", "Fri 18 Dec"; t translates, fmt(date, pattern) formats a date
function when(r, now, t, fmt, h24) {   // h24 false: "2:00 PM" (the clock setting)
    if (!(r.due > 0)) return ""
    var diff = Math.round((dayStart(r.due) - dayStart(now)) / 86400000), c = r.time ? " " + (h24 === false ? fmt(new Date(r.due), "h:mm AP") : clock(r.due)) : ""
    if (overdue(r, now)) return diff < -1 || !r.time ? t("overdue") : t("today") + c
    if (diff === 0) return t("today") + c
    if (diff === 1) return t("tomorrow") + c
    return fmt(new Date(r.due), "ddd d MMM") + c
}
function line(r, now, t, fmt, h24) { var w = when(r, now, t, fmt, h24); return r.text + (w ? "  ·  " + w : "") }
// one line for the Today panel: "Dentist (overdue), Call mum (today 14:00)"
function summary(list, now, t, fmt, h24) {
    return list.map(function (r) { var w = when(r, now, t, fmt, h24); return w ? r.text + " (" + w + ")" : r.text }).join(", ")
}
