.pragma library
// Calendar events: [{ d: "yyyy-MM-dd", t: "" or "HH:mm", s: title, y: true when it repeats every year }]
function p2(n) { return (n < 10 ? "0" : "") + n }
function key(d) { return d.getFullYear() + "-" + p2(d.getMonth() + 1) + "-" + p2(d.getDate()) }
function parse(txt) { try { var a = JSON.parse(txt || "[]"); return Array.isArray(a) ? a.filter(function (e) { return e && typeof e.d === "string" && typeof e.s === "string" }) : [] } catch (e) { return [] } }
function on(list, k) {                       // events of day k, timed ones sorted, all-day first
    return list.filter(function (e) { return e.d === k || (e.y && e.d.slice(5) === k.slice(5)) })
               .sort(function (a, b) { return (a.t || "") < (b.t || "") ? -1 : (a.t || "") > (b.t || "") ? 1 : 0 })
}
function marks(list) {                       // set of "yyyy-MM-dd" / "MM-dd" (yearly) keys for the month grid
    var m = {}; for (var i = 0; i < list.length; i++) m[list[i].y ? list[i].d.slice(5) : list[i].d] = true; return m
}
function marked(m, k) { return m[k] === true || m[k.slice(5)] === true }
function next(list, from, days) {            // first day (from .. from+days) with events: { date, evs } or null
    for (var i = 0; i <= days; i++) {
        var d = new Date(from.getFullYear(), from.getMonth(), from.getDate() + i), e = on(list, key(d))
        if (e.length) return { date: d, evs: e, days: i }
    }
    return null
}
function line(evs) { return evs.map(function (e) { return (e.t ? e.t + " " : "") + e.s }).join(", ") }
// Scribbles: { "yyyy-MM": [[x0, y0, x1, y1, ...], ...] }, coordinates are ints 0..1000 of the pad
function pack(strokes) { return strokes.map(function (s) { var r = []; for (var i = 0; i < s.pts.length; i++) r.push(Math.round(s.pts[i][0] * 1000), Math.round(s.pts[i][1] * 1000)); return r }) }
function unpack(arr) {
    return (arr || []).map(function (f, n) { var p = []; for (var i = 0; i + 1 < f.length; i += 2) p.push([f[i] / 1000, f[i + 1] / 1000]); return { id: n, by: "", col: "#000000", pts: p } })
}
