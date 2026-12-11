.pragma library
// "Moonfall" - a hidden-role village game for tablets (an original design, not a copy of any published game).
// Villagers try to find the wolves; the wolves try to outnumber the village.
// Night: wolves choose a victim, the Seer looks at one player, the Healer protects one player.
// Day: the village votes one player out. The host tablet is the referee and runs this state machine.
// Pure: no Qt, no root.

// t: "Villager"  // t: "Wolf"  // t: "Seer"  // t: "Healer"
var PLAYER_ROLES = { villager: "Villager", wolf: "Wolf", seer: "Seer", healer: "Healer" }

// How many of each role for n players (n >= 4): wolves about a quarter, one Seer, a Healer from 6 players.
function rolePlan(n) {
    var wolves = Math.max(1, Math.floor(n / 4))
    var seer = n >= 4 ? 1 : 0
    var healer = n >= 6 ? 1 : 0
    var villagers = n - wolves - seer - healer
    var out = []
    for (var i = 0; i < wolves; i++) out.push("wolf")
    if (seer) out.push("seer")
    if (healer) out.push("healer")
    for (var j = 0; j < villagers; j++) out.push("villager")
    return out
}

function shuffled(rand, a) {
    var r = rand || Math.random, b = a.slice()
    for (var i = b.length - 1; i > 0; i--) { var j = Math.floor(r() * (i + 1)); var t = b[i]; b[i] = b[j]; b[j] = t }
    return b
}

// ids: player ids (host included). Returns a new game state, starting at night 1.
function create(ids, rand) {
    var roles = shuffled(rand, rolePlan(ids.length))
    var players = {}
    for (var i = 0; i < ids.length; i++) players[ids[i]] = { role: roles[i], alive: true }
    return { players: players, order: ids.slice(), phase: "night", day: 1, acts: {}, votes: {}, log: [], winner: null }
}

function alive(state) { return state.order.filter(function (id) { return state.players[id].alive }) }
function aliveWith(state, role) { return alive(state).filter(function (id) { return state.players[id].role === role }) }

function wolvesAlive(state) { return aliveWith(state, "wolf").length }
function villagersAlive(state) { return alive(state).length - wolvesAlive(state) }

// Night actions the host still waits for: [{id, act}]
function pendingNight(state) {
    var out = []
    if (state.phase !== "night") return out
    aliveWith(state, "wolf").forEach(function (id) { if (!state.acts[id]) out.push({ id: id, act: "kill" }) })
    aliveWith(state, "seer").forEach(function (id) { if (!state.acts[id]) out.push({ id: id, act: "peek" }) })
    aliveWith(state, "healer").forEach(function (id) { if (!state.acts[id]) out.push({ id: id, act: "heal" }) })
    return out
}

// Record one night action. Returns { ok, error }. Targets must be alive; a wolf may not pick a wolf;
// the seer may not look at self. The healer may protect anyone alive, including self.
function nightAct(state, id, act, target) {
    // t: "It is not night."
    if (state.phase !== "night") return { ok: false, error: "It is not night." }
    var p = state.players[id]
    // t: "You are not in the game."
    if (!p || !p.alive) return { ok: false, error: "You are not in the game." }
    // t: "You already chose."
    if (state.acts[id]) return { ok: false, error: "You already chose." }
    var t = state.players[target]
    // t: "Pick a player who is still alive."
    if (!t || !t.alive) return { ok: false, error: "Pick a player who is still alive." }
    // t: "Wolves do not eat wolves."
    if (act === "kill" && p.role === "wolf" && t.role === "wolf") return { ok: false, error: "Wolves do not eat wolves." }
    // t: "Look at someone else."
    if (act === "peek" && p.role === "seer" && target === id) return { ok: false, error: "Look at someone else." }
    var want = { wolf: "kill", seer: "peek", healer: "heal" }[p.role]
    // t: "That is not your night action."
    if (act !== want) return { ok: false, error: "That is not your night action." }
    state.acts[id] = { act: act, target: target }
    return { ok: true }
}

