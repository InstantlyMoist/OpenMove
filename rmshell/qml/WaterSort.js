.pragma library
// Water sort helpers. A state is an array of tubes; each tube is an array of colour
// indices, bottom first. Every tube holds at most CAP layers.
var CAP = 4

function top(t) { return t.length ? t[t.length - 1] : -1 }

function topRun(t) {
    var n = 0
    for (var i = t.length - 1; i >= 0 && t[i] === t[t.length - 1]; i--) n++
    return n
}

function isMono(t) {
    for (var i = 1; i < t.length; i++) if (t[i] !== t[0]) return false
    return true
}

function solved(tubes) {
    for (var i = 0; i < tubes.length; i++) {
        var t = tubes[i]
        if (t.length === 0) continue
        if (t.length !== CAP || !isMono(t)) return false
    }
    return true
}

// Amount that would move from tube f to tube t, or 0 if the pour is not allowed.
function amount(tubes, f, t) {
    if (f === t) return 0
    var src = tubes[f], dst = tubes[t]
    if (src.length === 0 || dst.length >= CAP) return 0
    if (dst.length === 0) {
        // pouring a single-colour tube into an empty one changes nothing useful
        if (isMono(src)) return 0
        return Math.min(topRun(src), CAP)
    }
    if (top(dst) !== top(src)) return 0
    return Math.min(topRun(src), CAP - dst.length)
}

function pour(tubes, f, t) {
    var a = amount(tubes, f, t)
    if (a === 0) return null
    var out = tubes.map(function (x) { return x.slice() })
    var c = top(out[f])
    for (var k = 0; k < a; k++) out[f].pop()
    for (var j = 0; j < a; j++) out[t].push(c)
    return out
}

function legalMoves(tubes) {
    var out = []
    for (var f = 0; f < tubes.length; f++)
        for (var t = 0; t < tubes.length; t++)
            if (amount(tubes, f, t) > 0) out.push({ f: f, t: t })
    return out
}

function key(tubes) {
    return tubes.map(function (x) { return x.join("") }).join("|")
}

// Depth-first search with a visited set and a node budget. Returns the list of moves
// {f, t} that solves the position, or null if none was found within the budget.
function solve(start, limit) {
    var seen = {}, count = 0, overBudget = false
    function dfs(state, moves) {
        count++
        if (count > limit) { overBudget = true; return null }
        if (solved(state)) return moves
        var k = key(state)
        if (seen[k]) return null
        seen[k] = true
        var ms = legalMoves(state)
        // prefer pours onto a matching top, then pours into empty tubes
        ms.sort(function (a, b) {
            var sa = state[a.t].length ? 0 : 1, sb = state[b.t].length ? 0 : 1
            return sa - sb
        })
        for (var i = 0; i < ms.length; i++) {
            var next = pour(state, ms[i].f, ms[i].t)
            var r = dfs(next, moves.concat([ms[i]]))
            if (r) return r
            if (overBudget) return null
        }
        return null
    }
    return dfs(start, [])
}

// Can the position still be sorted? true / false, or null when the node budget ran out (then nothing is claimed).
// Only allowed pours count, and a visited set stops pouring back and forth from counting as progress, so false
// means every reachable position was seen and none is sorted (which includes having no legal pour at all).
function solvable(start, limit) {
    var seen = {}, count = 0, over = false
    function dfs(state) {
        if (solved(state)) return true
        var k = key(state)
        if (seen[k]) return false
        seen[k] = true
        if (++count > limit) { over = true; return false }
        var ms = legalMoves(state)
        for (var i = 0; i < ms.length; i++) {
            if (dfs(pour(state, ms[i].f, ms[i].t))) return true
            if (over) return false
        }
        return false
    }
    var ok = dfs(start)
    return ok ? true : (over ? null : false)
}
// "won" | "stuck" (can no longer be sorted: no pour, or only pointless ones) | "play"
function status(tubes, limit) {
    if (solved(tubes)) return "won"
    if (legalMoves(tubes).length === 0) return "stuck"
    return solvable(tubes, limit === undefined ? 15000 : limit) === false ? "stuck" : "play"
}
if (typeof module !== "undefined") module.exports = { CAP: CAP, solved: solved, amount: amount, pour: pour, legalMoves: legalMoves, solve: solve, solvable: solvable, status: status, generate: generate }

// Random level with `colours` colours: every colour has CAP layers spread over the
// colours' tubes, two tubes start empty. Only levels proven solvable are returned.
function generate(colours) {
    for (var attempt = 0; attempt < 60; attempt++) {
        var units = []
        for (var c = 0; c < colours; c++) for (var k = 0; k < CAP; k++) units.push(c)
        for (var i = units.length - 1; i > 0; i--) {
            var j = Math.floor(Math.random() * (i + 1))
            var tmp = units[i]; units[i] = units[j]; units[j] = tmp
        }
        var tubes = []
        for (var t = 0; t < colours + 2; t++) tubes.push([])
        for (var u = 0; u < units.length; u++) tubes[Math.floor(u / CAP)].push(units[u])
        if (solved(tubes)) continue
        var plan = solve(tubes, 60000)
        if (plan && plan.length >= colours) return { tubes: tubes, optimal: plan.length }
    }
    return null
}
