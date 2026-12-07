.pragma library
// Hints for the single-pile card games (Pyramid, Golf, TriPeaks, Accordion). Pure: no Qt, no root. Cards are {r, s}.
// Each hint returns { text, ... } and always has a text; the other fields say what to mark on the board:
//   Pyramid:   { marks: [{src:"p", i} | {src:"w"}], draw: bool }       (draw: use the stock / waste instead)
//   Golf:      { col }  or { draw: true }
//   TriPeaks:  { idx }  or { draw: true }
//   Accordion: { from, to }  or { deal: true }
// With no useful step the result has no marks and text starts with "No hint". Searches are capped (fast).
var RANKS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"], SUITS = ["♠", "♥", "♦", "♣"]
function nm(c) { return RANKS[c.r - 1] + SUITS[c.s] }
function none(why) { return { text: "No hint: " + why } }

// ------------------------------------------------------------------------------------------------ Pyramid
function pyRow(i) { var r = 0, n = 0; while (n + r + 1 <= i) { n += r + 1; r++ } return r }
function pyFree(pyr, i) {
    if (!pyr[i]) return false
    var r = pyRow(i)
    if (r === 6) return true
    var a = i + r + 1
    return !pyr[a] && !pyr[a + 1]
}
function pyFreedBy(pyr, idx) {              // how many cards become free when the cards at idx (array) are removed
    var p = pyr.slice(), before = 0, after = 0, i
    for (i = 0; i < p.length; i++) if (pyFree(p, i)) before++
    for (i = 0; i < idx.length; i++) p[idx[i]] = null
    for (i = 0; i < p.length; i++) if (pyFree(p, i)) after++
    return after - (before - idx.length)
}
function pyramid(pyr, stock, waste, passes) {
    var f = [], i, a, b, best = null, bs = -1
    for (i = 0; i < pyr.length; i++) if (pyFree(pyr, i)) f.push(i)
    function consider(score, marks, text) { if (score > bs) { bs = score; best = { marks: marks, text: text } } }
    var wt = waste.length ? waste[waste.length - 1] : null
    for (a = 0; a < f.length; a++) {
        var ca = pyr[f[a]]
        if (ca.r === 13) consider(5 + 10 * pyFreedBy(pyr, [f[a]]), [{ src: "p", i: f[a] }], "Remove the " + nm(ca) + ": a King goes alone")
        if (wt && ca.r + wt.r === 13) consider(10 * pyFreedBy(pyr, [f[a]]) + 1, [{ src: "p", i: f[a] }, { src: "w" }], "Pair the " + nm(ca) + " with the " + nm(wt) + " on the waste: they make 13")
        for (b = a + 1; b < f.length; b++) {
            var cb = pyr[f[b]]
            if (ca.r + cb.r === 13) consider(10 * pyFreedBy(pyr, [f[a], f[b]]) + 2, [{ src: "p", i: f[a] }, { src: "p", i: f[b] }], "Pair the " + nm(ca) + " with the " + nm(cb) + ": they make 13")
        }
    }
    if (wt && wt.r === 13) consider(5, [{ src: "w" }], "Remove the " + nm(wt) + " on the waste: a King goes alone")
    if (best) return best
    if (stock.length) return { draw: true, text: "Draw from the stock: nothing pairs up yet" }
    if (passes < 2 && waste.length) return { draw: true, text: "Turn the waste over again for another pass" }
    return none("no pair adds up to 13. Start again.")
}

// ------------------------------------------------------------------------------------------------ Golf
function golf(cols, stock, waste) {
    var wt = waste.length ? waste[waste.length - 1] : null, nodes = 0, memo = {}
    function adj(a, b) { return Math.abs(a - b) === 1 }
    function run(h, rank) {                 // most cards that can still be played from here without drawing
        var key = h.join(",") + "/" + rank
        if (memo[key] !== undefined) return memo[key]
        if (++nodes > 20000) return 0
        var b = 0
        for (var i = 0; i < 7; i++) if (h[i] > 0) {
            var r = cols[i][h[i] - 1].r
            if (adj(r, rank)) { h[i]--; var v = 1 + run(h, r); h[i]++; if (v > b) b = v }
        }
        memo[key] = b
        return b
    }
    var h = cols.map(function(c) { return c.length }), best = -1, bi = -1
    if (wt) for (var i = 0; i < cols.length; i++) if (h[i] > 0 && adj(cols[i][h[i] - 1].r, wt.r)) {
        var r = cols[i][h[i] - 1].r
        h[i]--; var v = 1 + run(h, r); h[i]++
        if (v > best) { best = v; bi = i }
    }
    if (bi >= 0) {
        var c = cols[bi][cols[bi].length - 1]
        return { col: bi, text: "Play the " + nm(c) + " on the " + nm(wt) + (best > 1 ? ": it starts a run of " + best : "") }
    }
    if (stock.length) return { draw: true, text: "Draw from the stock: no column card fits" }
    return none("no column card fits the waste")
}

