.pragma library
// Word ladder helpers: word sets, one-letter neighbours, BFS shortest paths and puzzle generation.
var AZ = "abcdefghijklmnopqrstuvwxyz"

// Lowercase words of exactly `len` letters from a newline-separated list. Returns {arr, set}.
function prepare(text, len) {
    var arr = [], set = {}
    var lines = (text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
        var w = lines[i].trim()
        if (w.length === len && /^[a-z]+$/.test(w) && !set[w]) { set[w] = true; arr.push(w) }
    }
    return { arr: arr, set: set }
}

// Number of positions where a and b differ (words of equal length).
function diff(a, b) {
    var n = 0
    for (var i = 0; i < a.length; i++) if (a[i] !== b[i]) n++
    return n
}

// Words in `set` that differ from w in exactly one letter.
function neighbors(w, set) {
    var out = []
    for (var i = 0; i < w.length; i++) {
        for (var k = 0; k < 26; k++) {
            var c = AZ[k]
            if (c === w[i]) continue
            var cand = w.slice(0, i) + c + w.slice(i + 1)
            if (set[cand]) out.push(cand)
        }
    }
    return out
}

// Breadth-first search from `start`, up to `maxDepth` steps. Returns {dist, parent}.
function bfs(start, set, maxDepth) {
    var dist = {}, parent = {}, queue = [start], head = 0
    dist[start] = 0
    while (head < queue.length) {
        var w = queue[head++]
        if (dist[w] >= maxDepth) continue
        var ns = neighbors(w, set)
        for (var i = 0; i < ns.length; i++) {
            var n = ns[i]
            if (dist[n] === undefined) { dist[n] = dist[w] + 1; parent[n] = w; queue.push(n) }
        }
    }
    return { dist: dist, parent: parent }
}

// Shortest path start..target as an array of words, or null if unreachable within maxDepth.
function shortestPath(start, target, set, maxDepth) {
    var r = bfs(start, set, maxDepth)
    if (r.dist[target] === undefined) return null
    var path = [target], w = target
    while (w !== start) { w = r.parent[w]; path.unshift(w) }
    return path
}

// Check a ladder: consecutive words differ by one letter, all are in the set, last is target.
function verify(path, target, set) {
    if (!path.length || path[path.length - 1] !== target) return false
    for (var i = 0; i < path.length; i++) if (!set[path[i]]) return false
    for (var j = 1; j < path.length; j++) if (diff(path[j - 1], path[j]) !== 1) return false
    return true
}

// Generate a puzzle {start, target, path} whose shortest ladder has between minSteps and maxSteps steps.
function generate(prep, minSteps, maxSteps, rnd) {
    if (!prep.arr.length) return null
    for (var attempt = 0; attempt < 60; attempt++) {
        var start = prep.arr[Math.floor(rnd() * prep.arr.length)]
        var r = bfs(start, prep.set, maxSteps)
        var cands = []
        for (var w in r.dist) if (r.dist[w] >= minSteps && r.dist[w] <= maxSteps) cands.push(w)
        if (!cands.length) continue
        var target = cands[Math.floor(rnd() * cands.length)]
        var path = shortestPath(start, target, prep.set, maxSteps)
        if (path && verify(path, target, prep.set)) return { start: start, target: target, path: path }
    }
    return null
}

// Hint: the next word of a shortest ladder from `cur` to `target` that avoids words in `used` (a set).
// Returns the word, or null when the target cannot be reached within maxDepth steps.
function nextStep(cur, target, set, used, maxDepth) {
    var parent = {}, dist = {}, queue = [cur], head = 0
    dist[cur] = 0
    while (head < queue.length) {
        var w = queue[head++]
        if (w === target) break
        if (dist[w] >= maxDepth) continue
        var ns = neighbors(w, set)
        for (var i = 0; i < ns.length; i++) {
            var n = ns[i]
            if (dist[n] === undefined && !used[n]) { dist[n] = dist[w] + 1; parent[n] = w; queue.push(n) }
        }
    }
    if (dist[target] === undefined) return null
    var x = target
    while (parent[x] !== cur) x = parent[x]
    return x
}

if (typeof module !== "undefined") module.exports = { prepare: prepare, diff: diff, neighbors: neighbors, shortestPath: shortestPath, nextStep: nextStep }
