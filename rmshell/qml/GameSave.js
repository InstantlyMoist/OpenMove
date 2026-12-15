.pragma library
// Helpers for saving a game in progress (sys.writeData / sys.readData text) so it survives leaving the app.
// A game keeps its progress in its own data name (usually "<game>_game") and writes "" when the game ends,
// so a finished game starts fresh next time.

// Parses saved text; returns the object, or null for empty, broken or rejected data (ok(o) is an optional check).
function parse(text, ok) {
    if (!text) return null
    var o
    try { o = JSON.parse(text) } catch (e) { return null }
    if (!o || typeof o !== "object" || Array.isArray(o)) return null
    if (ok) { try { if (!ok(o)) return null } catch (e2) { return null } }
    return o
}

// true when a is an array of exactly len items
function isArr(a, len) { return Array.isArray(a) && (len === undefined || a.length === len) }

// true when v is an integer between lo and hi
function isInt(v, lo, hi) { return typeof v === "number" && Math.floor(v) === v && v >= lo && v <= hi }

// Seconds played so far, for a timer that started at startT (ms).
function elapsedSec(now, startT) { return Math.max(0, Math.round((now - startT) / 1000)) }

// The start time (ms) that makes a timer show sec seconds already played.
function startFor(now, sec) { return now - Math.max(0, Number(sec) || 0) * 1000 }

if (typeof module !== "undefined") module.exports = { parse: parse, isArr: isArr, isInt: isInt, elapsedSec: elapsedSec, startFor: startFor }
