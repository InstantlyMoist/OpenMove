.pragma library
// Delve: a turn-based dungeon crawler. Pure logic, no Qt. Every action takes a state and returns a new
// one (act() copies the state first), so the screen just reassigns it. Maps are W x H tiles stored as
// flat arrays, index = y * W + x. All randomness comes from a seeded generator kept inside the state,
// so the same seed always makes the same dungeon and a saved run carries on exactly where it stopped.

var W = 40
var H = 30
var VIEW = 17
var MAX_DEPTH = 10
var WALL = 0
var FLOOR = 1
var DOWN = 2
var SIGHT = 9
var NUTRITION_MAX = 1200
var PACK_MAX = 12

// Monsters: g = glyph, hp, atk = [min, max] damage, df = armour, xp reward, depths they appear on.
var MONSTERS = [
    { k: "rat", name: "cave rat", g: "r", hp: 5, atk: [1, 3], df: 0, xp: 4, min: 1, max: 4 },
    { k: "bat", name: "dusk bat", g: "b", hp: 4, atk: [1, 4], df: 0, xp: 4, min: 1, max: 6, erratic: true },
    { k: "grub", name: "mud grub", g: "g", hp: 9, atk: [2, 4], df: 1, xp: 6, min: 2, max: 7 },
    { k: "warden", name: "bone warden", g: "s", hp: 13, atk: [3, 6], df: 2, xp: 10, min: 3, max: 8 },
    { k: "wisp", name: "ember wisp", g: "e", hp: 10, atk: [4, 7], df: 1, xp: 12, min: 4, max: 9, erratic: true },
    { k: "hound", name: "shade hound", g: "h", hp: 16, atk: [4, 8], df: 2, xp: 14, min: 5, max: 10 },
    { k: "ogre", name: "stone ogre", g: "O", hp: 28, atk: [6, 11], df: 3, xp: 22, min: 7, max: 10 },
    { k: "drake", name: "gloom drake", g: "D", hp: 40, atk: [8, 14], df: 4, xp: 35, min: 9, max: 10 }
]
var POTIONS = [
    { k: "heal", name: "Healing" }, { k: "harm", name: "Poison" },
    { k: "vigour", name: "Vigour" }, { k: "sight", name: "Second Sight" }
]
var SCROLLS = [
    { k: "blink", name: "Blinking" }, { k: "lamp", name: "Lamplight" },
    { k: "sharp", name: "Sharpening" }, { k: "thunder", name: "Thunderclap" }
]
var COLOURS = ["ochre", "murky", "pale blue", "clear", "rose", "green", "black", "amber"]
var TITLES = ["ZUM", "FEP", "KORA", "MIRN", "ULT", "HASK", "BEQ", "OVA"]
var WEAPONS = [
    { k: "dagger", name: "dagger", bonus: 1, min: 1 },
    { k: "sabre", name: "sabre", bonus: 3, min: 3 },
    { k: "mace", name: "mace", bonus: 5, min: 6 }
]
var ARMOURS = [
    { k: "jerkin", name: "leather jerkin", bonus: 1, min: 1 },
    { k: "mail", name: "chain mail", bonus: 3, min: 3 },
    { k: "plate", name: "plate armour", bonus: 5, min: 6 }
]
var GLYPHS = { potion: "!", scroll: "?", weapon: "/", armour: "]", food: "%", relic: "*" }

function find(list, k) {
    for (var i = 0; i < list.length; i++) if (list[i].k === k) return list[i]
    return null
}

// ---- seeded random numbers (state.rs holds the generator position) ----
function rnd(s) {
    s.rs = (s.rs + 0x6D2B79F5) | 0
    var t = s.rs
    t = Math.imul(t ^ (t >>> 15), t | 1)
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61)
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296
}
function rndInt(s, n) { return Math.floor(rnd(s) * n) }
function rndRange(s, a, b) { return a + rndInt(s, b - a + 1) }
function shuffle(s, arr) {
    for (var i = arr.length - 1; i > 0; i--) {
        var j = rndInt(s, i + 1), t = arr[i]; arr[i] = arr[j]; arr[j] = t
    }
    return arr
}

