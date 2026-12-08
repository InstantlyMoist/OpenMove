.pragma library
// Shared helpers for "Party nearby" (games for several tablets over LanLink). Pure: no Qt, no root.
// The host tablet is the referee: it keeps the real state and sends each tablet only what it may see.

function shuffled(rand, a) {
    var r = rand || Math.random, b = a.slice()
    for (var i = b.length - 1; i > 0; i--) { var j = Math.floor(r() * (i + 1)); var t = b[i]; b[i] = b[j]; b[j] = t }
    return b
}

// Player list from the host's roster: [{id, name}], the host first.
function roster(hostName, clients) {
    var out = [{ id: "host", name: hostName || "Host" }]
    for (var i = 0; i < clients.length; i++) out.push({ id: clients[i].id, name: clients[i].name || "Player" })
    return out
}

function nameOf(list, id) {
    for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i].name
    return "Someone"
}

// Keep a text message short and plain for the log.
function clean(s, max) {
    s = String(s === undefined || s === null ? "" : s).replace(/\s+/g, " ").trim()
    return s.length > (max || 80) ? s.slice(0, (max || 80) - 1) + "…" : s
}

// A plan for an even split of a list among n players, used for "who goes first".
function firstPlayer(ids, rand) { return ids[Math.floor((rand || Math.random)() * ids.length)] }

if (typeof module !== "undefined") module.exports = { shuffled: shuffled, roster: roster, nameOf: nameOf, clean: clean, firstPlayer: firstPlayer }
