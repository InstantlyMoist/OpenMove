.pragma library
// Hint logic for the dice games: Liar's Dice, Yacht, Farkle, Pig. Pure: no Qt, no root.
// Every hint carries `reason`, one plain-English sentence for the game's hint line.
// Liar's Dice needs the game's own library (LL = LiarsLib.js), which the caller passes in.

// ---------------------------------------------------------------- Liar's Dice
function faceName(f) { return ["", "ones", "twos", "threes", "fours", "fives", "sixes"][f] }
function pct(p) { return Math.round(p * 100) + "%" }
// bid: {q, f} or null when you open; mine: your dice; total: dice in play. Returns {act: "bid"|"liar", q, f, p, reason}
function liars(LL, bid, mine, total) {
    var d = LL.decide(bid, mine, total, 0.5)
    if (d.act === "liar") {
        var pc = LL.pTrue(bid.q, bid.f, mine, total)
        return { act: "liar", p: pc, reason: "Call Liar: " + bid.q + " " + faceName(bid.f) + " is true only about " + pct(pc) + " of the time given the dice you can see." }
    }
    var p = LL.pTrue(d.q, d.f, mine, total), have = LL.countFace(mine, d.f), unseen = total - mine.length
    if (!bid) return { act: "bid", q: d.q, f: d.f, p: p, reason: "Open with " + d.q + " " + faceName(d.f) + ": you hold " + have + " and the other " + unseen + " dice should add about " + Math.round(unseen / 6) + ", so it is about " + pct(p) + " likely." }
    var pb = LL.pTrue(bid.q, bid.f, mine, total)
    return { act: "bid", q: d.q, f: d.f, p: p, reason: "Bid " + d.q + " " + faceName(d.f) + ": about " + pct(p) + " likely with the dice you hold. The current bid of " + bid.q + " " + faceName(bid.f) + " is only about " + pct(pb) + "." }
}