// ---- grid helpers ----
function inside(x, y) { return x >= 0 && y >= 0 && x < W && y < H }
function tileAt(s, x, y) { return inside(x, y) ? s.map[y * W + x] : WALL }
function walkable(s, x, y) { return tileAt(s, x, y) !== WALL }
// Diagonal moves may not cut the corner of a wall.
function diagOk(s, x0, y0, x1, y1) { return x1 === x0 || y1 === y0 || (walkable(s, x1, y0) && walkable(s, x0, y1)) }
function monAt(s, x, y) {
    for (var i = 0; i < s.mons.length; i++) if (s.mons[i].x === x && s.mons[i].y === y) return i
    return -1
}
function itemsAt(s, x, y) { return s.items.filter(function (f) { return f.x === x && f.y === y }) }
function log(s, text) { s.log.push(text); if (s.log.length > 40) s.log.shift() }
function clone(s) { return JSON.parse(JSON.stringify(s)) }
function monDef(k) { return find(MONSTERS, k) }
function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }

// ---- names ----
function withPlus(name, plus) { return plus ? (plus > 0 ? "+" : "") + plus + " " + name : name }
function itemName(s, it) {
    if (it.cat === "potion") {
        if (s.known["potion:" + it.k]) return "potion of " + find(POTIONS, it.k).name.toLowerCase()
        return s.look.potion[it.k] + " potion"
    }
    if (it.cat === "scroll") {
        if (s.known["scroll:" + it.k]) return "scroll of " + find(SCROLLS, it.k).name.toLowerCase()
        return "scroll titled " + s.look.scroll[it.k]
    }
    if (it.cat === "weapon") return withPlus(find(WEAPONS, it.k).name, it.plus || 0)
    if (it.cat === "armour") return withPlus(find(ARMOURS, it.k).name, it.plus || 0)
    if (it.cat === "food") return "bread"
    return "the Heartstone"
}

// ---- combat numbers ----
function weaponBonus(it) { return find(WEAPONS, it.k).bonus + (it.plus || 0) }
function playerAttack(s) { return 2 + Math.floor(s.lvl / 2) + (s.weapon ? weaponBonus(s.weapon) : 0) }
function armourBonus(s) { return s.armour ? Math.max(0, find(ARMOURS, s.armour.k).bonus + (s.armour.plus || 0)) : 0 }

function gainXp(s, n) {
    s.xp += n
    while (s.xp >= 8 * s.lvl * s.lvl) {
        s.lvl++; s.maxHp += 4; s.hp += 4
        log(s, "You reach level " + s.lvl + ".")   // t: "You reach level %1."
    }
}

function hurt(s, n, cause) {
    if (s.over) return
    s.hp -= n
    if (s.hp <= 0) {
        s.hp = 0; s.over = true; s.dead = true
        s.cause = "Killed by " + cause + " on depth " + s.depth   // t: "Killed by %1 on depth %2"
        log(s, "You die.")   // t: "You die."
    }
}

function slay(s, i) {
    var m = s.mons[i], def = monDef(m.k)
    log(s, "You slay the " + def.name + ".")   // t: "You slay the %1."
    gainXp(s, def.xp)
    s.kills++
    s.mons.splice(i, 1)
}

function playerHit(s, i) {
    var m = s.mons[i], def = monDef(m.k)
    m.awake = true
    if (rnd(s) > 0.85) { log(s, "You miss the " + def.name + "."); return }   // t: "You miss the %1."
    var dmg = Math.max(1, playerAttack(s) + rndInt(s, 3) - def.df)
    m.hp -= dmg
    if (m.hp > 0) { log(s, "You hit the " + def.name + " for " + dmg + "."); return }   // t: "You hit the %1 for %2."
    slay(s, i)
}

function monsterHit(s, m) {
    var def = monDef(m.k), name = "The " + def.name
    if (rnd(s) > 0.75) { log(s, name + " misses you."); return }   // t: "The %1 misses you."
    var dmg = rndRange(s, def.atk[0], def.atk[1]) - armourBonus(s)
    if (dmg <= 0) { log(s, name + " hits, but your armour holds."); return }   // t: "The %1 hits, but your armour holds."
    log(s, name + " hits you for " + dmg + ".")   // t: "The %1 hits you for %2."
    hurt(s, dmg, "a " + def.name)
}

