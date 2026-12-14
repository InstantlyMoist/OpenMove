.pragma library
// Backgammon, Plakoto and Fevga rules. pts[24]: + white (you), − black (tablet); the count is the checkers a side controls on a point.
// White always travels 23→0 and bears off below 0. Black travels 0→23 and bears off above 23, except in Fevga where black
// travels the same way round as white, from point 11 down to 0, then 23 down to 12 (so both go anticlockwise).
// Variants (s.v): 0 backgammon, 1 plakoto, 2 fevga. Plakoto: pin[i] is the sign of the one checker pinned under the controlling
// checkers of point i (a pinned checker is not in pts and cannot move). bar/off are [white, black]; the bar is only used in backgammon.
// Moves {f, t, d}: f 24 (white) or -1 (black) = from the bar; t -1 (white) or 24 (black) = bear off.
function start(v) {
    v = v || 0
    var p = [], z = []
    for (var i = 0; i < 24; i++) { p.push(0); z.push(0) }
    if (v === 0) { p[23] = 2; p[12] = 5; p[7] = 3; p[5] = 5; p[0] = -2; p[11] = -5; p[16] = -3; p[18] = -5 }
    else { p[23] = 15; p[v === 1 ? 0 : 11] = -15 }
    return { v: v, pts: p, pin: z, bar: [0, 0], off: [0, 0] }
}
function clone(s) { return { v: s.v || 0, pts: s.pts.slice(), pin: s.pin.slice(), bar: s.bar.slice(), off: s.off.slice() } }
function startPt(v, w) { return w ? 23 : v === 2 ? 11 : 0 }       // the point all of a side's checkers start on (Plakoto, Fevga)
// k = how far along its own route a point is for a side: 0 where it starts … 23 the last point before bearing off
function kOf(v, w, i) { return w ? 23 - i : v === 2 ? (35 - i) % 24 : i }
function idxOf(v, w, k) { return w ? 23 - k : v === 2 ? (35 - k) % 24 : k }
function mineAt(s, sign, i) { return s.pts[i] * sign > 0 ? s.pts[i] * sign : 0 }
function allHome(s, w) {
    var sign = w ? 1 : -1, v = s.v || 0
    if (s.bar[w ? 0 : 1]) return false
    for (var i = 0; i < 24; i++) if ((s.pts[i] * sign > 0 || s.pin[i] === sign) && kOf(v, w, i) < 18) return false
    return true
}
// Fevga: six of your points in a row may only be made when an opposing checker is already past them
function primeBlocked(s, w, f, t) {
    var sign = w ? 1 : -1, v = 2, wi = w ? 0 : 1
    function own(j) { return j === t || s.pts[j] * sign - (j === f ? 1 : 0) > 0 }
    for (var a = t - 5; a <= t; a++) {
        var all = true, lo = 99, hi = -1
        for (var m = 0; m < 6; m++) {
            var j = (a + m + 24) % 24
            if (!own(j)) { all = false; break }
            var k = kOf(v, !w, j); if (k < lo) lo = k; if (k > hi) hi = k
        }
        if (!all) continue
        if (s.off[1 - wi] > 0) continue
        if (hi - lo !== 5) continue            // the window crosses the opponent's route seam: not a block on that route
        { var ahead = false; for (var i = 0; i < 24; i++) if (s.pts[i] * -sign > 0 && kOf(v, !w, i) > hi) ahead = true; if (ahead) continue }
        return true
    }
    return false
}
function single(s, w, d) {                 // all legal single moves with die d
    var out = [], sign = w ? 1 : -1, wi = w ? 0 : 1, v = s.v || 0, i
    function open(t) {
        var x = s.pts[t] * sign
        if (x >= 0) return true
        return v === 0 ? x >= -1 : v === 1 ? x === -1 && !s.pin[t] : false
    }
    if (s.bar[wi]) { var tb = idxOf(0, w, d - 1); if (open(tb)) out.push({ f: w ? 24 : -1, t: tb, d: d }); return out }
    var home = allHome(s, w), minK = 99, maxK = -1, atStart = 0, sp = startPt(v, w)
    for (i = 0; i < 24; i++) {
        var mine = s.pts[i] * sign > 0, pinned = s.pin[i] === sign
        if (!mine && !pinned) continue
        var k0 = kOf(v, w, i); if (k0 < minK) minK = k0; if (k0 > maxK) maxK = k0
        if (i === sp) atStart += mineAt(s, sign, i) + (pinned ? 1 : 0)
    }
    for (var f = 0; f < 24; f++) {
        if (s.pts[f] * sign <= 0) continue
        var k = kOf(v, w, f), nk = k + d
        // Fevga: nothing else leaves the start point until the first checker is past the opponent's starting point
        if (v === 2 && f === sp && s.off[wi] === 0 && atStart < 15 && maxK <= kOf(2, w, startPt(2, !w))) continue
        if (nk <= 23) {
            var to = idxOf(v, w, nk)
            if (open(to) && !(v === 2 && s.pts[to] === 0 && primeBlocked(s, w, f, to))) out.push({ f: f, t: to, d: d })
            continue
        }
        if (!home) continue
        if (nk === 24 || minK === k) out.push({ f: f, t: w ? -1 : 24, d: d })
    }
    return out
}
function apply(s, w, m) {
    var n = clone(s), sign = w ? 1 : -1, v = n.v
    if (m.f === 24 || m.f === -1) n.bar[w ? 0 : 1]--
    else { n.pts[m.f] -= sign; if (n.pts[m.f] === 0 && n.pin[m.f]) { n.pts[m.f] = n.pin[m.f]; n.pin[m.f] = 0 } }      // a pinned checker is freed
    if (m.t === -1 || m.t === 24) { n.off[w ? 0 : 1]++; return n }
    if (n.pts[m.t] === -sign) {
        if (v === 1) { n.pin[m.t] = -sign; n.pts[m.t] = 0 } else { n.pts[m.t] = 0; n.bar[w ? 1 : 0]++ }
    }
    n.pts[m.t] += sign
    return n
}
function key(s) { return s.pts.join() + "|" + s.pin.join() + "|" + s.bar + "|" + s.off }
// all maximal sequences; each {moves, state}. Paths reaching the same position are explored once per first move
// (every legal first move stays listed), and equal results for the same first move are kept once.
function sequences(s, w, dice) {
    var res = [], best = 0, seen, got
    function rec(st, left, moves) {
        var tried = false, dup = {}
        for (var i = 0; i < left.length; i++) {
            if (dup[left[i]]) continue; dup[left[i]] = 1
            var ms = single(st, w, left[i])
            for (var k = 0; k < ms.length; k++) {
                tried = true
                var ns = apply(st, w, ms[k]), rest = left.slice(0, i).concat(left.slice(i + 1)), kk = key(ns) + "#" + rest.length
                if (seen[kk]) continue
                seen[kk] = 1
                rec(ns, rest, moves.concat([ms[k]]))
            }
        }
        if (!tried) {
            if (moves.length > best) { best = moves.length; res = []; got = {} }
            if (moves.length === best) {
                var gk = moves[0] ? moves[0].f + "," + moves[0].t + "," + moves[0].d + "#" + key(st) : key(st)
                if (!got[gk]) { got[gk] = 1; res.push({ moves: moves, state: st }) }
            }
        }
    }
    got = {}
    var firstSeen = {}
    for (var i = 0; i < dice.length; i++) {
        if (firstSeen[dice[i]]) continue; firstSeen[dice[i]] = 1
        var ms = single(s, w, dice[i])
        for (var k = 0; k < ms.length; k++) {
            seen = {}
            rec(apply(s, w, ms[k]), dice.slice(0, i).concat(dice.slice(i + 1)), [ms[k]])
        }
    }
    if (!res.length) res = [{ moves: [], state: s }]
    if (best === 1 && dice.length === 2 && dice[0] !== dice[1]) {      // must use the larger die if only one can be used
        var big = Math.max(dice[0], dice[1]), withBig = res.filter(function(r) { return r.moves[0].d === big })
        if (withBig.length) res = withBig
    }
    return res
}
function pips(s, w) {
    var t = 0, sign = w ? 1 : -1, v = s.v || 0
    for (var i = 0; i < 24; i++) t += (Math.max(0, s.pts[i] * sign) + (s.pin[i] === sign ? 1 : 0)) * (24 - kOf(v, w, i))
    return t + s.bar[w ? 0 : 1] * 25
}
// the side that has a checker pinned on its own starting point has lost (Plakoto's "mother")
function mother(s) { return (s.v || 0) === 1 ? (s.pin[23] === 1 ? 2 : s.pin[0] === -1 ? 1 : 0) : 0 }
function winner(s) { return s.off[0] === 15 ? 1 : s.off[1] === 15 ? 2 : mother(s) }
// points the winner scores: backgammon 1; plakoto and fevga 2 for a pinned mother or when the loser has borne nothing off
function points(s, win) { return (s.v || 0) === 0 ? 1 : mother(s) || s.off[win === 1 ? 1 : 0] === 0 ? 2 : 1 }