// ---------------------------------------------------------------- Yacht
var YCATS = ["Ones", "Twos", "Threes", "Fours", "Fives", "Sixes", "Three of a kind", "Four of a kind", "Full house", "Small straight", "Large straight", "Yacht", "Chance"]
// what each category is usually worth when you fill it well (Yahtzee optimal-play averages), so a score is judged against it
var YPAR = [2.1, 5.3, 8.6, 12.2, 15.7, 19.2, 21.7, 13.1, 22.6, 29.5, 32.7, 16.9, 22.0]
// c[1..6] = how many dice show each face. Fills out[0..12] with the score of every category (same scoring as Yacht.qml)
function yvalues(c, out) {
    var sum = 0, mx = 0, f, t = false, w = false
    for (f = 1; f <= 6; f++) {
        var n = c[f]
        sum += f * n
        if (n > mx) mx = n
        if (n === 3) t = true
        else if (n === 2) w = true
        out[f - 1] = n * f
    }
    out[6] = mx >= 3 ? sum : 0
    out[7] = mx >= 4 ? sum : 0
    out[8] = t && w ? 25 : 0
    var a = c[1] > 0, b = c[2] > 0, d = c[3] > 0, e = c[4] > 0, g = c[5] > 0, h = c[6] > 0
    var s14 = a && b && d && e, s25 = b && d && e && g, s36 = d && e && g && h
    out[9] = s14 || s25 || s36 ? 30 : 0
    out[10] = (s14 && g) || (s25 && h) ? 40 : 0
    out[11] = mx === 5 ? 50 : 0
    out[12] = sum
    return out
}
function yvalue(i, c) { return yvalues(c, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])[i] }
var OUTS = {}
function outcomes(k) {                       // every multiset of k dice with its probability
    if (OUTS[k]) return OUTS[k]
    var res = [], fact = [1, 1, 2, 6, 24, 120], cnt = [0, 0, 0, 0, 0, 0, 0]
    function rec(f, left) {
        if (f === 6) { cnt[6] = left; var w = fact[k]; for (var x = 1; x <= 6; x++) w /= fact[cnt[x]]; res.push({ c: cnt.slice(), p: w / Math.pow(6, k) }); return }
        for (var m = 0; m <= left; m++) { cnt[f] = m; rec(f + 1, left - m) }
    }
    rec(1, k)
    OUTS[k] = res
    return res
}
function counts(dice) { var c = [0, 0, 0, 0, 0, 0, 0]; for (var i = 0; i < dice.length; i++) c[dice[i]]++; return c }
// dice: 5 values, rolls: rolls used (1..3), used: 13 booleans (category already scored).
// Returns {act: "keep", keep: [5 bools], cat, reason} or {act: "score", cat, reason}. One-roll lookahead: after the
// reroll, you score the best category, each judged as points minus the category's usual value.
function yacht(dice, rolls, used) {
    var avail = [], i, f
    for (i = 0; i < 13; i++) if (!used[i]) avail.push(i)
    if (!avail.length || rolls < 1) return null
    var now = counts(dice), nowBest = -1e9, nowCat = -1, nowVals = yvalues(now, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]), vals = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    for (i = 0; i < avail.length; i++) { var g = nowVals[avail[i]] - YPAR[avail[i]]; if (g > nowBest) { nowBest = g; nowCat = avail[i] } }
    function scoreNow() {
        var pts = nowVals[nowCat]
        return { act: "score", cat: nowCat, reason: "Score " + YCATS[nowCat] + " now: " + pts + " point" + (pts === 1 ? "" : "s") + (nowBest >= 0 ? ", above the usual " + YPAR[nowCat].toFixed(0) + " for it." : ", the cheapest place for this roll.") }
    }
    if (rolls >= 3) return scoreNow()
    var best = null, seen = {}
    for (var m = 0; m < 31; m++) {              // m = 31 (keep everything) is "score now"
        var kept = [], key
        for (i = 0; i < 5; i++) if (m & (1 << i)) kept.push(dice[i])
        key = kept.slice().sort().join("")
        if (seen[key]) continue
        seen[key] = true
        var kc = counts(kept), outs = outcomes(5 - kept.length), ev = 0, tgt = {}, o, c = [0, 0, 0, 0, 0, 0, 0]
        for (var q = 0; q < outs.length; q++) {
            o = outs[q]
            for (f = 1; f <= 6; f++) c[f] = kc[f] + o.c[f]
            var bg = -1e9, bcat = -1
            yvalues(c, vals)
            for (i = 0; i < avail.length; i++) { var gg = vals[avail[i]] - YPAR[avail[i]]; if (gg > bg) { bg = gg; bcat = avail[i] } }
            ev += o.p * bg; if (bg > 0) tgt[bcat] = (tgt[bcat] || 0) + o.p * bg
        }
        if (!best || ev > best.ev + 1e-9) {
            var top = 0, tc = -1                            // the category that most of the expected gain comes from
            for (var k in tgt) if (tgt[k] > top) { top = tgt[k]; tc = +k }
            best = { m: m, ev: ev, cat: tc, kept: kept }
        }
    }
    if (best.ev <= nowBest + 0.25) return scoreNow()
    var keep = [false, false, false, false, false], left = best.kept.slice()
    for (i = 0; i < 5; i++) { var at = left.indexOf(dice[i]); if (at >= 0) { keep[i] = true; left.splice(at, 1) } }
    var sorted = best.kept.slice().sort(function(a, b) { return b - a })
    var reason = best.kept.length === 0
        ? "Roll all five again: nothing here is worth keeping."
        : "Keep " + sorted.join(", ") + " and roll the other " + (5 - best.kept.length) + (best.cat >= 0 ? ": you are aiming for " + YCATS[best.cat] + "." : ".")
    return { act: "keep", keep: keep, cat: best.cat, reason: reason }
}

