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
if (typeof module !== "undefined") module.exports = { levels: levels, parse: parse, aliveCells: aliveCells, deadBoxes: deadBoxes }