// ---- field of view: Bresenham line, walls block sight ----
function lineClear(s, x0, y0, x1, y1) {
    var dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0)
    var sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1
    var err = dx + dy, x = x0, y = y0
    while (true) {
        if (x === x1 && y === y1) return true
        if (!(x === x0 && y === y0) && s.map[y * W + x] === WALL) return false
        var e2 = 2 * err
        if (e2 >= dy) { err += dy; x += sx }
        if (e2 <= dx) { err += dx; y += sy }
    }
}

function computeFov(s) {
    s.vis = []
    for (var i = 0; i < W * H; i++) s.vis.push(0)
    for (var dy = -SIGHT; dy <= SIGHT; dy++) {
        for (var dx = -SIGHT; dx <= SIGHT; dx++) {
            var x = s.px + dx, y = s.py + dy
            if (!inside(x, y) || dx * dx + dy * dy > SIGHT * SIGHT + SIGHT) continue
            if (lineClear(s, s.px, s.py, x, y)) { s.vis[y * W + x] = 1; s.seen[y * W + x] = 1 }
        }
    }
}

// Walking distance from the player to every tile (-1 = unreachable). Monsters use it to chase.
function distMap(s) {
    var d = [], q = [], i
    for (i = 0; i < W * H; i++) d.push(-1)
    var start = s.py * W + s.px
    d[start] = 0; q.push(start)
    for (var h = 0; h < q.length; h++) {
        var c = q[h], x = c % W, y = (c - x) / W
        for (var dy = -1; dy <= 1; dy++) {
            for (var dx = -1; dx <= 1; dx++) {
                var nx = x + dx, ny = y + dy
                if ((!dx && !dy) || !walkable(s, nx, ny) || !diagOk(s, x, y, nx, ny) || d[ny * W + nx] >= 0) continue
                d[ny * W + nx] = d[c] + 1
                q.push(ny * W + nx)
            }
        }
    }
    return d
}

// Shortest route over tiles the player has seen. Returns [[x, y], ...] without the start, or null.
function findPath(s, tx, ty) {
    var n = W * H, par = [], q = [], i
    for (i = 0; i < n; i++) par.push(-2)
    var start = s.py * W + s.px, goal = ty * W + tx
    if (!s.seen[goal] || !walkable(s, tx, ty)) return null
    par[start] = -1; q.push(start)
    for (var h = 0; h < q.length && par[goal] === -2; h++) {
        var c = q[h], x = c % W, y = (c - x) / W
        for (var dy = -1; dy <= 1; dy++) {
            for (var dx = -1; dx <= 1; dx++) {
                var nx = x + dx, ny = y + dy
                if ((!dx && !dy) || !inside(nx, ny)) continue
                var ni = ny * W + nx
                if (!s.seen[ni] || !walkable(s, nx, ny) || !diagOk(s, x, y, nx, ny) || par[ni] !== -2) continue
                par[ni] = c; q.push(ni)
            }
        }
    }
    if (par[goal] === -2) return null
    var path = []
    for (var cur = goal; cur !== start; cur = par[cur]) path.unshift([cur % W, (cur - cur % W) / W])
    return path
}

// ---- level generation ----
function blankLevel(s) {
    s.map = []; s.seen = []; s.vis = []
    for (var i = 0; i < W * H; i++) { s.map.push(WALL); s.seen.push(0); s.vis.push(0) }
}
function carve(s, x, y) { if (inside(x, y)) s.map[y * W + x] = FLOOR }

// A random floor tile with no monster or item on it and at least minDist (Chebyshev) from the player.
function freeTile(s, minDist) {
    for (var t = 0; t < 600; t++) {
        var x = rndInt(s, W), y = rndInt(s, H)
        if (s.map[y * W + x] !== FLOOR) continue
        if (Math.max(Math.abs(x - s.px), Math.abs(y - s.py)) <= minDist) continue
        if (monAt(s, x, y) >= 0 || itemsAt(s, x, y).length) continue
        return { x: x, y: y }
    }
    return null
}

