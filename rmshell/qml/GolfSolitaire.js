.pragma library
// Golf Solitaire rules. cols: 7 arrays of {r,s}, last card = the playable one. A card plays on the waste top when
// its rank is one higher or lower (no wrap round from K to A).
function adj(a, b) { return Math.abs(a - b) === 1 }
function anyMove(cols, wtop) {
    if (!wtop) return false
    for (var i = 0; i < cols.length; i++) {
        var c = cols[i]
        if (c.length && adj(c[c.length - 1].r, wtop.r)) return true
    }
    return false
}
// "play" | "won" | "stuck". Stuck needs an empty stock (drawing is always legal) and no playable column.
function status(cols, stock, waste) {
    var left = 0
    for (var i = 0; i < cols.length; i++) left += cols[i].length
    if (left === 0) return "won"
    if (stock.length > 0) return "play"
    return anyMove(cols, waste.length ? waste[waste.length - 1] : null) ? "play" : "stuck"
}
if (typeof module !== "undefined") module.exports = { adj: adj, anyMove: anyMove, status: status }
