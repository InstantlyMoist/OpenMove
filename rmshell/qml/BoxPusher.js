.pragma library
// Box Pusher: original hand-made levels (# wall, . goal, $ box, * box on goal, @ player, + player on goal). All verified solvable by an exhaustive search.
var levels = [
    ["######", "#@ $.#", "######"],
    ["#######", "#     #", "# @$. #", "#     #", "#######"],
    ["#######", "#.   .#", "# $ $ #", "#  @  #", "#######"],
    ["########", "#  #   #", "# .$ @ #", "#      #", "#  $ . #", "########"],
    ["#######", "#  .  #", "# $$  #", "#  @  #", "#. ####", "#######"],
    [" #####", " #   #", " # # ####", "## $ #  #", "#. $@   #", "## #  . #", " #   ####", " #####"],
    ["#######", "#     #", "# .$. #", "#  $  #", "# @   #", "#######"],
    ["########", "#      #", "# $ ## #", "# .. $@#", "#   ## #", "########"],
    ["  #####", "###   #", "#. $@ #", "#. $  #", "#. $  #", "#  # ##", "#####"],
    ["#########", "#   #   #", "# $ . $ #", "#  @#.  #", "#   #   #", "#########"],
    ["#######", "#.    #", "#.$$  #", "#.$ # #", "#  @  #", "#######"],
    [" ######", " #    #", "## $# ##", "#  $ . #", "# @$ . #", "#  #.###", "#####"],
    ["########", "#. #   #", "#  $ $ #", "#  .@  #", "# $    #", "#   #. #", "########"],
    ["#########", "#  #    #", "# .$ .# #", "#  $@ $ #", "#  #. # #", "#        #", "#########"],
    ["#######", "#  .  #", "# #$# #", "#.$@$.#", "# #$# #", "#  .  #", "#######"],
    ["########", "#      #", "# $$$  #", "#  @   #", "# ...  #", "#      #", "########"],
    [" #######", " #  #  #", "## $.$ ##", "#  . .  #", "# $@$   #", "#   .   #", "#########"],
    ["#########", "#       #", "# ##.## #", "# #. .# #", "# $$@$$ #", "#   .   #", "#########"],
    ["#######", "#.    #", "# $ # #", "#  $  #", "# @$  #", "#.  . #", "#######"],
    ["########", "#    . #", "# #$## #", "# $@ . #", "# #$## #", "#    . #", "########"],
    ["######", "#    ###", "# $ $  #", "# #  # #", "#.@$ # #", "#.   . #", "########"],
    [" #######", "##  .  #", "#  $ $ #", "# .$@. #", "#  $   #", "##.#  ##", " #   ##", " #####"],
    ["#########", "# . .   #", "# $$#$  #", "#  .@   #", "#  $ #  #", "#  . ####", "#####"]
]
// Cells a box can be pushed to a goal from, ignoring other boxes (found by pulling boxes backwards off the goals).
// A box on any other floor cell can never be solved. Returns an array of booleans indexed like lvl.walls.
function aliveCells(lvl) {
    var w = lvl.w, h = lvl.h, alive = [], q = [], i
    for (i = 0; i < w * h; i++) alive.push(false)
    for (i = 0; i < w * h; i++) if (lvl.goals[i] && !lvl.walls[i]) { alive[i] = true; q.push(i) }
    function floor(x, y) { return x >= 0 && y >= 0 && x < w && y < h && !lvl.walls[y * w + x] }
    while (q.length) {
        var c = q.pop(), cx = c % w, cy = Math.floor(c / w)
        for (var d = 0; d < 4; d++) {
            var dx = [1, -1, 0, 0][d], dy = [0, 0, 1, -1][d]
            var px = cx - dx, py = cy - dy         // the box was here and got pushed to c by a player standing at p - d
            if (floor(px, py) && floor(px - dx, py - dy) && !alive[py * w + px]) { alive[py * w + px] = true; q.push(py * w + px) }
        }
    }
    return alive
}
// Boxes (cell indices) that make the level unsolvable: boxes on a dead cell (e.g. a corner or a wall edge without a goal),
// or a 2x2 block of boxes/walls that cannot move with at least one box off a goal. Returns [] when nothing is wrong.
function deadBoxes(lvl, boxes, alive) {
    alive = alive || aliveCells(lvl)
    var w = lvl.w, out = [], isBox = {}, k, i
    boxes.forEach(function(b) { isBox[b] = true })
    for (i = 0; i < boxes.length; i++) if (!alive[boxes[i]] && out.indexOf(boxes[i]) < 0) out.push(boxes[i])
    function solid(x, y) { return x < 0 || y < 0 || x >= w || y >= lvl.h || lvl.walls[y * w + x] || isBox[y * w + x] }
    for (i = 0; i < boxes.length; i++) {
        var bx = boxes[i] % w, by = Math.floor(boxes[i] / w)
        for (var sx = -1; sx <= 0; sx++) for (var sy = -1; sy <= 0; sy++) {
            var cells = [[bx + sx, by + sy], [bx + sx + 1, by + sy], [bx + sx, by + sy + 1], [bx + sx + 1, by + sy + 1]]
            if (!cells.every(function(p) { return solid(p[0], p[1]) })) continue
            var bad = cells.some(function(p) { var n = p[1] * w + p[0]; return isBox[n] && !lvl.goals[n] })
            if (bad) for (k = 0; k < 4; k++) { var n2 = cells[k][1] * w + cells[k][0]; if (isBox[n2] && out.indexOf(n2) < 0) out.push(n2) }
        }
    }
    return out
}
function parse(i) {
    var rows = levels[i], h = rows.length, w = 0, y, x
    rows.forEach(function(r) { w = Math.max(w, r.length) })
    var walls = [], goals = [], boxes = [], player = 0
    for (y = 0; y < h; y++) for (x = 0; x < w; x++) {
        var ch = rows[y][x] || " ", k = y * w + x
        walls.push(ch === "#"); goals.push(ch === "." || ch === "*" || ch === "+")
        if (ch === "$" || ch === "*") boxes.push(k)
        if (ch === "@" || ch === "+") player = k
    }
    return { w: w, h: h, walls: walls, goals: goals, boxes: boxes, player: player }
}
// Next push toward solving the level, found by a capped breadth-first search over pushes (the player's walking is free:
// a state is the box set plus the region the player can reach). Returns { box, to, dx, dy, left } where `left` is the number
// of pushes in the solution found (-1 when the search cap was hit and the push is only a safe one that creates no dead box),
// or null when nothing can be suggested (solved, a box already dead, or no push possible).
function hint(lvl, boxes, player, limit) {
    limit = limit || 40000
    var w = lvl.w, h = lvl.h, N = w * h, alive = aliveCells(lvl)
    var DXS = [1, -1, 0, 0], DYS = [0, 0, 1, -1], i
    function done(bs) { for (var q = 0; q < bs.length; q++) if (!lvl.goals[bs[q]]) return false; return true }
    if (done(boxes) || deadBoxes(lvl, boxes, alive).length) return null
    function reach(bs, p) {
        var seen = new Array(N), q = [p], k
        for (k = 0; k < N; k++) seen[k] = lvl.walls[k] ? 2 : 0
        for (k = 0; k < bs.length; k++) seen[bs[k]] = 2
        seen[p] = 1
        while (q.length) {
            var c = q.pop(), cx = c % w, cy = Math.floor(c / w)
            for (var d = 0; d < 4; d++) {
                var nx = cx + DXS[d], ny = cy + DYS[d]
                if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue
                var n = ny * w + nx
                if (seen[n] === 0) { seen[n] = 1; q.push(n) }
            }
        }
        return seen
    }
    function pushes(bs, seen) {
        var out = []
        for (var k = 0; k < bs.length; k++) {
            var bx = bs[k] % w, by = Math.floor(bs[k] / w)
            for (var d = 0; d < 4; d++) {
                var fx = bx - DXS[d], fy = by - DYS[d], tx = bx + DXS[d], ty = by + DYS[d]
                if (fx < 0 || fy < 0 || fx >= w || fy >= h || tx < 0 || ty < 0 || tx >= w || ty >= h) continue
                if (seen[fy * w + fx] !== 1) continue
                var t = ty * w + tx
                if (seen[t] === 2) continue                  // wall or another box
                out.push({ k: k, box: bs[k], to: t, dx: DXS[d], dy: DYS[d] })
            }
        }
        return out
    }
    function keyOf(bs, seen) {
        var m = 0
        while (seen[m] !== 1) m++
        return bs.slice().sort(function(a, b) { return a - b }).join(",") + "|" + m
    }
    function result(m, left) { return { box: m.box, to: m.to, dx: m.dx, dy: m.dy, left: left } }
    var s0 = reach(boxes, player), seenKeys = {}, nodes = [{ b: boxes, p: player, par: -1, m: null }]
    seenKeys[keyOf(boxes, s0)] = true
    var deadline = Date.now() + 1500
    for (var head = 0; head < nodes.length && head < limit; head++) {
        if ((head & 255) === 255 && Date.now() > deadline) break
        var nd = nodes[head], sn = head === 0 ? s0 : reach(nd.b, nd.p), ps = pushes(nd.b, sn)
        for (i = 0; i < ps.length; i++) {
            if (!alive[ps[i].to]) continue
            var nb = nd.b.slice(); nb[ps[i].k] = ps[i].to
            var sr = reach(nb, ps[i].box), key = keyOf(nb, sr)
            if (seenKeys[key]) continue
            seenKeys[key] = true
            nodes.push({ b: nb, p: ps[i].box, par: head, m: ps[i] })
            if (done(nb)) {
                var idx = nodes.length - 1, cnt = 0, first = null
                while (idx > 0) { first = nodes[idx].m; idx = nodes[idx].par; cnt++ }
                return result(first, cnt)
            }
        }
    }
    // Cap hit or no solution reachable by the search: any push that does not create a dead box, goals first.
    var cand = pushes(boxes, s0).filter(function(m) {
        if (!alive[m.to]) return false
        var nb2 = boxes.slice(); nb2[m.k] = m.to
        return deadBoxes(lvl, nb2, alive).length === 0
    })
    if (!cand.length) return null
    cand.sort(function(a, b) { return (lvl.goals[b.to] ? 1 : 0) - (lvl.goals[a.to] ? 1 : 0) })
    return result(cand[0], -1)
}
if (typeof module !== "undefined") module.exports = { levels: levels, parse: parse, aliveCells: aliveCells, deadBoxes: deadBoxes, hint: hint }