// ---------------------------------------------------------------- Farkle
// Chance that a roll of n dice scores nothing, and the average points of the best scoring pick when it does (exact, by enumeration).
var FK_PFARKLE = [1, 0.6667, 0.4444, 0.2778, 0.1574, 0.0772, 0.0231]
var FK_EADD = [0, 75, 90, 120.2, 170.3, 244.7, 390.8]
function fscore(vals) {                     // points for a set where every die must count, else 0 (same rules as Farkle.qml)
    if (!vals.length) return 0
    var c = [0, 0, 0, 0, 0, 0, 0]; vals.forEach(function(v) { c[v]++ })
    if (vals.length === 6) { if ([1, 2, 3, 4, 5, 6].every(function(v) { return c[v] === 1 })) return 1500
                             if (c.filter(function(x) { return x === 2 }).length === 3) return 750 }
    var pts = 0
    for (var v = 1; v <= 6; v++) {
        var k = c[v]
        if (k >= 3) { pts += (v === 1 ? 1000 : v * 100) * Math.pow(2, k - 3); k = 0 }
        if (v === 1) pts += k * 100; else if (v === 5) pts += k * 50; else if (k) return 0
    }
    return pts
}
// o: {vals: values of the dice you can still keep (this roll), idx: their positions among the six dice,
//     turnPts: banked-this-turn points before this roll, score: your score, goal}
// Returns {idx: positions to keep, pts, bank, reason}, or null when nothing scores.
// Rule: after keeping, roll again only if the next roll's expected gain beats the turn total you would risk.
function farkle(o) {
    var n = o.vals.length, best = null, m, i
    for (m = 1; m < (1 << n); m++) {
        var sub = [], idx = []
        for (i = 0; i < n; i++) if (m & (1 << i)) { sub.push(o.vals[i]); idx.push(o.idx[i]) }
        var pts = fscore(sub)
        if (!pts) continue
        var left = n - sub.length, T = o.turnPts + pts, win = o.score + T >= o.goal
        var next = left === 0 ? 6 : left
        var cont = (1 - FK_PFARKLE[next]) * (T + FK_EADD[next])
        var bank = win || (left !== 0 && T >= cont)
        var v = win ? 1e9 + T : Math.max(cont, left === 0 ? 0 : T)
        if (!best || v > best.v + 1e-9 || (Math.abs(v - best.v) <= 1e-9 && sub.length < best.sub.length)) best = { v: v, sub: sub, idx: idx, pts: pts, T: T, left: left, bank: bank, win: win, next: next }
    }
    if (!best) return null
    var what = best.sub.slice().sort(function(a, b) { return a - b }).join(", ")
    var reason
    if (best.win) reason = "Keep " + what + " (" + best.pts + ") and bank " + best.T + ": that takes you to " + o.goal + "."
    else if (best.left === 0) reason = "Keep all six (" + best.pts + "): hot dice. Roll all six again, only " + Math.round(FK_PFARKLE[6] * 100) + "% of those rolls farkle."
    else if (best.bank) reason = "Keep " + what + " (" + best.pts + ") and bank " + best.T + ". With " + best.left + (best.left === 1 ? " die" : " dice") + " left, " + Math.round(FK_PFARKLE[best.left] * 100) + "% of rolls farkle, and that would cost you " + best.T + "."
    else reason = "Keep " + what + " (" + best.pts + ") and roll the other " + best.left + ". Only " + Math.round(FK_PFARKLE[best.left] * 100) + "% of those rolls farkle, and you have just " + best.T + " to lose."
    return { idx: best.idx, pts: best.pts, bank: best.bank, reason: reason }
}

// ---------------------------------------------------------------- Pig
// turn: running turn total, me / bot: scores, mode 1 = one die, 2 = two dice. Returns {act: "roll"|"hold", reason}.
// One die: rolling gains 4 on average 5 times in 6 and loses the turn total 1 time in 6, so hold from 20 up.
// Two dice: 25 in 36 rolls add 8 on average, 10 in 36 lose the turn and 1 in 36 loses the whole score: hold from (200 - score) / 11.
function pig(turn, me, bot, mode, goal) {
    goal = goal || 100
    if (turn > 0 && me + turn >= goal) return { act: "hold", reason: "Hold: banking " + turn + " takes you to " + goal + " and wins the game." }
    if (turn === 0) return { act: "roll", reason: "Roll: your turn total is 0, so there is nothing to lose yet." }
    var behind = bot >= goal - 29
    var target = mode === 1 ? (behind ? 25 : 20) : Math.max(10, Math.round((200 - me) / 11)) + (behind ? 5 : 0)
    var tail = behind ? " Rook is close to 100, so take a little more risk." : ""
    if (turn >= target) return { act: "hold", reason: "Hold at " + turn + ": a roll could lose all " + turn + " to gain about " + (mode === 1 ? "3" : "6") + " on average." + tail }
    return { act: "roll", reason: "Roll: " + turn + " is under " + target + ", where the average gain of a roll is still bigger than the chance of losing the total." + tail }
}

if (typeof module !== "undefined") module.exports = { liars: liars, yacht: yacht, yvalue: yvalue, YCATS: YCATS, YPAR: YPAR, farkle: farkle, fscore: fscore, FK_PFARKLE: FK_PFARKLE, FK_EADD: FK_EADD, pig: pig, outcomes: outcomes }
