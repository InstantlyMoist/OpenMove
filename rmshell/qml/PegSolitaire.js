.pragma library
// Peg solitaire (English board, 7x7 grid with the corners cut off). Cells: -1 off board, 0 hole, 1 peg.
function start() {
    var a = []
    for (var i = 0; i < 49; i++) { var r = Math.floor(i / 7), c = i % 7; a.push((r < 2 || r > 4) && (c < 2 || c > 4) ? -1 : (i === 24 ? 0 : 1)) }
    return a
}
var DIRS = [[0, 1], [0, -1], [1, 0], [-1, 0]]
// jumps of the peg at i: [[landingCell, jumpedCell], ...]
function jumps(b, i) {
    var out = [], r = Math.floor(i / 7), c = i % 7
    for (var k = 0; k < 4; k++) {
        var d = DIRS[k], mr = r + d[0], mc = c + d[1], tr = r + 2 * d[0], tc = c + 2 * d[1]
        if (tr < 0 || tr > 6 || tc < 0 || tc > 6) continue
        if (b[mr * 7 + mc] === 1 && b[tr * 7 + tc] === 0) out.push([tr * 7 + tc, mr * 7 + mc])
    }
    return out
}
function pegs(b) { var n = 0; for (var i = 0; i < b.length; i++) if (b[i] === 1) n++; return n }
function anyMove(b) { for (var i = 0; i < b.length; i++) if (b[i] === 1 && jumps(b, i).length) return true; return false }
function apply(b, from, to, over) { var a = b.slice(); a[from] = 0; a[over] = 0; a[to] = 1; return a }
// Can the position still be played down to a single peg? true / false, or null when the node budget ran out
// (then nothing is claimed). Depth-first with a visited set.
function canFinish(b, limit) {
    var seen = {}, count = 0, over = false
    function dfs(s) {
        if (pegs(s) === 1) return true
        var k = s.join("")
        if (seen[k]) return false
        seen[k] = true
        if (++count > limit) { over = true; return false }
        for (var i = 0; i < 49; i++) {
            if (s[i] !== 1) continue
            var js = jumps(s, i)
            for (var j = 0; j < js.length; j++) {
                if (dfs(apply(s, i, js[j][0], js[j][1]))) return true
                if (over) return false
            }
        }
        return false
    }
    var ok = dfs(b)
    return ok ? true : (over ? null : false)
}
// "won" (one peg) | "stuck" (several pegs, no jump) | "hopeless" (jumps exist but no way to one peg) | "play"
function status(b, limit) {
    var n = pegs(b)
    if (n <= 1) return "won"
    if (!anyMove(b)) return "stuck"
    if (n <= 12 && canFinish(b, limit === undefined ? 3000 : limit) === false) return "hopeless"
    return "play"
}
// Winning lines found so far, as position -> next jump, so that following the hints costs nothing after the first search.
var lineCache = {}
// A line of jumps down to one peg by a capped depth-first search (visited set; jumps that leave the pegs nearest the
// middle are tried first). Returns { line: [{from, to, over}, ...] or null, over: true when the cap ran out }.
function solveLine(b, limit) {
    var seen = {}, count = 0, over = false, line = []
    function weight(s) { var w = 0; for (var i = 0; i < 49; i++) if (s[i] === 1) w += Math.abs(Math.floor(i / 7) - 3) + Math.abs(i % 7 - 3); return w }
    function moves(s) {
        var out = []
        for (var i = 0; i < 49; i++) {
            if (s[i] !== 1) continue
            var js = jumps(s, i)
            for (var j = 0; j < js.length; j++) { var n = apply(s, i, js[j][0], js[j][1]); out.push({ from: i, to: js[j][0], over: js[j][1], n: n, w: weight(n) }) }
        }
        out.sort(function(a, c) { return a.w - c.w })
        return out
    }
    function dfs(s) {
        if (pegs(s) === 1) return true
        var k = s.join("")
        if (seen[k]) return false
        seen[k] = true
        if (++count > limit) { over = true; return false }
        var ms = moves(s)
        for (var i = 0; i < ms.length; i++) {
            if (dfs(ms[i].n)) { line.push({ from: ms[i].from, to: ms[i].to, over: ms[i].over }); return true }
            if (over) return false
        }
        return false
    }
    if (dfs(b)) return { line: line.reverse(), over: false }
    return { line: null, over: over }
}
function remember(b, line) {
    var cur = b
    for (var i = 0; i < line.length; i++) { lineCache[cur.join("")] = line[i]; cur = apply(cur, line[i].from, line[i].to, line[i].over) }
}
// A full solution from the starting position (found offline with solveLine), so the very first hint is instant.
var OPENING = "10-24 15-17 2-16 4-2 29-15 18-4 20-18 34-20 33-19 23-9 2-16 37-23 23-9 14-16 28-14 17-15 14-16 9-23 25-11 4-18 23-25 25-11 20-18 11-25 31-33 46-32 44-46 25-39 46-32 33-31 38-24"
// A jump that keeps a win possible: { from, to, over, win }. win is true when a line down to one peg is known through
// this jump; false when the search cap ran out (the jump is then only the one the search liked best, no win is claimed).
// { hopeless: true } when the search ran out of lines without a win. null when no jump exists.
function hint(b, limit) {
    if (!OPENING_SEEDED) {
        OPENING_SEEDED = true
        var line = OPENING.split(" ").map(function(m) { var p = m.split("-"); var f = Number(p[0]), t = Number(p[1]); return { from: f, to: t, over: (f + t) / 2 } })
        remember(start(), line)
    }
    var c = lineCache[b.join("")]
    if (c) return { from: c.from, to: c.to, over: c.over, win: true }
    var r = solveLine(b, limit || 8000)
    if (r.line && r.line.length) { remember(b, r.line); return { from: r.line[0].from, to: r.line[0].to, over: r.line[0].over, win: true } }
    if (!anyMove(b)) return null
    if (!r.over) return { hopeless: true, win: false }       // every line was tried: one peg can no longer be reached
    // no win found (cap hit, or none exists): the jump leaving the pegs closest to the middle, without claiming a win
    var best = null, bw = 1e9
    for (var i = 0; i < 49; i++) {
        if (b[i] !== 1) continue
        var js = jumps(b, i)
        for (var j = 0; j < js.length; j++) {
            var n = apply(b, i, js[j][0], js[j][1]), w = 0
            for (var q = 0; q < 49; q++) if (n[q] === 1) w += Math.abs(Math.floor(q / 7) - 3) + Math.abs(q % 7 - 3)
            if (w < bw) { bw = w; best = { from: i, to: js[j][0], over: js[j][1], win: false } }
        }
    }
    return best
}
var OPENING_SEEDED = false
if (typeof module !== "undefined") module.exports = { start: start, jumps: jumps, pegs: pegs, anyMove: anyMove, apply: apply, canFinish: canFinish, status: status, hint: hint, solveLine: solveLine }
