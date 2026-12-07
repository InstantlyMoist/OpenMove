// Generates the TABLE constant of rmshell/qml/HintsPoker.js: for every hold of 0-2 cards, the exact average payout
// (coins per coin bet) over all draws from the other cards. Run: node tests/gen-videopoker-table.js
const { load } = require("./run.js")
const P = load("HintsPoker")
const rl = (x) => ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"][x]
function avg(heldR, heldS, royal) {
    const seen = new Set(heldR.map((r, i) => r * 4 + heldS[i])), pr = [], ps = []
    for (let x = 0; x < 13; x++) for (let u = 0; u < 4; u++) if (!seen.has(x * 4 + u)) { pr.push(x); ps.push(u) }
    const k = heldR.length, r = heldR.concat([0, 0, 0, 0, 0]).slice(0, 5), s = heldS.concat([0, 0, 0, 0, 0]).slice(0, 5)
    let t = 0
    const rec = (pos, from) => {                              // generic: sumDraws only handles up to 3 drawn cards
        if (pos === 5) { const v = P.pay(r, s); t += v === 1000 ? royal : v; return }
        for (let i = from; i < pr.length; i++) { r[pos] = pr[i]; s[pos] = ps[i]; rec(pos + 1, i + 1) }
    }
    rec(k, 0)
    return t / P.choose(pr.length, 5 - k)
}
const out = { r250: {}, r800: {} }
for (const royal of [250, 800]) {
    const t = out[royal === 800 ? "r800" : "r250"]
    t[""] = avg([], [], royal)
    for (let a = 0; a < 13; a++) {
        t[rl(a)] = avg([a], [0], royal)
        for (let b = 0; b <= a; b++) {
            if (a === b) t[rl(a) + rl(a)] = avg([a, a], [0, 1], royal)
            else { t[rl(a) + rl(b) + "s"] = avg([a, b], [0, 0], royal); t[rl(a) + rl(b) + "o"] = avg([a, b], [0, 1], royal) }
        }
    }
    for (const k in t) t[k] = Math.round(t[k] * 10000) / 10000
}
console.log("var TABLE = " + JSON.stringify(out))