function randomItem(s, depth) {
    var r = rnd(s)
    if (r < 0.30) return { cat: "potion", k: POTIONS[rndInt(s, POTIONS.length)].k }
    if (r < 0.55) return { cat: "scroll", k: SCROLLS[rndInt(s, SCROLLS.length)].k }
    if (r < 0.70) return { cat: "food", k: "bread" }
    if (r < 0.85) {
        var ws = WEAPONS.filter(function (w) { return w.min <= depth + 2 })
        return { cat: "weapon", k: ws[rndInt(s, ws.length)].k, plus: rndInt(s, 3) - 1 }
    }
    var as = ARMOURS.filter(function (a) { return a.min <= depth + 2 })
    return { cat: "armour", k: as[rndInt(s, as.length)].k, plus: rndInt(s, 3) - 1 }
}

function makeLevel(s) {
    blankLevel(s)
    var rooms = []
    for (var t = 0; t < 300 && rooms.length < 9; t++) {
        var w = rndRange(s, 4, 9), h = rndRange(s, 3, 6)
        var x = rndRange(s, 1, W - w - 2), y = rndRange(s, 1, H - h - 2)
        var clash = rooms.some(function (r) {
            return x < r.x + r.w + 2 && x + w + 2 > r.x && y < r.y + r.h + 2 && y + h + 2 > r.y
        })
        if (clash) continue
        for (var yy = y; yy < y + h; yy++) for (var xx = x; xx < x + w; xx++) carve(s, xx, yy)
        var room = { x: x, y: y, w: w, h: h, cx: x + Math.floor(w / 2), cy: y + Math.floor(h / 2) }
        if (rooms.length) {
            var prev = rooms[rooms.length - 1]
            for (var cx = Math.min(prev.cx, room.cx); cx <= Math.max(prev.cx, room.cx); cx++) carve(s, cx, prev.cy)
            for (var cy = Math.min(prev.cy, room.cy); cy <= Math.max(prev.cy, room.cy); cy++) carve(s, room.cx, cy)
        }
        rooms.push(room)
    }
    var start = rooms[0], last = rooms[rooms.length - 1]
    s.px = start.cx; s.py = start.cy
    s.mons = []; s.items = []
    if (s.depth < MAX_DEPTH) s.map[last.cy * W + last.cx] = DOWN
    else s.items.push({ x: last.cx, y: last.cy, it: { cat: "relic", k: "heart" } })

    var nItems = 4 + rndInt(s, 4)
    for (var i = 0; i < nItems; i++) {
        var f = freeTile(s, 0)
        if (f) s.items.push({ x: f.x, y: f.y, it: randomItem(s, s.depth) })
    }
    var kinds = MONSTERS.filter(function (m) { return s.depth >= m.min && s.depth <= m.max })
    var nMons = 4 + Math.floor(s.depth / 2) + rndInt(s, 3)
    for (var j = 0; j < nMons; j++) {
        var p = freeTile(s, 6)
        if (!p) continue
        var def = kinds[rndInt(s, kinds.length)]
        s.mons.push({ k: def.k, x: p.x, y: p.y, hp: def.hp, awake: false })
    }
    computeFov(s)
}

// ---- turn flow ----
function anyVisibleMonster(s) {
    return s.mons.some(function (m) { return s.vis[m.y * W + m.x] === 1 })
}

