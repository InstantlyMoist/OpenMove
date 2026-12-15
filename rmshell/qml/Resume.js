.pragma library
// Helpers for saving and restoring a game in progress.
// parse(text) -> object or null (never throws).  check(o, spec) -> true when every field of spec is present with that type:
// spec is { name: "array" | "number" | "string" | "boolean" | "object" }.
function parse(text) {
    try { var o = JSON.parse(text || "null"); return o && typeof o === "object" && !Array.isArray(o) ? o : null } catch (e) { return null }
}
function check(o, spec) {
    if (!o || typeof o !== "object") return false
    for (var k in spec) {
        var v = o[k], t = spec[k]
        if (v === undefined || v === null) return false
        if (t === "array" ? !Array.isArray(v) : t === "object" ? (typeof v !== "object" || Array.isArray(v)) : typeof v !== t) return false
    }
    return true
}
// Copy of a plain value (cards and piles are plain objects), so a saved state never shares objects with the live game.
function clone(v) { return JSON.parse(JSON.stringify(v)) }
if (typeof module !== "undefined") module.exports = { parse: parse, check: check, clone: clone }
