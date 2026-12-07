.pragma library
// Ghost helpers: sorted word index, prefix checks, and the tablet's letter choice.
var AZ = "abcdefghijklmnopqrstuvwxyz"

// {arr: sorted words of 3 to 8 letters, set: membership}
function build(text) {
    var arr = [], set = {}
    var lines = (text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
        var w = lines[i].trim()
        if (w.length < 3 || w.length > 8 || !/^[a-z]+$/.test(w) || set[w]) continue
        set[w] = true; arr.push(w)
    }
    arr.sort()
    return { arr: arr, set: set }
}

// True if some word starts with p (binary search over the sorted list).
function isPrefix(idx, p) {
    var lo = 0, hi = idx.arr.length
    while (lo < hi) {
        var mid = (lo + hi) >> 1
        if (idx.arr[mid] < p) lo = mid + 1; else hi = mid
    }
    return lo < idx.arr.length && idx.arr[lo].indexOf(p) === 0
}

// A fragment of 4 or more letters that is a word completes a word and loses the round.
function completes(idx, f) { return f.length >= 4 && !!idx.set[f] }

// Letters c such that frag + c is still a prefix of a word and does not complete one.
function safeLetters(idx, frag) {
    var out = []
    for (var k = 0; k < 26; k++) {
        var nf = frag + AZ[k]
        if (isPrefix(idx, nf) && !completes(idx, nf)) out.push(AZ[k])
    }
    return out
}

// The tablet's letter: among safe letters, the one that leaves the player the fewest safe replies
// (ties broken at random). Returns "" when the tablet has no safe letter.
function tabletLetter(idx, frag, rnd) {
    var best = Infinity, pool = []
    var mine = safeLetters(idx, frag)
    for (var i = 0; i < mine.length; i++) {
        var left = safeLetters(idx, frag + mine[i]).length
        if (left < best) { best = left; pool = [mine[i]] } else if (left === best) pool.push(mine[i])
    }
    if (!pool.length) return ""
    return pool[Math.floor(rnd() * pool.length)]
}

// Hint: the best safe letter to add, the one that leaves the tablet the fewest safe replies (alphabetical among
// equals). Returns {letter, left, safe} or null when every letter loses.
function hint(idx, frag) {
    var safe = safeLetters(idx, frag), best = null, bestLeft = Infinity
    for (var i = 0; i < safe.length; i++) {
        var left = safeLetters(idx, frag + safe[i]).length
        if (left < bestLeft) { bestLeft = left; best = safe[i] }
    }
    return best ? { letter: best, left: bestLeft, safe: safe } : null
}

if (typeof module !== "undefined") module.exports = { build: build, isPrefix: isPrefix, completes: completes, safeLetters: safeLetters, hint: hint }