// How good a position is for black (higher is better for black).
function evalBlack(s) {
    var v = s.v || 0, r = (pips(s, true) - pips(s, false)) + s.off[1] * 8, i, j
    if (v === 0) {
        r += s.bar[0] * 12
        for (i = 0; i < 24; i++) {
            if (s.pts[i] <= -2) r += i >= 18 ? 6 : 3
            if (s.pts[i] === -1) { var danger = 0; for (j = i + 1; j < 24 && j <= i + 11; j++) if (s.pts[j] > 0) danger++; if (s.bar[0]) danger++; r -= danger ? 4 + danger * 1.5 : 0 }
        }
    } else if (v === 1) {
        var m = mother(s); if (m) return m === 2 ? 1000 : -1000
        for (i = 0; i < 24; i++) {
            if (s.pin[i] === 1) r += 16; if (s.pin[i] === -1) r -= 16
            if (s.pts[i] === -1 && !s.pin[i]) { var dg = 0; for (j = i + 1; j < 24 && j <= i + 11; j++) if (s.pts[j] > 0) dg++; r -= dg * 1.5 }
            if (s.pts[i] === 1 && !s.pin[i]) { var ch = 0; for (j = i - 1; j >= 0 && j >= i - 11; j--) if (s.pts[j] < 0) ch++; r += ch * 1.5 }
            if (s.pts[i] <= -2) r += 2
        }
    } else {
        // a die a side cannot play at all is wasted; spread-out points (not the start point) keep moves open and hold enemy checkers up;
        // points in the last quarter are worth more; a point six steps or less in front of enemy checkers blocks them
        for (var d = 1; d <= 6; d++) { if (!single(s, true, d).length) r += 4; if (!single(s, false, d).length) r -= 4 }
        for (i = 0; i < 24; i++) {
            if (!s.pts[i]) continue
            var side = s.pts[i] < 0, kk = kOf(2, side, i), blk = 0, bonus = (i === startPt(2, !side) ? 0 : 4) + (kOf(2, !side, i) >= 18 ? 6 : 0)
            for (var e = 1; e <= 6; e++) if (kk - e >= 0 && s.pts[idxOf(2, side, kk - e)] * (side ? 1 : -1) > 0) blk += 7 - e
            r += side ? blk * 0.8 + bonus : -blk * 0.8 - bonus
        }
    }
    return r
}
// Picking black's turn is sliced so the screen never freezes: newSearch, then stepSearch(se, ms) on a Timer until it returns true;
// the chosen moves are se.moves. level: "easy" (picks loosely), "normal", "hard" (looks at the best replies to each of the best few turns).
function newSearch(s, dice, level) {
    var seqs = sequences(s, false, dice)
    return { seqs: seqs, level: level, stage: 0, i: 0, sc: [], top: [], ti: 0, ri: 0, sum: [], moves: [] }
}
function stepSearch(se, ms) {
    var end = Date.now() + ms, n = se.seqs.length, noise = se.level === "easy" ? 40 : se.level === "hard" ? 0 : 0.5
    while (Date.now() < end) {
        if (se.stage === 0) {
            if (se.i < n) { se.sc.push(evalBlack(se.seqs[se.i].state) + Math.random() * noise); se.i++; continue }
            var order = se.sc.map(function(x, i) { return i }).sort(function(a, b) { return se.sc[b] - se.sc[a] })
            if (se.level !== "hard" || n < 2) { se.moves = se.seqs[order[0]].moves; se.stage = 2; return true }
            se.top = order.slice(0, 5); se.sum = se.top.map(function() { return 0 }); se.stage = 1
        } else {
            var a = 1 + Math.floor(se.ri / 6), b = 1 + se.ri % 6
            if (b >= a) {      // each non-double roll twice (a>b would repeat it): weight 2, doubles 1
                var st = se.seqs[se.top[se.ti]].state, rep = sequences(st, true, a === b ? [a, a, a, a] : [a, b]), low = 1e9
                rep.forEach(function(q) { var e = evalBlack(q.state); if (e < low) low = e })
                se.sum[se.ti] += low * (a === b ? 1 : 2)
            }
            if (++se.ti >= se.top.length) { se.ti = 0; se.ri++ }
            if (se.ri >= 36) {
                var bi = 0; for (var q = 1; q < se.sum.length; q++) if (se.sum[q] > se.sum[bi]) bi = q
                se.moves = se.seqs[se.top[bi]].moves; se.stage = 2; return true
            }
        }
    }
    return false
}
function bestFor(s, dice, level) { var se = newSearch(s, dice, level || "normal"); while (!stepSearch(se, 1000)) { } return se.moves }

