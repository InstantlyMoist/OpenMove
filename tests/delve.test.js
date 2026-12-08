const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const D = load("Delve")

// Build a small hand-made level. '#' wall, '.' floor, '>' stairs, '@' player, 'r' a sleeping rat.
// Everything is seen and the map is otherwise empty of items.
function level(rows, depth) {
    const s = D.newGame(12345, false)
    s.depth = depth || 1
    for (let i = 0; i < D.W * D.H; i++) { s.map[i] = D.WALL; s.seen[i] = 1 }
    s.mons = []; s.items = []
    rows.forEach((row, y) => {
        for (let x = 0; x < row.length; x++) {
            const ch = row[x], i = y * D.W + x
            if (ch === "#") s.map[i] = D.WALL
            else {
                s.map[i] = ch === ">" ? D.DOWN : D.FLOOR
                if (ch === "@") { s.px = x; s.py = y }
                if (ch === "r") s.mons.push({ k: "rat", x: x, y: y, hp: 5, awake: false })
            }
        }
    })
    D.computeFov(s)
    return s
}

function floorTiles(s) {
    const out = []
    for (let i = 0; i < D.W * D.H; i++) if (s.map[i] !== D.WALL) out.push([i % D.W, Math.floor(i / D.W)])
    return out
}

function reachable(s, sx, sy) {
    const seen = new Set([sy * D.W + sx]), q = [[sx, sy]]
    while (q.length) {
        const [x, y] = q.shift()
        for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
            const nx = x + dx, ny = y + dy, ni = ny * D.W + nx
            if ((!dx && !dy) || nx < 0 || ny < 0 || nx >= D.W || ny >= D.H) continue
            if (s.map[ni] === D.WALL || seen.has(ni)) continue
            if (dx && dy && (s.map[y * D.W + nx] === D.WALL || s.map[ny * D.W + x] === D.WALL)) continue
            seen.add(ni); q.push([nx, ny])
        }
    }
    return seen
}

test("rnd: the same seed gives the same numbers, a different seed does not", () => {
    const a = { rs: 99 }, b = { rs: 99 }, c = { rs: 100 }
    const seqA = [], seqB = [], seqC = []
    for (let i = 0; i < 20; i++) { seqA.push(D.rnd(a)); seqB.push(D.rnd(b)); seqC.push(D.rnd(c)) }
    assert.deepEqual(seqA, seqB)
    assert.notDeepEqual(seqA, seqC)
    assert.ok(seqA.every(v => v >= 0 && v < 1))
})

test("newGame: same seed makes the same dungeon, another seed makes another", () => {
    const a = D.newGame(777, false), b = D.newGame(777, false), c = D.newGame(778, false)
    assert.deepEqual(a.map, b.map)
    assert.deepEqual(a.mons, b.mons)
    assert.deepEqual(a.items, b.items)
    assert.notDeepEqual(a.map, c.map)
})

test("newGame: starts on depth 1, with a dagger, bread and a pack", () => {
    const s = D.newGame(5, false)
    assert.equal(s.depth, 1)
    assert.equal(s.hp, 24)
    assert.equal(s.weapon.k, "dagger")
    assert.equal(s.pack[0].k, "bread")
    assert.equal(s.over, false)
    assert.equal(s.map.length, D.W * D.H)
})

test("generation: every level is one connected dungeon with the stairs, or the relic on the last depth", () => {
    for (let seed = 1; seed <= 25; seed++) {
        for (let depth = 1; depth <= D.MAX_DEPTH; depth++) {
            const s = D.newGame(seed * 31 + depth, false)
            s.depth = depth
            D.makeLevel(s)
            const start = reachable(s, s.px, s.py)
            const stairsAt = s.map.findIndex(v => v === D.DOWN)
            if (depth < D.MAX_DEPTH) {
                assert.ok(stairsAt >= 0, "stairs on depth " + depth)
                assert.ok(start.has(stairsAt), "stairs reachable on seed " + seed)
            } else {
                assert.equal(stairsAt, -1, "no stairs on the last depth")
                const relic = s.items.find(f => f.it.cat === "relic")
                assert.ok(relic, "relic on the last depth")
                assert.ok(start.has(relic.y * D.W + relic.x), "relic reachable")
            }
            for (const m of s.mons) assert.ok(start.has(m.y * D.W + m.x), "monster reachable")
        }
    }
})

