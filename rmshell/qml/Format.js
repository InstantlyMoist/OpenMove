.pragma library
// Pure formatting helpers (units, labels, date maths). No Qt, no root: settings are passed as arguments.
// Main.qml wraps these as root.temp(), root.dist(), ... so apps keep calling root.xxx.

function clockPattern(clock24) { return clock24 ? "HH:mm" : "h:mm AP" }
function temp(c, imperial) { return c === undefined || c === null || isNaN(c) ? "–" : Math.round(imperial ? c * 9 / 5 + 32 : c) + "°" }
function tempUnit(imperial) { return imperial ? "°F" : "°C" }
function dist(km, imperial, digits) { if (km === undefined || km === null || isNaN(km)) return "–"; var v = imperial ? km * 0.621371 : km; return v.toFixed(digits === undefined ? (v < 10 ? 1 : 0) : digits) + (imperial ? " mi" : " km") }
function speed(kmh, imperial) { if (kmh === undefined || kmh === null || isNaN(kmh)) return "–"; return Math.round(imperial ? kmh * 0.621371 : kmh) + (imperial ? " mph" : " km/h") }
function rain(mm, imperial) { return imperial ? (mm / 25.4).toFixed(2) + " in" : mm.toFixed(1) + " mm" }
// Qt.formatDate pattern for region.dateFormat ("dmy" | "mdy" | "ymd"); kind: "short" | "long" | "full"
function datePattern(kind, f) {
    if (kind === "long") return f === "mdy" ? "dddd MMMM d" : f === "ymd" ? "dddd yyyy-MM-dd" : "dddd d MMMM"
    if (kind === "full") return f === "mdy" ? "MMMM d, yyyy" : f === "ymd" ? "yyyy-MM-dd" : "d MMMM yyyy"
    return f === "mdy" ? "MMM d, yyyy" : f === "ymd" ? "yyyy-MM-dd" : "d MMM yyyy"
}
function minutesOf(hhmm) { var p = (hhmm || "").split(":"); return p.length < 2 ? -1 : parseInt(p[0]) * 60 + parseInt(p[1]) }
function hourLabel(h, clock24) {    // "15" -> "15" or "3p"
    var n = parseInt(h)
    return clock24 || isNaN(n) ? h : (n % 12 || 12) + (n < 12 ? "a" : "p")
}
function distM(m, imperial) {       // metres: short distances in m / ft, long ones in km / mi
    return m >= 1000 ? dist(m / 1000, imperial, 1) : imperial ? Math.round(m * 3.28084) + " ft" : m + " m"
}
function caps(t) { return String(t === undefined || t === null ? "" : t).toUpperCase() }
function tempColor(t) { return t <= 0 ? "#1f5fbf" : t <= 8 ? "#3f8fd0" : t <= 15 ? "#178a3c" : t <= 22 ? "#e09a00" : "#d4141c" }
function dayOfYear(d) { return Math.round((Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) - Date.UTC(d.getFullYear(), 0, 0)) / 86400000) }
function sameDay(a, b) { return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate() }
function isoWeek(d) {
    var t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
    var day = t.getUTCDay() || 7
    t.setUTCDate(t.getUTCDate() + 4 - day)
    var y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1))
    return Math.ceil(((t - y0) / 86400000 + 1) / 7)
}
// hm: function formatting "07:45" in the chosen clock style (root.hm)
function rainSummary(steps, hm) {
    if (!steps || !steps.length) return "No radar data"
    var first = -1, last = -1
    for (var i = 0; i < steps.length; i++) if (steps[i].mmh >= 0.1) { if (first < 0) first = i; last = i }
    if (first < 0) return "Dry for the next 2 hours"
    if (first === 0) return last === steps.length - 1 ? "Rain for the next 2 hours" : "Raining · dry from " + hm(steps[Math.min(last + 1, steps.length - 1)].time)
    return "Rain from " + hm(steps[first].time)
}

if (typeof module !== "undefined") module.exports = { clockPattern: clockPattern, temp: temp, tempUnit: tempUnit, dist: dist, speed: speed, rain: rain,
    datePattern: datePattern, minutesOf: minutesOf, hourLabel: hourLabel, distM: distM, caps: caps, tempColor: tempColor, dayOfYear: dayOfYear,
    sameDay: sameDay, isoWeek: isoWeek, rainSummary: rainSummary }