function monstersAct(s) {
    var d = distMap(s)
    s.mons.slice().forEach(function (m) {
        if (s.over) return
        var def = monDef(m.k)
        var dx = s.px - m.x, dy = s.py - m.y
        var dist = Math.max(Math.abs(dx), Math.abs(dy))
        if (!m.awake) {
            if (s.vis[m.y * W + m.x] && dist <= 7 && rnd(s) < 0.5) m.awake = true
            else return
        }
        if (dist === 1 && diagOk(s, m.x, m.y, s.px, s.py)) { monsterHit(s, m); return }
        var here = d[m.y * W + m.x]
        var wander = !!def.erratic && rnd(s) < 0.4
        var dirs = []
        for (var ddy = -1; ddy <= 1; ddy++) for (var ddx = -1; ddx <= 1; ddx++) if (ddx || ddy) dirs.push([ddx, ddy])
        if (wander) shuffle(s, dirs)
        var best = null, bestD = here
        for (var k = 0; k < dirs.length; k++) {
            var nx = m.x + dirs[k][0], ny = m.y + dirs[k][1]
            if (!walkable(s, nx, ny) || !diagOk(s, m.x, m.y, nx, ny)) continue
            if ((nx === s.px && ny === s.py) || monAt(s, nx, ny) >= 0) continue
            var nd = d[ny * W + nx]
            if (wander) { best = [nx, ny]; break }
            if (nd >= 0 && nd < bestD) { best = [nx, ny]; bestD = nd }
        }
        if (best) { m.x = best[0]; m.y = best[1] }
    })
}

function endTurn(s) {
    if (s.over) return
    s.turn++
    s.food--
    if (s.food === 150) log(s, "You are getting hungry.")   // t: "You are getting hungry."
    if (s.food <= 0 && s.turn % 10 === 0) hurt(s, 1, "starvation")
    if (!s.over && s.hp < s.maxHp && s.turn % 9 === 0) s.hp++
    monstersAct(s)
    computeFov(s)
}

// One step or attack in a direction. Returns true when a turn was used.
function stepTurn(s, dx, dy) {
    if (!dx && !dy) return false
    var nx = s.px + dx, ny = s.py + dy
    if (!inside(nx, ny) || !diagOk(s, s.px, s.py, nx, ny)) { log(s, "The way is blocked."); return false }   // t: "The way is blocked."
    var mi = monAt(s, nx, ny)
    if (mi >= 0) { playerHit(s, mi); return true }
    if (!walkable(s, nx, ny)) { log(s, "A wall blocks the way."); return false }   // t: "A wall blocks the way."
    s.px = nx; s.py = ny
    var here = itemsAt(s, nx, ny)
    if (here.length) log(s, "You see " + itemName(s, here[0].it) + " here.")   // t: "You see %1 here."
    return true
}

// Walks a known route, one turn per tile. Stops when something comes into view, you get hurt or
// you reach an item. Each step is a normal turn, so monsters act in between.
function walk(s, tx, ty) {
    if (tx === s.px && ty === s.py) return false
    var path = findPath(s, tx, ty)
    if (!path) { log(s, "No known way there."); return false }   // t: "No known way there."
    var moved = false
    for (var i = 0; i < path.length && i < 120 && !s.over; i++) {
        if (moved && anyVisibleMonster(s)) { log(s, "You stop: something is in view."); break }   // t: "You stop: something is in view."
        var hpBefore = s.hp
        if (!stepTurn(s, path[i][0] - s.px, path[i][1] - s.py)) break
        moved = true
        endTurn(s)
        if (s.px !== path[i][0] || s.py !== path[i][1]) break   // attacked instead of stepping: stop walking
        if (s.hp < hpBefore || itemsAt(s, s.px, s.py).length) break
    }
    return moved
}

function pickup(s) {
    var here = itemsAt(s, s.px, s.py)
    if (!here.length) { log(s, "There is nothing here to pick up."); return false }   // t: "There is nothing here to pick up."
    var f = here[0]
    if (f.it.cat === "relic") {
        s.items.splice(s.items.indexOf(f), 1)
        s.won = true; s.over = true
        log(s, "You lift the Heartstone. The dungeon falls silent.")   // t: "You lift the Heartstone. The dungeon falls silent."
        return false
    }
    if (s.pack.length >= PACK_MAX) { log(s, "Your pack is full."); return false }   // t: "Your pack is full."
    s.items.splice(s.items.indexOf(f), 1)
    s.pack.push(f.it)
    log(s, "You pick up " + itemName(s, f.it) + ".")   // t: "You pick up %1."
    return true
}