test("generation: monsters and items never stand in walls or on each other's tile", () => {
    for (let seed = 1; seed <= 15; seed++) {
        const s = D.newGame(seed, false)
        for (const m of s.mons) assert.equal(s.map[m.y * D.W + m.x], D.FLOOR)
        for (const f of s.items) assert.equal(s.map[f.y * D.W + f.x], D.FLOOR)
        const spots = new Set(s.mons.map(m => m.x + "," + m.y))
        assert.equal(spots.size, s.mons.length)
    }
})

test("moving into a wall spends no turn", () => {
    const s = level(["#####", "#@..#", "#####"])
    const t = D.act(s, { type: "move", dx: -1, dy: 0 })
    assert.equal(t.turn, s.turn)
    assert.equal(t.px, s.px)
    assert.ok(t.log[t.log.length - 1].includes("wall"))
})

test("moving onto floor spends a turn and burns a little food", () => {
    const s = level(["#####", "#@..#", "#####"])
    const t = D.act(s, { type: "move", dx: 1, dy: 0 })
    assert.equal(t.px, s.px + 1)
    assert.equal(t.turn, s.turn + 1)
    assert.equal(t.food, s.food - 1)
})

test("diagonal moves may not cut a wall corner", () => {
    // Player at (1,2). The diagonal to (2,1) is floor, but the wall at (1,1) blocks the corner.
    const s = level(["####", "##.#", "#@.#"])
    const t = D.act(s, { type: "move", dx: 1, dy: -1 })
    assert.equal(t.px, s.px)
    assert.equal(t.turn, s.turn)
})

test("field of view: a wall hides the floor behind it", () => {
    const s = level([
        "###########",
        "#@...#...#",
        "#.....#...#",
        "###########"
    ])
    assert.equal(s.vis[1 * D.W + 3], 1, "floor in the open is visible")
    assert.equal(s.vis[1 * D.W + 8], 0, "floor behind the wall is not visible")
    assert.equal(s.vis[1 * D.W + 1], 1, "the player's own tile is visible")
})

test("walk: follows a known route to a far tile and stops there", () => {
    const s = level([
        "###########",
        "#@........#",
        "###########"
    ])
    const t = D.act(s, { type: "walk", x: 8, y: 1 })
    assert.equal(t.px, 8)
    assert.equal(t.py, 1)
    assert.equal(t.turn, s.turn + 7)
})

test("walk: refuses a tile it has never seen", () => {
    const s = level(["#######", "#@....#", "#######"])
    s.seen[1 * D.W + 5] = 0
    const t = D.act(s, { type: "walk", x: 5, y: 1 })
    assert.equal(t.px, s.px)
    assert.equal(t.turn, s.turn)
})

test("findPath: returns null when no known route exists", () => {
    const s = level(["#####", "#@#.#", "#####"])
    assert.equal(D.findPath(s, 3, 1), null)
})

test("hunger: starving costs a hit point every ten turns", () => {
    const s = level(["#####", "#@..#", "#####"])
    s.food = 0; s.turn = 9
    const t = D.act(s, { type: "wait" })
    assert.equal(t.hp, s.hp - 1)
})

test("hunger: bread restores nutrition and uses up the item", () => {
    const s = level(["#####", "#@..#", "#####"])
    s.food = 100
    const t = D.act(s, { type: "use", i: 0 })
    assert.equal(t.food, 100 - 1 + 500)
    assert.equal(t.pack.length, 0)
})

