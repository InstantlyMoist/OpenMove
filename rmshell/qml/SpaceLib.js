.pragma library
// Launch Library 2 (The Space Devs) helpers: parsing and countdowns.
var URL = "https://ll.thespacedevs.com/2.2.0/launch/upcoming/?limit=10";
var DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
var MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
function pad2(n) { return (n < 10 ? "0" : "") + n }
// Time until liftoff as a short countdown: "T-3d 04h 12m", "T-4h 12m", "T-12m".
// t: "TIME TBD"
// t: "WINDOW PASSED"
// t: "T-under 1m"
function countdown(netIso, nowMs) {
    var t = Date.parse(netIso);
    if (isNaN(t)) return "TIME TBD";
    var diff = t - nowMs;
    if (diff < 0) return "WINDOW PASSED";
    var mins = Math.floor(diff / 60000);
    var d = Math.floor(mins / 1440), h = Math.floor((mins % 1440) / 60), m = mins % 60;
    if (d > 0) return "T-" + d + "d " + pad2(h) + "h " + pad2(m) + "m";
    if (h > 0) return "T-" + h + "h " + pad2(m) + "m";
    if (m > 0) return "T-" + m + "m";
    return "T-under 1m";
}
// Local date and time as "Sat 12 Dec · 14:30".
function when(netIso, clock24, dateFormat) {
    var d = new Date(netIso);
    if (isNaN(d.getTime())) return "";
    var hh = d.getHours(), tm = clock24 === false ? (hh % 12 || 12) + ":" + pad2(d.getMinutes()) + (hh < 12 ? " AM" : " PM") : pad2(hh) + ":" + pad2(d.getMinutes());
    var dm = dateFormat === "mdy" ? MONTHS[d.getMonth()] + " " + d.getDate() : dateFormat === "ymd" ? d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate()) : d.getDate() + " " + MONTHS[d.getMonth()];
    return DAYS[d.getDay()] + " " + dm + "  ·  " + tm;
}
// Status colour role: "go" green, "tbd" amber, "other" grey.
function tone(abbrev) {
    var a = String(abbrev || "").toLowerCase();
    if (a === "go") return "go";
    if (a === "tbd" || a === "tbc") return "tbd";
    return "other";
}
// Raw API response -> list of launch records (missing fields stay empty).
function parse(json) {
    var list = json && Array.isArray(json.results) ? json.results : [];
    return list.map(function (r) {
        var st = r.status || {};
        var pad = r.pad || {};
        var mis = r.mission || {};
        var prov = r.launch_service_provider || {};
        return {
            id: r.id || r.name, name: String(r.name || "Unnamed launch"), net: r.net || "",
            status: st.name || "", abbrev: st.abbrev || st.name || "", tone: tone(st.abbrev || st.name),
            provider: prov.name || "", pad: pad.name || "", location: (pad.location && pad.location.name) || "",
            mission: mis.name || "", desc: String(mis.description || "").replace(/\s+/g, " ").trim()
        };
    });
}
