.pragma library
function press(b, i) {
    var a = b.slice(), r = Math.floor(i / 5), c = i % 5
    a[i] ^= 1
    if (r > 0) a[i - 5] ^= 1
    if (r < 4) a[i + 5] ^= 1
    if (c > 0) a[i - 1] ^= 1
    if (c < 4) a[i + 1] ^= 1
    return a
}
function parFor(level) { return Math.min(2 + level, 15) }
// Start from all-dark and press k distinct random cells: solvable in at most k presses by construction.
function generate(level) {
    var k = parFor(level)
    for (;;) {
        var b = new Array(25).fill(0), cells = []
        for (var i = 0; i < 25; i++) cells.push(i)
        for (i = 0; i < k; i++) { var j = i + Math.floor(Math.random() * (25 - i)); var t = cells[i]; cells[i] = cells[j]; cells[j] = t; b = press(b, cells[i]) }
        if (b.some(function(v) { return v })) return { b: b, par: k }
    }
}
function solved(b) { return b.every(function(v) { return !v }) }