test("potions: using an unknown potion identifies its kind", () => {
    const s = level(["#####", "#@..#", "#####"])
    s.pack = [{ cat: "potion", k: "heal" }]
    const before = D.itemName(s, s.pack[0])
    assert.ok(before.endsWith(" potion") && !before.startsWith("potion of"))
    const t = D.act(s, { type: "use", i: 0 })
    assert.equal(t.known["potion:heal"], true)
    assert.equal(t.pack.length, 0)
    const later = { cat: "potion", k: "heal" }
    assert.equal(D.itemName(t, later), "potion of healing")
})

test("potions: healing caps at the maximum", () => {
    const s = level(["#####", "#@..#", "#####"])
    s.hp = s.maxHp - 3
    s.pack = [{ cat: "potion", k: "heal" }]
    const t = D.act(s, { type: "use", i: 0 })
    assert.equal(t.hp, s.maxHp)
})

test("scrolls: a thunderclap hits the monsters in view", () => {
    const s = level(["#########", "#@......#", "#########"])
    s.mons = [{ k: "rat", x: 5, y: 1, hp: 5, awake: false }]
    s.pack = [{ cat: "scroll", k: "thunder" }]
    D.computeFov(s)
    const t = D.act(s, { type: "use", i: 0 })
    assert.equal(t.mons.length, 0, "a rat has 5 hp and thunder deals 7")
    assert.equal(t.kills, 1)
})

test("scrolls: Sharpening adds to the equipped weapon", () => {
    const s = level(["#####", "#@..#", "#####"])
    s.pack = [{ cat: "scroll", k: "sharp" }]
    const t = D.act(s, { type: "use", i: 0 })
    assert.equal(t.weapon.plus, 1)
})

test("equipping: a weapon swaps with the one in hand", () => {
    const s = level(["#####", "#@..#", "#####"])
    s.pack = [{ cat: "weapon", k: "sabre", plus: 0 }]
    const t = D.act(s, { type: "use", i: 0 })
    assert.equal(t.weapon.k, "sabre")
    assert.equal(t.pack[0].k, "dagger")
})

test("pickup: the relic on the last depth wins the run", () => {
    const s = level(["#####", "#@..#", "#####"], D.MAX_DEPTH)
    s.items = [{ x: 3, y: 1, it: { cat: "relic", k: "heart" } }]
    s.px = 3
    const t = D.act(s, { type: "pickup" })
    assert.equal(t.won, true)
    assert.equal(t.over, true)
    assert.equal(t.dead, false)
    assert.ok(D.summary(t)[0].includes("Heartstone"))
})

test("pickup: a full pack refuses the item", () => {
    const s = level(["#####", "#@..#", "#####"])
    s.pack = []
    for (let i = 0; i < D.PACK_MAX; i++) s.pack.push({ cat: "food", k: "bread" })
    s.items = [{ x: s.px, y: s.py, it: { cat: "potion", k: "heal" } }]
    const t = D.act(s, { type: "pickup" })
    assert.equal(t.pack.length, D.PACK_MAX)
    assert.equal(t.items.length, 1)
})

test("stairs: going down makes a new level one deeper and keeps the run going", () => {
    const s = level(["#####", "#@>.#", "#####"])
    const t = D.act(s, { type: "move", dx: 1, dy: 0 })
    const u = D.act(t, { type: "stairs" })
    assert.equal(u.depth, 2)
    assert.equal(u.maxDepth, 2)
    assert.equal(u.over, false)
})

test("stairs: refused when you are not standing on them", () => {
    const s = level(["#####", "#@>.#", "#####"])
    const t = D.act(s, { type: "stairs" })
    assert.equal(t.depth, 1)
})

test("levelling: 8 experience makes level 2, and the hit points grow", () => {
    const s = level(["#####", "#@..#", "#####"])
    s.xp = 0
    D.gainXp(s, 7)
    assert.equal(s.lvl, 1)
    D.gainXp(s, 1)
    assert.equal(s.lvl, 2)
    assert.equal(s.maxHp, 28)
    assert.equal(s.hp, 28)
})