function quaff(s, k) {
    var p = find(POTIONS, k)
    log(s, "It was a potion of " + p.name.toLowerCase() + ".")   // t: "It was a potion of %1."
    if (k === "heal") { s.hp = Math.min(s.maxHp, s.hp + 15); log(s, "You feel better.") }   // t: "You feel better."
    else if (k === "harm") hurt(s, 8, "a potion of poison")
    else if (k === "vigour") { s.maxHp += 5; s.hp = Math.min(s.maxHp, s.hp + 10); log(s, "You feel sturdier.") }   // t: "You feel sturdier."
    else if (k === "sight") { for (var i = 0; i < W * H; i++) s.seen[i] = 1; log(s, "You can picture the whole level.") }   // t: "You can picture the whole level."
}

function read(s, k) {
    var sc = find(SCROLLS, k)
    log(s, "It was a scroll of " + sc.name.toLowerCase() + ".")   // t: "It was a scroll of %1."
    if (k === "blink") {
        var f = freeTile(s, 0)
        if (f) { s.px = f.x; s.py = f.y; log(s, "You blink somewhere else.") }   // t: "You blink somewhere else."
    } else if (k === "lamp") {
        for (var dy = -10; dy <= 10; dy++) for (var dx = -10; dx <= 10; dx++)
            if (inside(s.px + dx, s.py + dy)) s.seen[(s.py + dy) * W + s.px + dx] = 1
        log(s, "Light fills the area around you.")   // t: "Light fills the area around you."
    } else if (k === "sharp") {
        if (s.weapon) { s.weapon.plus = (s.weapon.plus || 0) + 1; log(s, "Your weapon gleams.") }   // t: "Your weapon gleams."
        else if (s.armour) { s.armour.plus = (s.armour.plus || 0) + 1; log(s, "Your armour gleams.") }   // t: "Your armour gleams."
        else log(s, "Nothing happens.")   // t: "Nothing happens."
    } else if (k === "thunder") {
        var hit = 0
        for (var i = s.mons.length - 1; i >= 0; i--) {
            var m = s.mons[i]
            if (!s.vis[m.y * W + m.x]) continue
            hit++; m.awake = true; m.hp -= 7
            if (m.hp <= 0) slay(s, i)
        }
        log(s, hit ? "Thunder rolls across the room." : "The thunder finds nothing to hit.")   // t: "Thunder rolls across the room."  // t: "The thunder finds nothing to hit."
    }
}

function useItem(s, i) {
    var it = s.pack[i]
    if (!it) return false
    if (it.cat === "weapon" || it.cat === "armour") {
        var slot = it.cat === "weapon" ? "weapon" : "armour"
        var old = s[slot]
        s[slot] = it
        s.pack.splice(i, 1)
        if (old) s.pack.push(old)
        log(s, "You equip the " + itemName(s, it) + ".")   // t: "You equip the %1."
        return true
    }
    if (it.cat === "food") {
        s.pack.splice(i, 1)
        s.food = Math.min(NUTRITION_MAX, s.food + 500)
        s.hp = Math.min(s.maxHp, s.hp + 5)
        log(s, "That was good bread.")   // t: "That was good bread."
        return true
    }
    if (it.cat === "potion") {
        s.pack.splice(i, 1)
        s.known["potion:" + it.k] = true
        quaff(s, it.k)
        return true
    }
    if (it.cat === "scroll") {
        s.pack.splice(i, 1)
        s.known["scroll:" + it.k] = true
        read(s, it.k)
        return true
    }
    return false
}

function stairs(s) {
    if (s.map[s.py * W + s.px] !== DOWN) { log(s, "There are no stairs here."); return }   // t: "There are no stairs here."
    s.depth++
    s.maxDepth = Math.max(s.maxDepth, s.depth)
    s.turn++
    makeLevel(s)
    log(s, "You go down to depth " + s.depth + ".")   // t: "You go down to depth %1."
}

// Every player action goes through here. Returns a new state.
function act(state, a) {
    var s = clone(state)
    if (s.over) return s
    var spent = false
    if (a.type === "move") spent = stepTurn(s, a.dx, a.dy)
    else if (a.type === "wait") { log(s, "You wait."); spent = true }   // t: "You wait."
    else if (a.type === "walk") { walk(s, a.x, a.y); return s }
    else if (a.type === "pickup") spent = pickup(s)
    else if (a.type === "use") spent = useItem(s, a.i)
    else if (a.type === "stairs") { stairs(s); computeFov(s); return s }
    if (spent) endTurn(s)
    return s
}

