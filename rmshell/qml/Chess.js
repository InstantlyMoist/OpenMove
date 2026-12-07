.pragma library
// Small chess engine: full legal moves (castling, en passant, promotion to queen),
// negamax alpha-beta with a capture-only quiescence search and a time limit.
var N = -8, S = 8, E = 1, W = -1
var VAL = { p: 100, n: 320, b: 330, r: 500, q: 900, k: 0 }
function start() {
    var r = "rnbqkbnr", b = []
    for (var i = 0; i < 8; i++) b.push(r[i])
    for (i = 0; i < 8; i++) b.push("p")
    for (i = 0; i < 32; i++) b.push("")
    for (i = 0; i < 8; i++) b.push("P")
    for (i = 0; i < 8; i++) b.push(r[i].toUpperCase())
    return { b: b, w: true, c: "KQkq", ep: -1 }
}
function white(p) { return p !== "" && p === p.toUpperCase() }
function mine(st, p) { return p !== "" && white(p) === st.w }
function attacked(b, sq, byWhite) {
    var r = sq >> 3, f = sq & 7, i, t, p
    var pawnDir = byWhite ? 1 : -1                     // attacker pawns sit below (white) / above (black)
    for (var df = -1; df <= 1; df += 2) { var rr = r + pawnDir, ff = f + df
        if (rr >= 0 && rr < 8 && ff >= 0 && ff < 8) { p = b[rr * 8 + ff]; if (p === (byWhite ? "P" : "p")) return true } }
    var kn = [[1, 2], [2, 1], [-1, 2], [-2, 1], [1, -2], [2, -1], [-1, -2], [-2, -1]]
    for (i = 0; i < 8; i++) { var kr = r + kn[i][0], kf = f + kn[i][1]
        if (kr >= 0 && kr < 8 && kf >= 0 && kf < 8) { p = b[kr * 8 + kf]; if (p === (byWhite ? "N" : "n")) return true } }
    var dirs = [[0, 1], [0, -1], [1, 0], [-1, 0], [1, 1], [1, -1], [-1, 1], [-1, -1]]
    for (i = 0; i < 8; i++) {
        var dr = dirs[i][0], dc = dirs[i][1], cr = r + dr, cf = f + dc, dist = 1
        while (cr >= 0 && cr < 8 && cf >= 0 && cf < 8) {
            p = b[cr * 8 + cf]
            if (p !== "") {
                if (white(p) === byWhite) { t = p.toLowerCase()
                    if (t === "q" || (i < 4 && t === "r") || (i >= 4 && t === "b") || (dist === 1 && t === "k")) return true }
                break
            }
            cr += dr; cf += dc; dist++
        }
    }
    return false
}
function kingSq(b, w) { var k = w ? "K" : "k"; return b.indexOf(k) }
function inCheck(st) { return attacked(st.b, kingSq(st.b, st.w), !st.w) }
function pseudo(st, capturesOnly) {
    var b = st.b, out = [], w = st.w
    function add(f, t, extra) { if (capturesOnly && b[t] === "" && !(extra && extra.ep)) return; var m = { f: f, t: t }; if (extra) for (var k in extra) m[k] = extra[k]; out.push(m) }
    for (var sq = 0; sq < 64; sq++) {
        var p = b[sq]; if (!mine(st, p)) continue
        var t = p.toLowerCase(), r = sq >> 3, f = sq & 7, i
        if (t === "p") {
            var d = w ? -1 : 1, r1 = r + d, last = w ? 0 : 7
            if (r1 >= 0 && r1 < 8 && b[r1 * 8 + f] === "") {
                add(sq, r1 * 8 + f, r1 === last ? { promo: true } : null)
                var startRow = w ? 6 : 1
                if (r === startRow && b[(r + 2 * d) * 8 + f] === "" && !capturesOnly) out.push({ f: sq, t: (r + 2 * d) * 8 + f, dbl: true })
            }
            for (var df = -1; df <= 1; df += 2) { var ff = f + df; if (ff < 0 || ff > 7 || r1 < 0 || r1 > 7) continue
                var to = r1 * 8 + ff
                if (b[to] !== "" && !mine(st, b[to])) add(sq, to, r1 === last ? { promo: true } : null)
                else if (to === st.ep) add(sq, to, { ep: true }) }
        } else if (t === "n" || t === "k") {
            var jumps = t === "n" ? [[1, 2], [2, 1], [-1, 2], [-2, 1], [1, -2], [2, -1], [-1, -2], [-2, -1]]
                                  : [[0, 1], [0, -1], [1, 0], [-1, 0], [1, 1], [1, -1], [-1, 1], [-1, -1]]
            for (i = 0; i < 8; i++) { var jr = r + jumps[i][0], jf = f + jumps[i][1]
                if (jr < 0 || jr > 7 || jf < 0 || jf > 7) continue
                var tt = jr * 8 + jf; if (!mine(st, b[tt])) add(sq, tt) }
            if (t === "k" && !capturesOnly) {
                var home = w ? 60 : 4
                if (sq === home && !attacked(b, home, !w)) {
                    if (st.c.indexOf(w ? "K" : "k") >= 0 && b[home + 1] === "" && b[home + 2] === "" && !attacked(b, home + 1, !w) && !attacked(b, home + 2, !w))
                        out.push({ f: sq, t: home + 2, castle: 1 })
                    if (st.c.indexOf(w ? "Q" : "q") >= 0 && b[home - 1] === "" && b[home - 2] === "" && b[home - 3] === "" && !attacked(b, home - 1, !w) && !attacked(b, home - 2, !w))
                        out.push({ f: sq, t: home - 2, castle: -1 })
                }
            }
        } else {
            var dirs = t === "r" ? [[0, 1], [0, -1], [1, 0], [-1, 0]] : t === "b" ? [[1, 1], [1, -1], [-1, 1], [-1, -1]]
                     : [[0, 1], [0, -1], [1, 0], [-1, 0], [1, 1], [1, -1], [-1, 1], [-1, -1]]
            for (i = 0; i < dirs.length; i++) { var cr = r + dirs[i][0], cf = f + dirs[i][1]
                while (cr >= 0 && cr < 8 && cf >= 0 && cf < 8) { var s2 = cr * 8 + cf
                    if (b[s2] === "") add(sq, s2); else { if (!mine(st, b[s2])) add(sq, s2); break }
                    cr += dirs[i][0]; cf += dirs[i][1] } }
        }
    }
    return out
}
function make(st, m) {
    var b = st.b.slice(), p = b[m.f], w = st.w, c = st.c
    b[m.t] = m.promo ? (w ? "Q" : "q") : p; b[m.f] = ""
    if (m.ep) b[m.t + (w ? 8 : -8)] = ""
    if (m.castle === 1) { b[m.t - 1] = b[m.t + 1]; b[m.t + 1] = "" }
    if (m.castle === -1) { b[m.t + 1] = b[m.t - 2]; b[m.t - 2] = "" }
    if (p === "K") c = c.replace("K", "").replace("Q", ""); if (p === "k") c = c.replace("k", "").replace("q", "")
    if (m.f === 63 || m.t === 63) c = c.replace("K", ""); if (m.f === 56 || m.t === 56) c = c.replace("Q", "")
    if (m.f === 7 || m.t === 7) c = c.replace("k", ""); if (m.f === 0 || m.t === 0) c = c.replace("q", "")
    return { b: b, w: !w, c: c, ep: m.dbl ? (m.f + m.t) / 2 : -1 }
}
function legal(st, capturesOnly) {
    return pseudo(st, capturesOnly).filter(function(m) { var n = make(st, m); return !attacked(n.b, kingSq(n.b, st.w), n.w) })
}
var PST_CENTER = [0, 1, 2, 3, 3, 2, 1, 0]
function evaluate(st) {                                 // from the side to move
    var s = 0, b = st.b
    for (var i = 0; i < 64; i++) {
        var p = b[i]; if (p === "") continue
        var t = p.toLowerCase(), v = VAL[t], r = i >> 3, f = i & 7, wp = white(p)
        if (t === "n" || t === "b") v += 6 * (PST_CENTER[r] + PST_CENTER[f])
        else if (t === "p") v += 8 * (wp ? 6 - r : r - 1) + (f >= 2 && f <= 5 ? 6 : 0)
        else if (t === "q") v += 2 * (PST_CENTER[r] + PST_CENTER[f])
        else if (t === "k") v += (wp ? (r === 7 ? 15 : -10) : (r === 0 ? 15 : -10))
        s += wp ? v : -v
    }
    return st.w ? s : -s
}
var deadline = 0, nodes = 0, timedOut = false
function order(st, ms) { return ms.sort(function(a, b) { return (st.b[b.t] ? VAL[st.b[b.t].toLowerCase()] * 10 - VAL[st.b[b.f].toLowerCase()] : 0) + (b.promo ? 800 : 0)
                                                           - ((st.b[a.t] ? VAL[st.b[a.t].toLowerCase()] * 10 - VAL[st.b[a.f].toLowerCase()] : 0) + (a.promo ? 800 : 0)) }) }