test("death: hurt to zero ends the run with a cause and the summary says so", () => {
    const s = level(["#####", "#@..#", "#####"], 3)
    s.hp = 2
    D.hurt(s, 5, "a cave rat")
    assert.equal(s.over, true)
    assert.equal(s.dead, true)
    assert.equal(s.hp, 0)
    assert.equal(s.cause, "Killed by a cave rat on depth 3")
    assert.equal(D.summary(s)[0], "Killed by a cave rat on depth 3")
})

test("death: a finished run ignores further actions", () => {
    const s = level(["#####", "#@..#", "#####"])
    s.over = true
    const t = D.act(s, { type: "move", dx: 1, dy: 0 })
    assert.equal(t.px, s.px)
    assert.equal(t.turn, s.turn)
})

test("view: 17 by 17 cells with the player drawn as @", () => {
    const s = level(["#####", "#@..#", "#####"])
    const v = D.view(s)
    assert.equal(v.cells.length, D.VIEW * D.VIEW)
    const at = v.cells.findIndex(c => c.k === "player")
    assert.ok(at >= 0)
    assert.equal(v.cells[at].g, "@")
    assert.equal(v.cells[at].vis, true)
})

test("save: dump and restore round-trip, but a finished run is not restored", () => {
    const s = D.newGame(42, true)
    const back = D.restore(D.dump(s))
    assert.deepEqual(back, JSON.parse(D.dump(s)))
    assert.equal(D.restore(""), null)
    assert.equal(D.restore("not json"), null)
    assert.equal(D.restore("{}"), null)
    s.over = true
    assert.equal(D.restore(D.dump(s)), null)
})

test("daily dungeon: the same date gives the same seed, another date a different one", () => {
    assert.equal(D.dailySeed("2026-12-8"), D.dailySeed("2026-12-8"))
    assert.notEqual(D.dailySeed("2026-12-8"), D.dailySeed("2026-12-9"))
    assert.ok(D.dailySeed("2026-12-8") > 0)
    const a = D.newGame(D.dailySeed("2026-12-8"), true), b = D.newGame(D.dailySeed("2026-12-8"), true)
    assert.deepEqual(a.map, b.map)
})

test("summary: lists depth, level, kills, turns and score", () => {
    const s = D.newGame(3, false)
    const lines = D.summary(s).join("\n")
    assert.ok(lines.includes("Deepest depth: 1 of 10"))
    assert.ok(lines.includes("Character level: 1"))
    assert.ok(lines.includes("Score: "))
})

test("status: shows depth, level, hit points and hunger", () => {
    const s = D.newGame(3, false)
    const line = D.status(s)
    assert.ok(line.includes("Depth 1 of 10"))
    assert.ok(line.includes("HP 24/24"))
    assert.equal(D.hungerWord(s), "Fed")
})

test("monsters: a sleeping monster that is in view and close may wake up, and one far away stays asleep", () => {
    const s = level(["###################", "#@..................#", "###################"])
    s.mons = [{ k: "rat", x: 16, y: 1, hp: 5, awake: false }]
    D.computeFov(s)
    const t = D.act(s, { type: "wait" })
    assert.equal(t.mons[0].awake, false, "too far away to notice the player")
})

test("monsters: a rat next to the player attacks rather than moving", () => {
    const s = level(["#####", "#@r.#", "#####"])
    s.mons[0].awake = true
    s.hp = 20
    const t = D.act(s, { type: "wait" })
    const msgs = t.log.slice(-3).join(" ")
    assert.ok(/cave rat/.test(msgs), "the rat reacted: " + msgs)
    assert.equal(t.mons[0].x, 2)
})

test("recent: returns the last lines of the log", () => {
    const s = D.newGame(3, false)
    const t = D.act(s, { type: "wait" })
    assert.equal(D.recent(t, 3).length, 2)
    assert.equal(D.recent(t, 1)[0], "You wait.")
})

test("floor tiles exist on every generated depth", () => {
    const s = D.newGame(9, false)
    assert.ok(floorTiles(s).length > 40)
})
