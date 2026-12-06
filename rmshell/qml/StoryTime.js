.pragma library
// helpers for Story Time
function tidy(t) {
    t = String(t || "").replace(/\*\*|__|#+ /g, "").replace(/\r/g, "").replace(/[ \t]+/g, " ").replace(/\n{3,}/g, "\n\n").trim()
    // drop a dangling unfinished sentence
    if (t && !/[.!?"”')]$/.test(t)) { var m = t.match(/^[\s\S]*[.!?]["”')]?/); if (m && m[0].length > t.length * 0.5) t = m[0] }
    return t
}
// two short "what happens next" ideas from free text; always returns exactly 2
function parseOptions(text) {
    var out = []
    String(text || "").split("\n").forEach(function(l) {
        l = l.replace(/^\s*(?:[-*•]|\(?[0-9A-Za-z][.):])\s*/, "").replace(/\*\*|"/g, "").trim()
        if (l.length > 3 && out.length < 2) out.push(l.length > 70 ? l.slice(0, 70).replace(/\s+\S*$/, "") + "…" : l.replace(/[.]$/, ""))
    })
    var def = ["They follow a mysterious sound", "They meet a new friend"]
    for (var i = 0; out.length < 2; i++) { if (out.indexOf(def[i]) < 0) out.push(def[i]); else out.push(def[1 - i]) }
    return out
}
function titleOf(hero, place) { return hero + " " + place }