// ------------------------------------------------------------------------------------------------ TriPeaks
function tripeaks(tab, geo, stock, waste) {
    var wt = waste.length ? waste[waste.length - 1] : null, nodes = 0, memo = {}
    function adjacent(a, b) { var d = Math.abs(a - b); return d === 1 || d === 12 }
    function avail(mask, i) {
        if (!tab[i] || (mask >> i) & 1) return false
        var cv = geo[i].covers
        for (var k = 0; k < cv.length; k++) if (tab[cv[k]] && !((mask >> cv[k]) & 1)) return false
        return true
    }
    function run(mask, rank) {
        var key = mask * 16 + rank
        if (memo[key] !== undefined) return memo[key]
        if (++nodes > 30000) return 0
        var b = 0
        for (var i = 0; i < tab.length; i++) if (avail(mask, i) && adjacent(tab[i].r, rank)) {
            var v = 1 + run(mask | (1 << i), tab[i].r)
            if (v > b) b = v
        }
        memo[key] = b
        return b
    }
    var best = -1, bi = -1, bu = -1
    if (wt) for (var i = 0; i < tab.length; i++) if (avail(0, i) && adjacent(tab[i].r, wt.r)) {
        var v = 1 + run(1 << i, tab[i].r), u = 0
        for (var k = 0; k < tab.length; k++) if (k !== i && !avail(0, k) && avail(1 << i, k)) u++     // cards this uncovers
        if (v > best || (v === best && u > bu)) { best = v; bi = i; bu = u }
    }
    if (bi >= 0) {
        var c = tab[bi]
        return { idx: bi, text: "Play the " + nm(c) + " on the " + nm(wt) + (best > 1 ? ": it keeps a run of " + best + " going" : bu > 0 ? ": it uncovers " + bu + (bu > 1 ? " cards" : " card") : "") }
    }
    if (stock.length) return { draw: true, text: "Draw from the stock: no board card fits" }
    return none("no board card fits the waste")
}

// ------------------------------------------------------------------------------------------------ Accordion
function accordion(piles, dealt) {
    var n = piles.length, nodes = 0, memo = {}
    function key(c) { return c.r - 1 + c.s * 13 }
    function same(a, b) { return a % 13 === b % 13 || Math.floor(a / 13) === Math.floor(b / 13) }
    var tops = piles.map(function(p) { return key(p[p.length - 1]) })
    function moves(t) {
        var out = []
        for (var i = 1; i < t.length; i++) {
            if (i >= 3 && same(t[i], t[i - 3])) out.push([i, i - 3])
            if (same(t[i], t[i - 1])) out.push([i, i - 1])
        }
        return out
    }
    function apply(t, m) { var u = t.slice(); u[m[1]] = u[m[0]]; u.splice(m[0], 1); return u }
    function fewest(t) {                    // fewest piles reachable without dealing more
        var k = t.join(",")
        if (memo[k] !== undefined) return memo[k]
        if (++nodes > 20000) return t.length
        var b = t.length, ms = moves(t)
        for (var q = 0; q < ms.length; q++) { var v = fewest(apply(t, ms[q])); if (v < b) b = v }
        memo[k] = b
        return b
    }
    var ms = moves(tops), best = null, bv = 1e9
    for (var q = 0; q < ms.length; q++) {
        var v = fewest(apply(tops, ms[q]))
        if (v < bv) { bv = v; best = ms[q] }
    }
    if (best) {
        var a = piles[best[0]][piles[best[0]].length - 1], b = piles[best[1]][piles[best[1]].length - 1]
        return { from: best[0], to: best[1], text: "Move the " + nm(a) + " onto the " + nm(b) + ": same " + (a.r === b.r ? "rank" : "suit") }
    }
    if (dealt < 52) return { deal: true, text: "Deal the next card: no pile can move yet" }
    return none("no pile can move. Start again.")
}

if (typeof module !== "undefined") module.exports = { pyramid: pyramid, golf: golf, tripeaks: tripeaks, accordion: accordion, nm: nm }
