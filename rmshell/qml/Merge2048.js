.pragma library
// board: array of 16 ints (0 empty, else tile value); dir 0=left 1=up 2=right 3=down
function line(a) {
    var v = a.filter(function(x) { return x }), out = [], sc = 0
    for (var i = 0; i < v.length; i++) {
        if (i + 1 < v.length && v[i] === v[i + 1]) { out.push(v[i] * 2); sc += v[i] * 2; i++ } else out.push(v[i])
    }
    while (out.length < 4) out.push(0)
    return { l: out, s: sc }
}
function move(b, dir) {
    var nb = b.slice(), score = 0
    for (var k = 0; k < 4; k++) {
        var idx = []
        for (var j = 0; j < 4; j++) {
            if (dir === 0) idx.push(k * 4 + j)
            else if (dir === 2) idx.push(k * 4 + 3 - j)
            else if (dir === 1) idx.push(j * 4 + k)
            else idx.push((3 - j) * 4 + k)
        }
        var r = line(idx.map(function(i) { return b[i] }))
        score += r.s
        for (j = 0; j < 4; j++) nb[idx[j]] = r.l[j]
    }
    var moved = nb.some(function(v, i) { return v !== b[i] })
    return { b: nb, score: score, moved: moved }
}
function addTile(b) {
    var e = []; b.forEach(function(v, i) { if (!v) e.push(i) })
    if (!e.length) return b
    var nb = b.slice(); nb[e[Math.floor(Math.random() * e.length)]] = Math.random() < 0.9 ? 2 : 4
    return nb
}
function canMove(b) { for (var d = 0; d < 4; d++) if (move(b, d).moved) return true; return false }
function fresh() { return addTile(addTile(new Array(16).fill(0))) }
