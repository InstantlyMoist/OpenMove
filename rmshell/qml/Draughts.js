.pragma library
// International (Dutch) draughts on 10x10: men capture both ways, flying kings,
// mandatory capture of the maximum number of pieces, promotion only at the end of a move.
// Board: array of 100, "" | "w" | "W" | "b" | "B". White moves up (towards row 0).
function start() { var b = []; for (var i = 0; i < 100; i++) { var r = Math.floor(i / 10), c = i % 10; b.push((r + c) % 2 === 1 ? (r < 4 ? "b" : r > 5 ? "w" : "") : "") } return b }
function side(p) { return p === "" ? "" : p.toLowerCase() }
function inb(r, c) { return r >= 0 && r < 10 && c >= 0 && c < 10 }
var DIRS = [[-1, -1], [-1, 1], [1, -1], [1, 1]]
function captures(b, from, who) {
    var p = b[from], king = p === p.toUpperCase(), out = []
    function dfs(sq, path, caps) {
        var r = Math.floor(sq / 10), c = sq % 10, found = false
        for (var d = 0; d < 4; d++) {
            var dr = DIRS[d][0], dc = DIRS[d][1], rr = r + dr, cc = c + dc
            if (king) while (inb(rr, cc) && (b[rr * 10 + cc] === "" || rr * 10 + cc === from)) { rr += dr; cc += dc }
            if (!inb(rr, cc)) continue
            var mid = rr * 10 + cc
            if (side(b[mid]) === "" || side(b[mid]) === who || caps.indexOf(mid) >= 0) continue
            var lr = rr + dr, lc = cc + dc
            while (inb(lr, lc) && (b[lr * 10 + lc] === "" || lr * 10 + lc === from)) {
                found = true
                dfs(lr * 10 + lc, path.concat([lr * 10 + lc]), caps.concat([mid]))
                if (!king) break
                lr += dr; lc += dc
            }
        }
        if (!found && caps.length) out.push({ path: path, caps: caps })
    }
    dfs(from, [from], [])
    return out
}
function moves(b, who) {
    var caps = [], quiet = []
    for (var i = 0; i < 100; i++) {
        if (side(b[i]) !== who) continue
        caps = caps.concat(captures(b, i, who))
        var king = b[i] === b[i].toUpperCase(), r = Math.floor(i / 10), c = i % 10
        for (var d = 0; d < 4; d++) {
            var dr = DIRS[d][0], dc = DIRS[d][1]
            if (!king && dr !== (who === "w" ? -1 : 1)) continue
            var rr = r + dr, cc = c + dc
            while (inb(rr, cc) && b[rr * 10 + cc] === "") { quiet.push({ path: [i, rr * 10 + cc], caps: [] }); if (!king) break; rr += dr; cc += dc }
        }
    }
    if (caps.length) { var mx = Math.max.apply(null, caps.map(function(m) { return m.caps.length })); return caps.filter(function(m) { return m.caps.length === mx }) }
    return quiet
}
function apply(b, m) {
    var n = b.slice(), from = m.path[0], to = m.path[m.path.length - 1], p = n[from]
    n[from] = ""; m.caps.forEach(function(s) { n[s] = "" })
    var r = Math.floor(to / 10)
    if (p === "w" && r === 0) p = "W"; if (p === "b" && r === 9) p = "B"
    n[to] = p; return n
}
function evaluate(b) {                      // from black's (computer's) view
    var s = 0
    for (var i = 0; i < 100; i++) { var p = b[i]; if (!p) continue; var r = Math.floor(i / 10), c = i % 10
        var v = p === "b" ? 100 + r * 3 + (c > 1 && c < 8 ? 4 : 0) : p === "B" ? 320 : p === "w" ? -(100 + (9 - r) * 3 + (c > 1 && c < 8 ? 4 : 0)) : -320
        s += v }
    return s
}
var deadline = 0, out = false
function search(b, d, a, be, who) {
    if (Date.now() > deadline) out = true
    var ms = moves(b, who)
    if (!ms.length) return who === "b" ? -100000 - d : 100000 + d
    if (d <= 0 && !ms[0].caps.length) return evaluate(b)
    if (d <= -4) return evaluate(b)
    for (var i = 0; i < ms.length; i++) {
        var v = search(apply(b, ms[i]), d - 1, a, be, who === "b" ? "w" : "b")
        if (who === "b") { if (v > a) a = v } else { if (v < be) be = v }
        if (a >= be || out) break
    }
    return who === "b" ? a : be
}
function best(b, depth, ms_) {
    var ms = moves(b, "b"); if (ms.length <= 1) return ms[0]
    deadline = Date.now() + ms_; var pick = ms[0]
    for (var d = 1; d <= depth; d++) {
        out = false; var bv = -1e9, cand = null
        for (var i = 0; i < ms.length; i++) { var v = search(apply(b, ms[i]), d - 1, bv, 1e9, "w") + Math.random() * 2; if (out) break; if (v > bv) { bv = v; cand = ms[i] } }
        if (out) break; if (cand) pick = cand
    }
    return pick
}

// ---- Hint: the move the AI would play for white (same search, sides swapped: white minimises evaluate()) ----
function numWord(n) { return ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"][n] || String(n) }
function hintMove(b, depth, ms_) {
    var ms = moves(b, "w"); if (!ms.length) return null; if (ms.length === 1) return ms[0]
    deadline = Date.now() + ms_; var pick = ms[0]
    for (var d = 1; d <= depth; d++) {
        out = false; var bv = 1e9, cand = null
        for (var i = 0; i < ms.length; i++) { var v = search(apply(b, ms[i]), d - 1, -1e9, bv, "b"); if (out) break; if (v < bv) { bv = v; cand = ms[i] } }
        if (out) break; if (cand) pick = cand
    }
    return pick
}
// { m: move, why } for the human (white), or null when white has no move
function hint(b) {
    var m = hintMove(b, 5, 600); if (!m) return null
    var to = m.path[m.path.length - 1], why
    // t: "Takes one piece"
    // t: "Takes two pieces"
    // t: "Takes three pieces"
    // t: "Takes four pieces"
    // t: "Takes five pieces"
    // t: "Takes six pieces"
    // t: "Takes seven pieces"
    // t: "Takes eight pieces"
    // t: "Takes nine pieces"
    // t: "Takes ten pieces"
    // t: "Takes %1 pieces"
    // t: "Becomes a king"
    // t: "The best move after looking ahead"
    if (m.caps.length) why = "Takes " + numWord(m.caps.length) + (m.caps.length === 1 ? " piece" : " pieces")
    else if (b[m.path[0]] === "w" && Math.floor(to / 10) === 0) why = "Becomes a king"
    else why = "The best move after looking ahead"
    return { m: m, why: why }
}
if (typeof module !== "undefined") module.exports = { start: start, moves: moves, apply: apply, hint: hint, hintMove: hintMove }