function newGame(seed, daily) {
    var s = {
        v: 1, rs: seed | 0, seed: seed >>> 0, daily: !!daily,
        depth: 1, maxDepth: 1, turn: 0, hp: 24, maxHp: 24, lvl: 1, xp: 0, kills: 0, food: 1000,
        pack: [{ cat: "food", k: "bread" }], weapon: { cat: "weapon", k: "dagger", plus: 0 }, armour: null,
        known: {}, look: { potion: {}, scroll: {} }, log: [], mons: [], items: [],
        map: [], seen: [], vis: [], px: 0, py: 0, over: false, won: false, dead: false, cause: ""
    }
    var colours = shuffle(s, COLOURS.slice()), titles = shuffle(s, TITLES.slice())
    POTIONS.forEach(function (p, i) { s.look.potion[p.k] = colours[i] })
    SCROLLS.forEach(function (p, i) { s.look.scroll[p.k] = titles[i] })
    makeLevel(s)
    log(s, "You climb down into the Delve. Find the Heartstone on depth " + MAX_DEPTH + ".")   // t: "You climb down into the Delve. Find the Heartstone on depth %1."
    return s
}

// Same date string, same dungeon: the "Daily dungeon". FNV-1a hash of the text.
function dailySeed(text) {
    var h = 2166136261
    for (var i = 0; i < text.length; i++) { h ^= text.charCodeAt(i); h = Math.imul(h, 16777619) }
    return (h >>> 0) || 1
}

// ---- what the screen needs ----
// The viewport around the player: VIEW x VIEW cells, each { g, k }. k is one of
// unknown, wall, floor, down, item, mon, player (visible or remembered, see the screen code).
function view(s) {
    var ox = clamp(s.px - 8, 0, W - VIEW), oy = clamp(s.py - 8, 0, H - VIEW)
    var cells = []
    for (var y = oy; y < oy + VIEW; y++) {
        for (var x = ox; x < ox + VIEW; x++) {
            var i = y * W + x, vis = s.vis[i] === 1
            if (!s.seen[i]) { cells.push({ g: "", k: "unknown", vis: false }); continue }
            var tile = s.map[i]
            var c = { g: tile === DOWN ? ">" : "", k: tile === WALL ? "wall" : tile === DOWN ? "down" : "floor", vis: vis }
            var its = itemsAt(s, x, y)
            if (its.length) { c.k = "item"; c.g = GLYPHS[its[0].it.cat] }
            if (vis) {
                var mi = monAt(s, x, y)
                if (mi >= 0) { c.k = "mon"; c.g = monDef(s.mons[mi].k).g }
            }
            if (x === s.px && y === s.py) { c.k = "player"; c.g = "@" }
            cells.push(c)
        }
    }
    return { ox: ox, oy: oy, cells: cells }
}

function hungerWord(s) {
    // t: "Fed"  // t: "Peckish"  // t: "Hungry"  // t: "Starving"
    if (s.food > 600) return "Fed"
    if (s.food > 150) return "Peckish"
    if (s.food > 0) return "Hungry"
    return "Starving"
}

function status(s) {
    return "Depth " + s.depth + " of " + MAX_DEPTH + "  ·  Level " + s.lvl + "  ·  HP " + s.hp + "/" + s.maxHp + "  ·  " + hungerWord(s)
}

function recent(s, n) { return s.log.slice(-n) }

function score(s) {
    return s.maxDepth * 100 + s.xp + s.kills * 10 + (s.won ? 1000 : 0)
}

