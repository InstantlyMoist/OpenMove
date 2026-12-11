.pragma library
// Word Hive helpers. Words are masked to a 26-bit letter set for fast filtering.
function mask(w) { var m = 0; for (var i = 0; i < w.length; i++) m |= 1 << (w.charCodeAt(i) - 97); return m }
function bits(m) { var n = 0; while (m) { n += m & 1; m >>>= 1 } return n }
function prepare(text) {
    var words = [], masks = [], pang = []
    text.split("\n").forEach(function(w) {
        if (w.length < 4 || !/^[a-z]+$/.test(w)) return
        var m = mask(w); words.push(w); masks.push(m)
        if (bits(m) === 7 && (m & (1 << 18)) === 0) pang.push(m)       // 7 distinct letters, no 's'
    })
    return { words: words, masks: masks, pang: pang }
}
function solve(p, set, centre) {
    var c = 1 << (centre.charCodeAt(0) - 97), out = []
    for (var i = 0; i < p.words.length; i++) { var m = p.masks[i]; if ((m & ~set) === 0 && (m & c)) out.push(p.words[i]) }
    return out
}
function points(w, set) { return (w.length === 4 ? 1 : w.length) + (mask(w) === set ? 7 : 0) }
function total(list, set) { return list.reduce(function(a, w) { return a + points(w, set) }, 0) }
function letters(set) { var s = []; for (var i = 0; i < 26; i++) if (set & (1 << i)) s.push(String.fromCharCode(97 + i)); return s }
function pick(p, rnd) {
    if (!p.pang.length) return null
    for (var t = 0; t < 60; t++) {
        var set = p.pang[Math.floor(rnd() * p.pang.length)], ls = letters(set)
        var centre = ls[Math.floor(rnd() * 7)], list = solve(p, set, centre)
        if (list.length >= 22 && list.length <= 110) return { set: set, centre: centre, outer: ls.filter(function(x) { return x !== centre }), list: list }
    }
    return null
}
var ranks = [["Newbie", 0], ["Novice", 3], ["Good", 9], ["Solid", 16], ["Nice", 24], ["Great", 33], ["Amazing", 45], ["Genius", 60]]
// t: "Newbie"  // t: "Novice"  // t: "Good"  // t: "Solid"  // t: "Nice"  // t: "Great"  // t: "Amazing"  // t: "Genius"
function rank(score, max) {
    var pct = max ? 100 * score / max : 0, r = 0
    for (var i = 0; i < ranks.length; i++) if (pct >= ranks[i][1]) r = i
    return r
}

// Hint: the shortest word not found yet (alphabetical among equals). Returns {word, len, start} or null.
function hint(list, found) {
    var best = null
    for (var i = 0; i < list.length; i++) {
        var w = list[i]
        if (found.indexOf(w) >= 0) continue
        if (!best || w.length < best.length || (w.length === best.length && w < best)) best = w
    }
    return best ? { word: best, len: best.length, start: best.slice(0, 2) } : null
}

if (typeof module !== "undefined") module.exports = { mask: mask, prepare: prepare, solve: solve, points: points, hint: hint }