function quiesce(st, a, b, depth) {
    var stand = evaluate(st); if (stand >= b) return b; if (stand > a) a = stand
    if (depth <= 0) return a
    var ms = order(st, legal(st, true))
    for (var i = 0; i < ms.length; i++) { var v = -quiesce(make(st, ms[i]), -b, -a, depth - 1); if (v >= b) return b; if (v > a) a = v }
    return a
}
function negamax(st, depth, a, b, ply) {
    if ((++nodes & 255) === 0 && Date.now() > deadline) timedOut = true
    if (timedOut) return 0
    var ms = legal(st, false)
    if (ms.length === 0) return inCheck(st) ? -100000 + ply : 0
    if (depth <= 0) return quiesce(st, a, b, 4)
    order(st, ms)
    for (var i = 0; i < ms.length; i++) { var v = -negamax(make(st, ms[i]), depth - 1, -b, -a, ply + 1); if (v >= b) return b; if (v > a) a = v }
    return a
}
function bestMove(st, maxDepth, ms_) {                  // iterative deepening within ms_ milliseconds
    deadline = Date.now() + ms_; timedOut = false; nodes = 0
    var root = order(st, legal(st, false)), best = root[0]
    for (var d = 1; d <= maxDepth; d++) {
        var a = -1e9, cand = null
        for (var i = 0; i < root.length; i++) {
            var v = -negamax(make(st, root[i]), d - 1, -1e9, -a, 1) + Math.random() * 3   // a little variety
            if (timedOut) break
            if (v > a) { a = v; cand = root[i] }
        }
        if (timedOut) break
        if (cand) { best = cand; root.splice(root.indexOf(cand), 1); root.unshift(cand) }
    }
    return best
}
function status(st) {
    var ms = legal(st, false)
    if (ms.length) return inCheck(st) ? "check" : ""
    return inCheck(st) ? "mate" : "stalemate"
}

// Cell shown at display index d (0 = top-left) for the board square; flip = black at the bottom.
function viewIndex(d, flip) { return flip ? 63 - d : d }


// ---- Hint: why a move is good, in a few words (the move itself comes from Stockfish or bestMove) ----
var PIECE_NAME = { p: "pawn", n: "knight", b: "bishop", r: "rook", q: "queen", k: "king" }
function whyMove(st, m) {
    var after = make(st, m), s = status(after), cap = st.b[m.t], piece = st.b[m.f].toLowerCase()
    if (s === "mate") return "Checkmate"
    if (m.promo) return "Promotes the pawn"
    if (piece === "k" && Math.abs(m.t - m.f) === 2) return "Castles to protect your king"
    if (cap) return "Takes the " + PIECE_NAME[cap.toLowerCase()] + (s === "check" ? " and gives check" : "")
    if (m.ep) return "Takes the pawn en passant"
    if (s === "check") return "Gives check"
    return "The engine's best move"
}
if (typeof module !== "undefined") module.exports = { start: start, legal: legal, make: make, status: status, viewIndex: viewIndex, white: white, bestMove: bestMove, whyMove: whyMove }
