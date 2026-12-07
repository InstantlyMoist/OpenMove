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
    if (n <= 12 && canFinish(b, limit === undefined ? 8000 : limit) === false) return "hopeless"
    return "play"
}
if (typeof module !== "undefined") module.exports = { start: start, jumps: jumps, pegs: pegs, anyMove: anyMove, apply: apply, canFinish: canFinish, status: status }