// Resolve night when every action is in (or the host forces it). Returns the result for the host to announce:
// { victim (id or null), saved (bool), peek: { seer, target, wolf (bool) } or null }
function resolveNight(state) {
    var kills = {}, heals = {}, peeks = []
    Object.keys(state.acts).forEach(function (id) {
        var a = state.acts[id]
        if (a.act === "kill") kills[a.target] = (kills[a.target] || 0) + 1
        if (a.act === "heal") heals[a.target] = true
        if (a.act === "peek") peeks.push({ seer: id, target: a.target })
    })
    // The wolves' pick is the most-named player; ties go to the first one named in the order of players.
    var victim = null, best = 0
    state.order.forEach(function (id) { if (kills[id] && kills[id] > best) { best = kills[id]; victim = id } })
    var saved = !!(victim && heals[victim])
    if (victim && !saved) state.players[victim].alive = false
    var peek = peeks.length ? { seer: peeks[0].seer, target: peeks[0].target, wolf: state.players[peeks[0].target].role === "wolf" } : null
    state.lastNight = { victim: victim, saved: saved, peek: peek }
    state.acts = {}
    state.phase = "day"
    state.votes = {}
    state.winner = checkWinner(state)
    return state.lastNight
}

// Day vote: any living player votes for one living player (not self).
function vote(state, id, target) {
    // t: "Voting is only in the day."
    if (state.phase !== "day") return { ok: false, error: "Voting is only in the day." }
    // t: "You are out of the game."
    if (!state.players[id] || !state.players[id].alive) return { ok: false, error: "You are out of the game." }
    // t: "Pick someone still in the game."
    if (!state.players[target] || !state.players[target].alive) return { ok: false, error: "Pick someone still in the game." }
    // t: "You cannot vote for yourself."
    if (target === id) return { ok: false, error: "You cannot vote for yourself." }
    state.votes[id] = target
    return { ok: true }
}

function pendingVotes(state) { return alive(state).filter(function (id) { return !state.votes[id] }) }

// Close the vote once everyone has voted (or the host forces it). A tie or no votes sends nobody out.
// Returns { out (id or null), tally: {id: count} }.
function resolveDay(state) {
    var tally = {}
    Object.keys(state.votes).forEach(function (v) { var t = state.votes[v]; tally[t] = (tally[t] || 0) + 1 })
    var out = null, best = 0, tie = false
    Object.keys(tally).forEach(function (id) {
        if (tally[id] > best) { best = tally[id]; out = id; tie = false }
        else if (tally[id] === best) tie = true
    })
    if (tie) out = null
    if (out) state.players[out].alive = false
    state.lastDay = { out: out, tally: tally }
    state.votes = {}
    state.winner = checkWinner(state)
    if (!state.winner) { state.phase = "night"; state.day += 1 }
    return state.lastDay
}

// "wolves" when wolves are at least half the living, "villagers" when no wolf lives, else null.
function checkWinner(state) {
    var w = wolvesAlive(state), v = villagersAlive(state)
    if (w === 0) return "villagers"
    if (w >= v) return "wolves"
    return null
}

// What everyone may see: no roles except for players who are out (their role is revealed when they go).
function publicView(state) {
    var players = state.order.map(function (id) {
        var p = state.players[id]
        return { id: id, alive: p.alive, role: p.alive ? null : p.role }
    })
    return { phase: state.phase, day: state.day, players: players, winner: state.winner, lastNight: state.lastNight ? { victim: state.lastNight.victim, saved: state.lastNight.saved } : null, lastDay: state.lastDay || null }
}

// The private card a player sees for their own role.
function secretFor(state, id) {
    var p = state.players[id]
    if (!p) return null
    var extra = ""
    if (p.role === "wolf") extra = "The other wolves: " + state.order.filter(function (x) { return x !== id && state.players[x].role === "wolf" }).join(", ")
    return { role: p.role, extra: extra }
}

if (typeof module !== "undefined") module.exports = {
    ROLES: PLAYER_ROLES, rolePlan: rolePlan, create: create, alive: alive, pendingNight: pendingNight,
    nightAct: nightAct, resolveNight: resolveNight, vote: vote, pendingVotes: pendingVotes,
    resolveDay: resolveDay, checkWinner: checkWinner, publicView: publicView, secretFor: secretFor
}