function summary(s) {
    var out = []
    // t: "You took the Heartstone and climbed out of the Delve."  // t: "The run is over."  // t: "Deepest depth: %1 of %2"  // t: "Character level: %1"  // t: "Monsters slain: %1"  // t: "Turns taken: %1"  // t: "Score: %1"  // t: "Daily dungeon"
    if (s.won) out.push("You took the Heartstone and climbed out of the Delve.")
    else out.push(s.cause || "The run is over.")
    out.push("Deepest depth: " + s.maxDepth + " of " + MAX_DEPTH)
    out.push("Character level: " + s.lvl)
    out.push("Monsters slain: " + s.kills)
    out.push("Turns taken: " + s.turn)
    out.push("Score: " + score(s))
    if (s.daily) out.push("Daily dungeon")
    return out
}

function inventoryLines(s) {
    return s.pack.map(function (it, i) { return String.fromCharCode(97 + i) + ")  " + itemName(s, it) })
}

// ---- saving ----
function dump(s) { return JSON.stringify(s) }
function restore(text) {
    if (!text) return null
    var s
    try { s = JSON.parse(text) } catch (e) { return null }
    if (!s || s.v !== 1 || s.over || !s.map || s.map.length !== W * H) return null
    return s
}

// Short text for the pack screen.
var POTION_TEXT = {
    heal: "It restores 15 hit points.", harm: "It is poison: it costs 8 hit points.",   // t: "It restores 15 hit points."  // t: "It is poison: it costs 8 hit points."
    vigour: "It raises your maximum hit points by 5.", sight: "It shows you the whole level."   // t: "It raises your maximum hit points by 5."  // t: "It shows you the whole level."
}
var SCROLL_TEXT = {
    blink: "It moves you to another spot on this level.", lamp: "It lights up the area around you.",   // t: "It moves you to another spot on this level."  // t: "It lights up the area around you."
    sharp: "It sharpens your weapon, or your armour if you have no weapon.", thunder: "It hits every monster you can see for 7."   // t: "It sharpens your weapon, or your armour if you have no weapon."  // t: "It hits every monster you can see for 7."
}
function useWord(it) {
    // t: "Drink"  // t: "Read"  // t: "Eat"  // t: "Equip"
    if (it.cat === "potion") return "Drink"
    if (it.cat === "scroll") return "Read"
    if (it.cat === "food") return "Eat"
    return "Equip"
}
function describe(s, it) {
    if (it.cat === "potion") return s.known["potion:" + it.k] ? POTION_TEXT[it.k] : "An unknown potion. Drinking it tells you what it does."   // t: "An unknown potion. Drinking it tells you what it does."
    if (it.cat === "scroll") return s.known["scroll:" + it.k] ? SCROLL_TEXT[it.k] : "An unknown scroll. Reading it tells you what it does."   // t: "An unknown scroll. Reading it tells you what it does."
    if (it.cat === "food") return "Bread. It fills you up and heals a little."   // t: "Bread. It fills you up and heals a little."
    if (it.cat === "weapon") return "Hold it in place of your " + (s.weapon ? itemName(s, s.weapon) : "bare hands") + "."   // t: "Hold it in place of your %1."
    if (it.cat === "armour") return "Wear it in place of your " + (s.armour ? itemName(s, s.armour) : "bare skin") + "."   // t: "Wear it in place of your %1."
    return "The Heartstone. Take it and you win."   // t: "The Heartstone. Take it and you win."
}

if (typeof module !== "undefined") module.exports = {
    W: W, H: H, VIEW: VIEW, MAX_DEPTH: MAX_DEPTH, WALL: WALL, FLOOR: FLOOR, DOWN: DOWN, PACK_MAX: PACK_MAX,
    MONSTERS: MONSTERS, POTIONS: POTIONS, SCROLLS: SCROLLS, WEAPONS: WEAPONS, ARMOURS: ARMOURS,
    rnd: rnd, newGame: newGame, act: act, view: view, status: status, recent: recent, summary: summary,
    itemName: itemName, inventoryLines: inventoryLines, describe: describe, useWord: useWord, score: score, hungerWord: hungerWord,
    dailySeed: dailySeed, dump: dump, restore: restore, computeFov: computeFov, findPath: findPath,
    gainXp: gainXp, makeLevel: makeLevel, lineClear: lineClear, hurt: hurt, distMap: distMap, playerAttack: playerAttack
}
