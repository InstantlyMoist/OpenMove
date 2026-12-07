.pragma library
// Hint helpers for Word Grid and Hangman.

// Indices of tiles spelling w when walking through touching tiles (each tile once), or null.
// tiles are lowercase strings ("qu" is one tile); the grid is 4 x 4.
function tracePath(tiles, w) {
    function adj(a, b) { return Math.abs(Math.floor(a / 4) - Math.floor(b / 4)) <= 1 && Math.abs(a % 4 - b % 4) <= 1 }
    var used = {}, path = []
    function rec(pos, i) {
        if (pos === w.length) return true
        for (var k = 0; k < tiles.length; k++) {
            if (used[k] || (i >= 0 && !adj(i, k))) continue
            if (w.substr(pos, tiles[k].length) === tiles[k]) {
                used[k] = true; path.push(k)
                if (rec(pos + tiles[k].length, k)) return true
                used[k] = false; path.pop()
            }
        }
        return false
    }
    return rec(0, -1) ? path : null
}

// Word Grid hint: an unfound word on the grid, the shortest of 4+ letters (3 if none), alphabetical.
// words = array of lowercase words, found = array of found words. Returns {word, path} or null.
function gridWord(tiles, words, found) {
    var lt = tiles.map(function(t) { return t.toLowerCase() }), letters = {}
    lt.forEach(function(t) { for (var i = 0; i < t.length; i++) letters[t[i]] = 1 })
    var cands = []
    for (var i = 0; i < words.length; i++) {
        var w = words[i]
        if (w.length < 3 || w.length > 8 || found.indexOf(w) >= 0) continue
        var ok = true
        for (var k = 0; k < w.length; k++) if (!letters[w[k]]) { ok = false; break }
        if (ok) cands.push(w)
    }
    cands.sort(function(a, b) { var la = a.length < 4 ? 99 : a.length, lb = b.length < 4 ? 99 : b.length; return la - lb || (a < b ? -1 : a > b ? 1 : 0) })
    for (var j = 0; j < cands.length; j++) {
        var p = tracePath(lt, cands[j])
        if (p) return { word: cands[j], path: p }
    }
    return null
}

// Hangman hint: the unguessed letter that occurs most often in the word (first one in the word among equals).
// Returns "" when at most one distinct letter is left (revealing it would just win the game).
function hangmanLetter(word, guessed) {
    var cnt = {}, order = []
    for (var i = 0; i < word.length; i++) {
        var c = word[i]
        if (guessed.indexOf(c) >= 0) continue
        if (!cnt[c]) { cnt[c] = 0; order.push(c) }
        cnt[c]++
    }
    if (order.length < 2) return ""
    var best = order[0]
    order.forEach(function(c) { if (cnt[c] > cnt[best]) best = c })
    return best
}

if (typeof module !== "undefined") module.exports = { tracePath: tracePath, gridWord: gridWord, hangmanLetter: hangmanLetter }
