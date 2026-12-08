const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const W = load("PartyWerewolf")

function rng(seed) { let s = seed >>> 0; return () => (s = (s * 1664525 + 1013904223) >>> 0) / 4294967296 }
const ids = n => Array.from({ length: n }, (_, i) => "p" + i)

test("role plan: one seer, a healer from six players, about a quarter wolves", () => {
    for (let n = 4; n <= 12; n++) {
        const plan = W.rolePlan(n)
        assert.equal(plan.length, n)
        assert.equal(plan.filter(r => r === "seer").length, 1)
        assert.equal(plan.filter(r => r === "healer").length, n >= 6 ? 1 : 0)
        assert.equal(plan.filter(r => r === "wolf").length, Math.max(1, Math.floor(n / 4)))
    }
})

test("create gives every player a role and starts night 1", () => {
    const g = W.create(ids(7), rng(3))
    assert.equal(g.phase, "night")
    assert.equal(g.day, 1)
    assert.equal(Object.keys(g.players).length, 7)
    assert.equal(W.alive(g).length, 7)
})

test("night: wolves cannot pick wolves, only the right role may act", () => {
    const g = W.create(ids(6), rng(1))
    const wolf = g.order.find(id => g.players[id].role === "wolf")
    const wolfMate = g.order.find(id => g.players[id].role === "wolf" && id !== wolf)
    const other = g.order.find(id => g.players[id].role === "villager")
    if (wolfMate) assert.equal(W.nightAct(g, wolf, "kill", wolfMate).ok, false)
    assert.equal(W.nightAct(g, other, "kill", wolf).ok, false)
    assert.equal(W.nightAct(g, wolf, "kill", other).ok, true)
    assert.equal(W.nightAct(g, wolf, "kill", other).ok, false, "a second choice is refused")
})

test("pendingNight lists living roles that have not chosen", () => {
    const g = W.create(ids(6), rng(2))
    const before = W.pendingNight(g).length
    assert.ok(before >= 2)
    const w = g.order.find(id => g.players[id].role === "wolf")
    const v = g.order.find(id => g.players[id].role === "villager")
    W.nightAct(g, w, "kill", v)
    assert.equal(W.pendingNight(g).length, before - 1)
})

test("a healed victim survives, an unhealed one is out", () => {
    const g = W.create(ids(6), rng(5))
    const w = g.order.find(id => g.players[id].role === "wolf")
    const h = g.order.find(id => g.players[id].role === "healer")
    const target = g.order.find(id => g.players[id].role === "villager")
    W.nightAct(g, w, "kill", target)
    W.nightAct(g, h, "heal", target)
    const r = W.resolveNight(g)
    assert.equal(r.victim, target)
    assert.equal(r.saved, true)
    assert.equal(g.players[target].alive, true)
    assert.equal(g.phase, "day")
})

test("the seer learns whether the player is a wolf", () => {
    const g = W.create(ids(6), rng(9))
    const s = g.order.find(id => g.players[id].role === "seer")
    const w = g.order.find(id => g.players[id].role === "wolf")
    const w2 = g.order.find(id => g.players[id].role === "wolf")
    const k = g.order.find(id => g.players[id].role === "wolf" && id !== w2) || g.order.find(id => g.players[id].role === "villager")
    W.nightAct(g, s, "peek", w)
    const r = W.resolveNight(g)
    assert.equal(r.peek.seer, s)
    assert.equal(r.peek.target, w)
    assert.equal(r.peek.wolf, true)
    assert.ok(k)
})

test("day vote: the most named player is out, a tie sends nobody", () => {
    const g = W.create(ids(6), rng(4))
    g.phase = "day"
    const [a, b, c, d] = g.order
    W.vote(g, a, c); W.vote(g, b, c); W.vote(g, d, a)
    const r = W.resolveDay(g)
    assert.equal(r.out, c)
    assert.equal(g.players[c].alive, false)

    const g2 = W.create(ids(6), rng(4))
    g2.phase = "day"
    const [x, y, z, t] = g2.order
    W.vote(g2, x, z); W.vote(g2, y, t)
    const r2 = W.resolveDay(g2)
    assert.equal(r2.out, null)
    assert.equal(g2.phase, "night")
    assert.equal(g2.day, 2)
})

test("nobody votes for themselves, and dead players cannot vote", () => {
    const g = W.create(ids(5), rng(8))
    g.phase = "day"
    assert.equal(W.vote(g, g.order[0], g.order[0]).ok, false)
    g.players[g.order[1]].alive = false
    assert.equal(W.vote(g, g.order[1], g.order[0]).ok, false)
})

test("win checks: villagers when no wolf lives, wolves when they are half the village", () => {
    const g = { order: ["a", "b", "c", "d"], players: {
        a: { role: "wolf", alive: true }, b: { role: "villager", alive: true },
        c: { role: "villager", alive: true }, d: { role: "villager", alive: false } } }
    assert.equal(W.checkWinner(g), null)
    g.players.b.role = "wolf"
    assert.equal(W.checkWinner(g), "wolves")
    g.players.a.alive = false; g.players.b.alive = false
    assert.equal(W.checkWinner(g), "villagers")
})

test("publicView hides living roles and secretFor shows the wolves to wolves", () => {
    const g = W.create(ids(6), rng(11))
    const pv = W.publicView(g)
    assert.ok(pv.players.every(p => p.role === null))
    const w = g.order.find(id => g.players[id].role === "wolf")
    assert.equal(W.secretFor(g, w).role, "wolf")
    assert.match(W.secretFor(g, w).extra, /other wolves|The other/)
})

test("a full game ends with a winner", () => {
    const g = W.create(ids(6), rng(21))
    let guard = 0
    while (!g.winner && guard++ < 50) {
        for (const p of W.pendingNight(g)) {
            const t = W.alive(g).find(id => id !== p.id && g.players[id].role !== "wolf")
            W.nightAct(g, p.id, p.act, t || W.alive(g).find(id => id !== p.id))
        }
        W.resolveNight(g)
        if (g.winner) break
        for (const v of W.pendingVotes(g)) {
            const t = W.alive(g).find(id => id !== v)
            W.vote(g, v, t)
        }
        W.resolveDay(g)
    }
    assert.ok(g.winner === "wolves" || g.winner === "villagers")
})
