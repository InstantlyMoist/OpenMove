.pragma library
// Calcudoku generator and solver. Cages: {cells:[idx...], op:'+','-','x','/','=', t:target}
function shuffle(a) { for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t } return a }

function latin(n) {
    var g = [], i
    for (i = 0; i < n * n; i++) g.push(0)
    function fill(p) {
        if (p === n * n) return true
        var r = Math.floor(p / n), c = p % n, ds = []
        for (var d = 1; d <= n; d++) ds.push(d)
        shuffle(ds)
        for (var k = 0; k < ds.length; k++) {
            var d2 = ds[k], ok = true
            for (var q = 0; q < n; q++) if (g[r * n + q] === d2 || g[q * n + c] === d2) { ok = false; break }
            if (!ok) continue
            g[p] = d2
            if (fill(p + 1)) return true
            g[p] = 0
        }
        return false
    }
    fill(0)
    return g
}

function partition(n) {
    var cage = [], i
    for (i = 0; i < n * n; i++) cage.push(-1)
    var groups = [], order = []
    for (i = 0; i < n * n; i++) order.push(i)
    shuffle(order)
    for (var oi = 0; oi < order.length; oi++) {
        var s = order[oi]
        if (cage[s] >= 0) continue
        var r = Math.random(), size = r < 0.12 ? 1 : r < 0.62 ? 2 : r < 0.92 ? 3 : 4
        var cells = [s]; cage[s] = groups.length
        while (cells.length < size) {
            var cand = []
            cells.forEach(function(ci) {
                var rr = Math.floor(ci / n), cc = ci % n
                ;[[-1, 0], [1, 0], [0, -1], [0, 1]].forEach(function(d) {
                    var nr = rr + d[0], nc = cc + d[1]
                    if (nr < 0 || nr >= n || nc < 0 || nc >= n) return
                    var ni = nr * n + nc
                    if (cage[ni] < 0 && cand.indexOf(ni) < 0) cand.push(ni)
                })
            })
            if (!cand.length) break
            var pick = cand[Math.floor(Math.random() * cand.length)]
            cage[pick] = groups.length; cells.push(pick)
        }
        groups.push(cells)
    }
    return groups
}

function assign(sol, groups) {
    return groups.map(function(cells) {
        var vs = cells.map(function(c) { return sol[c] }), op, t
        if (cells.length === 1) { op = '='; t = vs[0] }
        else if (cells.length === 2) {
            var a = Math.max(vs[0], vs[1]), b = Math.min(vs[0], vs[1]), ops = ['+', '-', 'x']
            if (a % b === 0) ops.push('/')
            op = ops[Math.floor(Math.random() * ops.length)]
            t = op === '+' ? a + b : op === '-' ? a - b : op === 'x' ? a * b : a / b
        } else {
            op = Math.random() < 0.55 ? '+' : 'x'
            t = vs.reduce(function(x, y) { return op === '+' ? x + y : x * y }, op === '+' ? 0 : 1)
        }
        return { cells: cells, op: op, t: t }
    })
}

function cageOk(cg, vals) {   // vals: array indexed by cell, 0 = empty. Checks full cages only
    var vs = []
    for (var i = 0; i < cg.cells.length; i++) { var v = vals[cg.cells[i]]; if (!v) return true; vs.push(v) }
    return cageValue(cg, vs)
}
function cageValue(cg, vs) {
    if (cg.op === '=') return vs[0] === cg.t
    if (cg.op === '+') return vs.reduce(function(a, b) { return a + b }, 0) === cg.t
    if (cg.op === 'x') return vs.reduce(function(a, b) { return a * b }, 1) === cg.t
    var a = Math.max(vs[0], vs[1]), b = Math.min(vs[0], vs[1])
    return cg.op === '-' ? a - b === cg.t : a / b === cg.t
}

function countSolutions(n, cages, limit) {
    var cageOf = [], i
    cages.forEach(function(cg, k) { cg.cells.forEach(function(c) { cageOf[c] = k }) })
    var g = []; for (i = 0; i < n * n; i++) g.push(0)
    var lastCell = cages.map(function(cg) { return Math.max.apply(null, cg.cells) })
    var count = 0
    function partialOk(cg) {   // prune: sum/product overshoot
        if (cg.op === '+') { var s = 0, e = 0; cg.cells.forEach(function(c) { if (g[c]) s += g[c]; else e++ }); return s + e <= cg.t && s + e * n >= cg.t }
        if (cg.op === 'x') { var p = 1, e2 = 0; cg.cells.forEach(function(c) { if (g[c]) p *= g[c]; else e2++ }); return cg.t % p === 0 }
        return true
    }
    function rec(p) {
        if (count >= limit) return
        if (p === n * n) { count++; return }
        var r = Math.floor(p / n), c = p % n, k = cageOf[p], cg = cages[k]
        for (var d = 1; d <= n; d++) {
            var ok = true
            for (var q = 0; q < n; q++) if ((q < c && g[r * n + q] === d) || (q < r && g[q * n + c] === d)) { ok = false; break }
            if (!ok) continue
            g[p] = d
            if (partialOk(cg) && (lastCell[k] !== p || cageOk(cg, g))) rec(p + 1)
            g[p] = 0
            if (count >= limit) return
        }
    }
    rec(0)
    return count
}

function generate(n) {
    var best = null
    for (var t = 0; t < 400; t++) {
        var sol = latin(n), cages = assign(sol, partition(n))
        if (countSolutions(n, cages, 2) === 1) return { n: n, sol: sol, cages: cages, unique: true }
        if (!best) best = { n: n, sol: sol, cages: cages, unique: false }
    }
    return best
}
