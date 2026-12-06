.pragma library
// Hashiwokakero (Bridges). Island: {x, y, d} (d = required bridges). Edge: {a, b, h (horizontal), cells:[x,y,...]}
function edgesOf(isl, n) {
    var at = {}, out = []
    isl.forEach(function(s, i) { at[s.y * n + s.x] = i })
    isl.forEach(function(s, i) {
        for (var dir = 0; dir < 2; dir++) {
            var dx = dir === 0 ? 1 : 0, dy = dir === 0 ? 0 : 1, x = s.x + dx, y = s.y + dy, cells = []
            while (x < n && y < n) {
                var j = at[y * n + x]
                if (j !== undefined) { out.push({ a: i, b: j, h: dir === 0, cells: cells }); break }
                cells.push(x, y); x += dx; y += dy
            }
        }
    })
    return out
}
function crossings(edges) {   // list of conflicting edge index lists
    var cr = edges.map(function() { return [] })
    for (var i = 0; i < edges.length; i++) for (var j = i + 1; j < edges.length; j++) {
        if (edges[i].h === edges[j].h) continue
        var A = edges[i].cells, B = edges[j].cells, hit = false
        for (var p = 0; p < A.length && !hit; p += 2) for (var q = 0; q < B.length; q += 2) if (A[p] === B[q] && A[p + 1] === B[q + 1]) { hit = true; break }
        if (hit) { cr[i].push(j); cr[j].push(i) }
    }
    return cr
}
function connected(isl, edges, val) {
    var par = isl.map(function(_, i) { return i })
    function f(a) { while (par[a] !== a) { par[a] = par[par[a]]; a = par[a] } return a }
    edges.forEach(function(e, k) { if (val[k] > 0) par[f(e.a)] = f(e.b) })
    var r = f(0)
    for (var i = 1; i < isl.length; i++) if (f(i) !== r) return false
    return true
}
function solve(isl, n, limit) {   // returns {count, sol}
    var edges = edgesOf(isl, n), cr = crossings(edges), m = edges.length
    var inc = isl.map(function() { return [] })
    edges.forEach(function(e, k) { inc[e.a].push(k); inc[e.b].push(k) })
    var order = []
    for (var k0 = 0; k0 < m; k0++) order.push(k0)
    order.sort(function(p, q) { return Math.min(edges[p].a, edges[p].b) - Math.min(edges[q].a, edges[q].b) || p - q })
    var val = edges.map(function() { return -1 }), rem = isl.map(function(s) { return s.d })
    var un = inc.map(function(l) { return l.length })        // unassigned edges per island
    var count = 0, sol = null, nodes = 0
    function rec(pi) {
        if (count >= limit || nodes > 400000) return
        nodes++
        if (pi === m) {
            for (var i = 0; i < rem.length; i++) if (rem[i] !== 0) return
            if (!connected(isl, edges, val)) return
            count++; if (!sol) sol = val.slice(); return
        }
        var e = order[pi], a = edges[e].a, b = edges[e].b
        var blocked = false
        for (var c = 0; c < cr[e].length; c++) if (val[cr[e][c]] > 0) { blocked = true; break }
        un[a]--; un[b]--
        for (var v = 0; v <= (blocked ? 0 : 2); v++) {
            if (v > rem[a] || v > rem[b]) break
            rem[a] -= v; rem[b] -= v; val[e] = v
            if (rem[a] <= 2 * un[a] && rem[b] <= 2 * un[b]) rec(pi + 1)
            rem[a] += v; rem[b] += v; val[e] = -1
            if (count >= limit) break
        }
        un[a]++; un[b]++
    }
    rec(0)
    return { count: count, sol: sol, edges: edges, aborted: nodes > 400000 }
}
function rnd(k) { return Math.floor(Math.random() * k) }
function build(n, target) {
    var g = [], isl = [], deg = [], i
    for (i = 0; i < n * n; i++) g.push(0)   // 0 empty, 1 island, 2 h-bridge, 3 v-bridge
    function hasIslandNear(x, y, ex, ey) {
        var D = [[1, 0], [-1, 0], [0, 1], [0, -1]]
        for (var d = 0; d < 4; d++) { var xx = x + D[d][0], yy = y + D[d][1]
            if (xx < 0 || yy < 0 || xx >= n || yy >= n || (xx === ex && yy === ey)) continue
            if (g[yy * n + xx] === 1) return true }
        return false
    }
    function addIsland(x, y) { g[y * n + x] = 1; isl.push({ x: x, y: y, d: 0 }); return isl.length - 1 }
    addIsland(1 + rnd(n - 2), 1 + rnd(n - 2))
    var links = []   // [a, b, count]
    for (var tries = 0; tries < 400 && isl.length < target; tries++) {
        var a = rnd(isl.length), dir = rnd(4), dx = [1, -1, 0, 0][dir], dy = [0, 0, 1, -1][dir]
        var maxL = 2 + rnd(n - 2), x = isl[a].x, y = isl[a].y, path = [], L = 0
        while (L < maxL) {
            x += dx; y += dy
            if (x < 0 || y < 0 || x >= n || y >= n || g[y * n + x] !== 0) break
            path.push([x, y]); L++
        }
        // endpoint must be a free cell; shrink path until it is not adjacent to another island
        while (path.length >= 2) {
            var e = path[path.length - 1], px = path.length > 1 ? path[path.length - 2] : [isl[a].x, isl[a].y]
            if (!hasIslandNear(e[0], e[1], px[0], px[1])) break
            path.pop()
        }
        if (path.length < 2) continue
        var end = path.pop(), bn = addIsland(end[0], end[1])
        path.forEach(function(p) { g[p[1] * n + p[0]] = dx !== 0 ? 2 : 3 })
        links.push([a, bn, Math.random() < 0.35 ? 2 : 1])
    }
    // optional extra bridges between aligned islands
    var edges = edgesOf(isl, n)
    edges.forEach(function(ed) {
        for (var k = 0; k < links.length; k++) if ((links[k][0] === ed.a && links[k][1] === ed.b) || (links[k][0] === ed.b && links[k][1] === ed.a)) return
        for (var c = 0; c < ed.cells.length; c += 2) if (g[ed.cells[c + 1] * n + ed.cells[c]] !== 0) return
        if (ed.cells.length === 0 || Math.random() > 0.3) return
        for (c = 0; c < ed.cells.length; c += 2) g[ed.cells[c + 1] * n + ed.cells[c]] = ed.h ? 2 : 3
        links.push([ed.a, ed.b, Math.random() < 0.3 ? 2 : 1])
    })
    links.forEach(function(l) { isl[l[0]].d += l[2]; isl[l[1]].d += l[2] })
    return isl
}
function generate(n) {
    var target = Math.round(n * n * (n <= 7 ? 0.27 : 0.25)), best = null, bestScore = -1
    for (var t = 0; t < 300; t++) {
        var isl = build(n, target)
        if (isl.length < target * 0.8) continue
        var r = solve(isl, n, 2)
        if (r.count === 1) return { n: n, islands: isl, sol: r.sol, unique: true }
        if (r.count >= 1 && !best) best = { n: n, islands: isl, sol: r.sol, unique: false }
    }
    return best
}
