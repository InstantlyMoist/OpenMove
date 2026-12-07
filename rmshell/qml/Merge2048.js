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

// Board quality for the hint search: many empty cells, big tiles lined up along one edge (monotone rows and columns),
// the biggest tile in a corner, and neighbours of similar size (so they can merge).
function evaluate(b) {
    var empty = 0, mono = 0, smooth = 0, mx = 0, i, j
    for (i = 0; i < 16; i++) { if (!b[i]) empty++; if (b[i] > mx) mx = b[i] }
    function lg(v) { return v ? Math.log(v) / Math.LN2 : 0 }
    for (i = 0; i < 4; i++) {
        var up = 0, down = 0, left = 0, right = 0
        for (j = 0; j < 3; j++) {
            var r1 = lg(b[i * 4 + j]), r2 = lg(b[i * 4 + j + 1]), c1 = lg(b[j * 4 + i]), c2 = lg(b[(j + 1) * 4 + i])
            if (r1 > r2) left += r1 - r2; else right += r2 - r1
            if (c1 > c2) up += c1 - c2; else down += c2 - c1
            if (b[i * 4 + j] && b[i * 4 + j + 1]) smooth -= Math.abs(r1 - r2)
            if (b[j * 4 + i] && b[(j + 1) * 4 + i]) smooth -= Math.abs(c1 - c2)
        }
        mono -= Math.min(left, right) + Math.min(up, down)
    }
    var corner = (b[0] === mx || b[3] === mx || b[12] === mx || b[15] === mx) ? lg(mx) : 0
    return 270 * empty + 47 * mono + 11 * smooth + 60 * corner
}
// Expectimax over `depth` of your moves; the computer's tile (2 with 90%, 4 with 10%) is averaged over the empty cells,
// sampling at most `sample` of them to keep it quick.
function expect(b, depth, sample) {
    if (depth === 0) return evaluate(b)
    var best = -1e9
    for (var d = 0; d < 4; d++) {
        var r = move(b, d)
        if (!r.moved) continue
        var empties = []
        for (var i = 0; i < 16; i++) if (!r.b[i]) empties.push(i)
        var step = Math.max(1, Math.ceil(empties.length / sample)), tot = 0, cnt = 0
        for (var k = 0; k < empties.length; k += step) {
            for (var t = 0; t < 2; t++) {
                var nb = r.b.slice(); nb[empties[k]] = t ? 4 : 2
                var w = t ? 0.1 : 0.9
                tot += w * (depth === 1 ? evaluate(nb) : expect(nb, depth - 1, sample)); cnt += w
            }
        }
        var v = cnt ? tot / cnt + r.score : evaluate(r.b)
        if (v > best) best = v
    }
    return best === -1e9 ? evaluate(b) : best
}
// The move (0 left, 1 up, 2 right, 3 down) a short expectimax search prefers, or -1 if none moves.
function hint(b) {
    var best = -1, bestV = -1e12
    for (var d = 0; d < 4; d++) {
        var r = move(b, d)
        if (!r.moved) continue
        var empties = []
        for (var i = 0; i < 16; i++) if (!r.b[i]) empties.push(i)
        var tot = 0, cnt = 0, step = Math.max(1, Math.ceil(empties.length / 8))
        for (var k = 0; k < empties.length; k += step) {
            for (var t = 0; t < 2; t++) {
                var nb = r.b.slice(); nb[empties[k]] = t ? 4 : 2
                var w = t ? 0.1 : 0.9
                tot += w * expect(nb, 1, 6); cnt += w
            }
        }
        var v = (cnt ? tot / cnt : evaluate(r.b)) + r.score
        if (v > bestV) { bestV = v; best = d }
    }
    return best
}
if (typeof module !== "undefined") module.exports = { line: line, move: move, addTile: addTile, canMove: canMove, fresh: fresh, evaluate: evaluate, hint: hint }
