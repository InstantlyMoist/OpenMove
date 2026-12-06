.pragma library
// Gin Rummy logic. Card = {r: 1..13, s: 0..3, id: unique}
function val(c) { return c.r > 10 ? 10 : c.r }
function mk(r, s) { return { r: r, s: s, id: s * 13 + r - 1 } }
function fullDeck() {
    var d = []
    for (var s = 0; s < 4; s++) for (var r = 1; r <= 13; r++) d.push(mk(r, s))
    for (var i = d.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = d[i]; d[i] = d[j]; d[j] = t }
    return d
}
// all candidate melds as arrays of indices into hand
function candidates(h) {
    var out = [], r, s, i
    for (r = 1; r <= 13; r++) {
        var ix = []
        for (i = 0; i < h.length; i++) if (h[i].r === r) ix.push(i)
        if (ix.length >= 3) {
            if (ix.length === 3) out.push(ix)
            else { out.push(ix); for (var k = 0; k < 4; k++) out.push(ix.filter(function(_, q) { return q !== k })) }
        }
    }
    for (s = 0; s < 4; s++) {
        var by = {}
        for (i = 0; i < h.length; i++) if (h[i].s === s) by[h[i].r] = i
        for (var a = 1; a <= 11; a++) {
            if (by[a] === undefined) continue
            var run = [by[a]]
            for (var b = a + 1; b <= 13 && by[b] !== undefined; b++) {
                run.push(by[b])
                if (run.length >= 3) out.push(run.slice())
            }
        }
    }
    return out
}
// minimal deadwood arrangement: {dw, melds: [[idx..]], dead: [idx..]}
function best(h) {
    var cand = candidates(h), n = h.length, bestDw = 1e9, bestM = [], cur = []
    var used = []
    for (var z = 0; z < n; z++) used.push(false)
    function rec(i, dw) {
        if (dw >= bestDw) return
        while (i < n && used[i]) i++
        if (i >= n) { bestDw = dw; bestM = cur.slice(); return }
        for (var c = 0; c < cand.length; c++) {
            var m = cand[c]
            if (m.indexOf(i) < 0) continue
            var ok = true
            for (var q = 0; q < m.length; q++) if (used[m[q]]) { ok = false; break }
            if (!ok) continue
            for (q = 0; q < m.length; q++) used[m[q]] = true
            cur.push(m)
            rec(i + 1, dw)
            cur.pop()
            for (q = 0; q < m.length; q++) used[m[q]] = false
        }
        used[i] = true
        rec(i + 1, dw + val(h[i]))
        used[i] = false
    }
    rec(0, 0)
    var inM = {}
    bestM.forEach(function(m) { m.forEach(function(x) { inM[x] = true }) })
    var dead = []
    for (var k = 0; k < n; k++) if (!inM[k]) dead.push(k)
    return { dw: bestDw, melds: bestM, dead: dead }
}
function deadwood(h) { return best(h).dw }
// hand arranged for display: melds (sorted) then deadwood; groups gives meld number per card (-1 dead)
function arrange(h) {
    var b = best(h), cards = [], group = []
    var melds = b.melds.map(function(m) { return m.slice().sort(function(x, y) { return h[x].r - h[y].r }) })
    melds.sort(function(x, y) { return h[x[0]].s - h[y[0]].s || h[x[0]].r - h[y[0]].r })
    melds.forEach(function(m, gi) { m.forEach(function(i) { cards.push(h[i]); group.push(gi) }) })
    b.dead.slice().sort(function(x, y) { return h[x].r - h[y].r || h[x].s - h[y].s }).forEach(function(i) { cards.push(h[i]); group.push(-1) })
    return { cards: cards, group: group, dw: b.dw }
}
function isSet(m) { return m.every(function(c) { return c.r === m[0].r }) }
// lay off cards onto knocker's melds (arrays of cards); returns {dw, laid:[cards], dead:[cards]}
function layoff(melds, dead) {
    var ms = melds.map(function(m) { return m.slice() })
    var rest = dead.slice(), laid = [], moved = true
    while (moved) {
        moved = false
        for (var i = 0; i < rest.length; i++) {
            var c = rest[i], placed = false
            for (var k = 0; k < ms.length && !placed; k++) {
                var m = ms[k]
                if (isSet(m)) { if (m.length < 4 && m[0].r === c.r) placed = true }
                else if (m[0].s === c.s) {
                    var lo = Math.min.apply(null, m.map(function(x) { return x.r })), hi = Math.max.apply(null, m.map(function(x) { return x.r }))
                    if (c.r === lo - 1 || c.r === hi + 1) placed = true
                }
                if (placed) m.push(c)
            }
            if (placed) { laid.push(c); rest.splice(i, 1); moved = true; break }
        }
    }
    return { dw: rest.reduce(function(a, c) { return a + val(c) }, 0), laid: laid, dead: rest }
}
// resolve a knock/gin. knockerHand = 10 cards, oppHand = 10 cards. returns {kind, winner:'k'|'o', pts, kdw, odw, ...}
function showdown(knockerHand, oppHand) {
    var kb = best(knockerHand), ob = best(oppHand)
    var kmelds = kb.melds.map(function(m) { return m.map(function(i) { return knockerHand[i] }) })
    if (kb.dw === 0) return { kind: "gin", winner: "k", pts: 20 + ob.dw, kdw: 0, odw: ob.dw, laid: [] }
    var odead = ob.dead.map(function(i) { return oppHand[i] })
    var l = layoff(kmelds, odead)
    if (l.dw <= kb.dw) return { kind: "undercut", winner: "o", pts: 25 + kb.dw - l.dw, kdw: kb.dw, odw: l.dw, laid: l.laid }
    return { kind: "knock", winner: "k", pts: l.dw - kb.dw, kdw: kb.dw, odw: l.dw, laid: l.laid }
}
// ---- bot ----
function connect(h, c) {                    // how related a card is to the rest of the hand
    var n = 0
    for (var i = 0; i < h.length; i++) {
        var o = h[i]; if (o.id === c.id) continue
        if (o.r === c.r) n += 2
        else if (o.s === c.s && Math.abs(o.r - c.r) === 1) n += 2
        else if (o.s === c.s && Math.abs(o.r - c.r) === 2) n += 1
    }
    return n
}
// best discard from 11-card hand; avoid card with id `not`. returns {i, dw}
function pickDiscard(h, not) {
    var bi = -1, bdw = 1e9, bsc = 1e9
    for (var i = 0; i < h.length; i++) {
        if (h[i].id === not) continue
        var rest = h.filter(function(_, q) { return q !== i })
        var dw = deadwood(rest)
        var sc = connect(rest.concat([h[i]]), h[i]) * 3 - val(h[i])
        if (dw < bdw || (dw === bdw && sc < bsc)) { bdw = dw; bsc = sc; bi = i }
    }
    return { i: bi, dw: bdw }
}
// should bot take the upcard?
function wantsUpcard(h, up) {
    var cur = deadwood(h)
    var h2 = h.concat([up])
    var pd = pickDiscard(h2, up.id)
    if (pd.dw <= cur - 4) return true
    var b = best(h2), inMeld = false
    b.melds.forEach(function(m) { m.forEach(function(i) { if (h2[i].id === up.id) inMeld = true }) })
    return inMeld && pd.dw <= cur
}
function wantsKnock(dw, stockLeft) {
    if (dw === 0) return true
    if (dw > 10) return false
    if (dw <= 4) return true
    if (stockLeft <= 14) return true
    return dw <= 7 && Math.random() < 0.5
}