// ---- Hint for white (you): the first move of the best full turn among seqs (= sequences(s, true, diceLeft)). { m: {f, t, d}, why } ----
function hint(s, seqs) {
    var best = null, bv = 1e9
    seqs.forEach(function(q) { if (!q.moves.length) return; var v = evalBlack(q.state); if (v < bv) { bv = v; best = q } })
    if (!best) return null
    var m = best.moves[0], after = apply(s, true, m), why, v = s.v || 0
    if (v === 0 && after.bar[1] > s.bar[1]) why = "Hits a tablet checker and sends it to the bar"     // t: "Hits a tablet checker and sends it to the bar"
    else if (v === 1 && m.t >= 0 && after.pin[m.t] === -1 && s.pin[m.t] !== -1) why = "Pins a tablet checker"     // t: "Pins a tablet checker"
    else if (m.t === -1) why = "Bears a checker off"     // t: "Bears a checker off"
    else if (s.bar[0]) why = "Brings your checker back in from the bar"     // t: "Brings your checker back in from the bar"
    else if (v !== 2 && after.pts[m.t] >= 2 && s.pts[m.t] === 1) why = "Makes a safe point"     // t: "Makes a safe point"
    else if (v === 2 && m.f === 23) why = "Brings a new checker off your starting point"     // t: "Brings a new checker off your starting point"
    else why = "Part of the best full turn"     // t: "Part of the best full turn"
    return { m: m, why: why }
}
// A saved game position is usable: variant, 24 points, 15 checkers a side
function valid(s) {
    function ints(a, n) { return Array.isArray(a) && a.length === n && a.every(function(x) { return typeof x === "number" && Math.floor(x) === x }) }
    if (!s || !(s.v === undefined || s.v === 0 || s.v === 1 || s.v === 2) || !ints(s.pts, 24) || !ints(s.bar, 2) || !ints(s.off, 2)) return false
    if (s.pin !== undefined && !ints(s.pin, 24)) return false
    var c = [s.bar[0] + s.off[0], s.bar[1] + s.off[1]]
    for (var i = 0; i < 24; i++) {
        if (s.pts[i] > 0) c[0] += s.pts[i]; else c[1] -= s.pts[i]
        if (s.pin && s.pin[i] === 1) c[0]++; else if (s.pin && s.pin[i] === -1) c[1]++; else if (s.pin && s.pin[i]) return false
    }
    return c[0] === 15 && c[1] === 15
}
// A saved position of an older version has no variant or pins
function normalize(s) { s.v = s.v || 0; if (!s.pin) { s.pin = []; for (var i = 0; i < 24; i++) s.pin.push(0) } return s }
if (typeof module !== "undefined") module.exports = { start: start, sequences: sequences, apply: apply, hint: hint, winner: winner, points: points, pips: pips, mother: mother,
                                                      newSearch: newSearch, stepSearch: stepSearch, bestFor: bestFor, evalBlack: evalBlack, valid: valid, normalize: normalize, startPt: startPt, kOf: kOf }
