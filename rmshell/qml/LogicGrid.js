.pragma library
// Logic Grid: logic and generator (no Qt). A puzzle has K categories of N items. Category 0 is the ordered one
// (houses along a street, or years), so item i of it is "place i". Every other item belongs to exactly one place.
// An item is numbered c * N + i; sol[item] is its place. Domains are bit masks of the places an item may still take.
// The grid has a block for every pair of categories r < c; its cell (i, j) says whether item i of r and item j of c share a place.

var SAME = 0, DIFF = 1, EITHER = 2, SPLIT = 3, NEITHER = 4, LEFT = 5, BEFORE = 6, NEXT = 7
var ARITY = [2, 2, 3, 4, 3, 2, 2, 2]

// Level: K categories of N items, the fewest clues to leave when dropping unneeded ones (keep), the clue kinds to draw from (a kind listed twice is drawn twice as often),
// and whether uniqueness may need a search (Hard) or must follow by simple propagation (Easy, Medium).
var LEVELS = {
    easy:   { K: 3, N: 4, search: false, keep: 7, kinds: [SAME, DIFF, DIFF, DIFF, EITHER, EITHER, LEFT] },
    medium: { K: 4, N: 4, search: false, keep: 0, kinds: [SAME, DIFF, DIFF, EITHER, EITHER, SPLIT, NEITHER, NEITHER, LEFT, BEFORE, BEFORE, NEXT] },
    hard:   { K: 4, N: 5, search: true,  keep: 0, kinds: [SAME, DIFF, DIFF, EITHER, EITHER, SPLIT, NEITHER, NEITHER, LEFT, BEFORE, BEFORE, NEXT] }
}

// Themes: the ordered category (time = years, else places along a line) and four more categories of six items.
// order: "house" | "table" | "stall" | "seat" | "year"; names are looked up with root.t.
// t: "Houses", "Tables", "Stalls", "Seats", "Years"
// t: "Friends", "Pets", "Drinks", "Hobbies"
// t: "Anna", "Bram", "Cleo", "Dev", "Eva", "Finn"
// t: "Cat", "Dog", "Fish", "Bird", "Rabbit", "Turtle"
// t: "Tea", "Coffee", "Milk", "Juice", "Water", "Cocoa"
// t: "Chess", "Golf", "Yoga", "Baking", "Reading", "Cycling"
// t: "Travellers", "Towns", "Transport", "Souvenirs"
// t: "Ida", "Jo", "Kai", "Lena", "Max", "Nora"
// t: "Paris", "Rome", "Oslo", "Lima", "Cairo", "Seoul"
// t: "Train", "Plane", "Bus", "Boat", "Bike", "Car"
// t: "Mug", "Hat", "Magnet", "Shell", "Postcard", "Scarf"
// t: "Guests", "Orders", "Cakes", "Cup colours"
// t: "Ruth", "Sam", "Tom", "Uma", "Vic", "Wim"
// t: "Latte", "Mocha", "Soda", "Cider", "Espresso", "Chai"
// t: "Tart", "Scone", "Muffin", "Brownie", "Waffle", "Cookie"
// t: "Red", "Blue", "Green", "Yellow", "White", "Pink"
// t: "Sellers", "Goods", "Awnings", "Origins"
// t: "Ana", "Ben", "Dot", "Eli", "Flo", "Gil"
// t: "Honey", "Soap", "Cheese", "Jam", "Wax", "Bread"
// t: "Teal", "Purple", "Brown", "Black", "Grey"
// t: "Delft", "Bern", "Graz", "Lyon", "Turin", "Porto"
// t: "Members", "Cities", "Instruments"
// t: "Gus", "Hana", "Ian", "Joy", "Kit", "Luz"
// t: "Oslo", "Riga", "Metz", "Bonn", "Linz", "Faro"
// t: "Piano", "Flute", "Drums", "Violin", "Harp", "Cello"
var THEMES = [
    { key: "neighbours", order: "house", time: false, orderName: "Houses", cats: [
        { name: "Friends", items: ["Anna", "Bram", "Cleo", "Dev", "Eva", "Finn"] },
        { name: "Pets", items: ["Cat", "Dog", "Fish", "Bird", "Rabbit", "Turtle"] },
        { name: "Drinks", items: ["Tea", "Coffee", "Milk", "Juice", "Water", "Cocoa"] },
        { name: "Hobbies", items: ["Chess", "Golf", "Yoga", "Baking", "Reading", "Cycling"] }] },
    { key: "holiday", order: "year", time: true, orderName: "Years", cats: [
        { name: "Travellers", items: ["Ida", "Jo", "Kai", "Lena", "Max", "Nora"] },
        { name: "Towns", items: ["Paris", "Rome", "Oslo", "Lima", "Cairo", "Seoul"] },
        { name: "Transport", items: ["Train", "Plane", "Bus", "Boat", "Bike", "Car"] },
        { name: "Souvenirs", items: ["Mug", "Hat", "Magnet", "Shell", "Postcard", "Scarf"] }] },
    { key: "cafe", order: "table", time: false, orderName: "Tables", cats: [
        { name: "Guests", items: ["Ruth", "Sam", "Tom", "Uma", "Vic", "Wim"] },
        { name: "Orders", items: ["Latte", "Mocha", "Soda", "Cider", "Espresso", "Chai"] },
        { name: "Cakes", items: ["Tart", "Scone", "Muffin", "Brownie", "Waffle", "Cookie"] },
        { name: "Cup colours", items: ["Red", "Blue", "Green", "Yellow", "White", "Pink"] }] },
    { key: "fair", order: "stall", time: false, orderName: "Stalls", cats: [
        { name: "Sellers", items: ["Ana", "Ben", "Dot", "Eli", "Flo", "Gil"] },
        { name: "Goods", items: ["Honey", "Soap", "Cheese", "Jam", "Wax", "Bread"] },
        { name: "Awnings", items: ["Teal", "Purple", "Brown", "Black", "Grey", "Red"] },
        { name: "Origins", items: ["Delft", "Bern", "Graz", "Lyon", "Turin", "Porto"] }] },
    { key: "club", order: "seat", time: false, orderName: "Seats", cats: [
        { name: "Members", items: ["Gus", "Hana", "Ian", "Joy", "Kit", "Luz"] },
        { name: "Cities", items: ["Oslo", "Riga", "Metz", "Bonn", "Linz", "Faro"] },
        { name: "Instruments", items: ["Piano", "Flute", "Drums", "Violin", "Harp", "Cello"] },
        { name: "Hobbies", items: ["Chess", "Golf", "Yoga", "Baking", "Reading", "Cycling"] }] }
]

function themeByKey(k) {
    for (var i = 0; i < THEMES.length; i++) if (THEMES[i].key === k) return THEMES[i]
    return null
}

function shuffle(a, rnd) {
    for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)), x = a[i]; a[i] = a[j]; a[j] = x }
    return a
}
function pick(a, rnd) { return a[Math.floor(rnd() * a.length)] }
function bits(m) { var n = 0; while (m) { n += m & 1; m >>= 1 } return n }

// ── clues ──
// A clue is { k: kind, v: [items], d: 0|1 }. d only changes the wording of LEFT and BEFORE ("left of" or "right of").
//   SAME(a, b)  DIFF(a, b)   a is / is not with b
//   EITHER(a, b, c)          a is with b or with c
//   SPLIT(a, b, c, d)        of a and b, one is with c and the other with d
//   NEITHER(a, b, c)         neither a nor b is with c
//   LEFT(a, b)               a is one place before b       BEFORE(a, b)  a is somewhere before b
//   NEXT(a, b)               a and b are in neighbouring places
function holds(k, a, b, c, d) {
    switch (k) {
    case SAME: return a === b
    case DIFF: return a !== b
    case EITHER: return a === b || a === c
    case SPLIT: return (a === c && b === d) || (a === d && b === c)
    case NEITHER: return a !== c && b !== c
    case LEFT: return a + 1 === b
    case BEFORE: return a < b
    case NEXT: return a + 1 === b || b + 1 === a
    }
    return false
}

// Narrows the domains of the clue's items to the places that still fit some way of satisfying it.
// Returns -1 when nothing fits, 1 when a domain shrank, else 0.
function prune(dom, cl) {
    var v = cl.v, n = v.length, k = cl.k
    var m0 = dom[v[0]], m1 = dom[v[1]], m2 = n > 2 ? dom[v[2]] : 1, m3 = n > 3 ? dom[v[3]] : 1
    var s0 = 0, s1 = 0, s2 = 0, s3 = 0
    for (var a = 0; a < 5; a++) {
        if (!((m0 >> a) & 1)) continue
        for (var b = 0; b < 5; b++) {
            if (!((m1 >> b) & 1)) continue
            for (var c = 0; c < 5; c++) {
                if (!((m2 >> c) & 1)) continue
                for (var d = 0; d < 5; d++) {
                    if (!((m3 >> d) & 1)) continue
                    if (holds(k, a, b, c, d)) { s0 |= 1 << a; s1 |= 1 << b; s2 |= 1 << c; s3 |= 1 << d }
                    if (n < 4) break
                }
                if (n < 3) break
            }
        }
    }
    if (!s0 || !s1 || !s2 || !s3) return -1
    var ch = 0
    if (s0 !== m0) { dom[v[0]] = s0; ch = 1 }
    if (s1 !== m1) { dom[v[1]] = s1; ch = 1 }
    if (n > 2 && s2 !== m2) { dom[v[2]] = s2; ch = 1 }
    if (n > 3 && s3 !== m3) { dom[v[3]] = s3; ch = 1 }
    return ch
}

// Each category uses every place once: a settled item frees its place for the others, and a place only one item can take is theirs.
function allDiff(dom, K, N) {
    var ch = 0
    for (var c = 0; c < K; c++) {
        var base = c * N, again = true
        while (again) {
            again = false
            var i, j, e
            for (i = 0; i < N; i++) {
                var m = dom[base + i]
                if (!m) return -1
                if ((m & (m - 1)) !== 0) continue
                for (j = 0; j < N; j++) if (j !== i && (dom[base + j] & m)) {
                    dom[base + j] &= ~m
                    if (!dom[base + j]) return -1
                    again = true
                }
            }
            for (e = 0; e < N; e++) {
                var cnt = 0, who = -1
                for (i = 0; i < N; i++) if ((dom[base + i] >> e) & 1) { cnt++; who = i }
                if (cnt === 0) return -1
                if (cnt === 1 && dom[base + who] !== (1 << e)) { dom[base + who] = 1 << e; again = true }
            }
            if (again) ch = 1
        }
    }
    return ch
}

// Runs the category rule and every clue until nothing changes. false when the clues contradict each other.
function propagate(dom, clues, K, N) {
    for (;;) {
        var r = allDiff(dom, K, N), ch = r > 0
        if (r < 0) return false
        for (var i = 0; i < clues.length; i++) {
            r = prune(dom, clues[i])
            if (r < 0) return false
            if (r > 0) ch = true
        }
        if (!ch) return true
    }
}

function startDom(K, N) {
    var d = []
    for (var c = 0; c < K; c++) for (var i = 0; i < N; i++) d.push(c === 0 ? 1 << i : (1 << N) - 1)
    return d
}
function allSettled(dom) {
    for (var i = 0; i < dom.length; i++) if (dom[i] & (dom[i] - 1)) return false
    return true
}

// Number of solutions, counted up to limit. budget { n } is the most search nodes to spend; when it runs out
// budget.out is set and the count is not to be trusted.
function count(dom, clues, K, N, limit, budget) {
    if (--budget.n < 0) { budget.out = true; return 0 }
    dom = dom.slice()
    if (!propagate(dom, clues, K, N)) return 0
    var best = -1, bn = 99
    for (var i = 0; i < dom.length; i++) { var b = bits(dom[i]); if (b > 1 && b < bn) { bn = b; best = i } }
    if (best < 0) return 1
    var total = 0
    for (var e = 0; e < N && total < limit; e++) {
        if (!((dom[best] >> e) & 1)) continue
        var d2 = dom.slice()
        d2[best] = 1 << e
        total += count(d2, clues, K, N, limit - total, budget)
        if (budget.out) return 0
    }
    return total
}

// ── generator ──
function solution(K, N, rnd) {
    var s = []
    for (var c = 0; c < K; c++) {
        var p = []
        for (var i = 0; i < N; i++) p.push(i)
        if (c > 0) shuffle(p, rnd)
        s = s.concat(p)
    }
    return s
}

// A random true clue of this kind, or null.
function randomClue(kind, sol, K, N, rnd) {
    var ri = function (n) { return Math.floor(rnd() * n) }
    var item = function (c, e) { for (var i = 0; i < N; i++) if (sol[c * N + i] === e) return c * N + i; return -1 }
    var a = ri(K * N), ca = Math.floor(a / N), c2 = (ca + 1 + ri(K - 1)) % K, i, b, c, d
    switch (kind) {
    case SAME: return { k: kind, v: [a, item(c2, sol[a])], d: 0 }
    case DIFF:
        do { b = c2 * N + ri(N) } while (sol[b] === sol[a])
        return { k: kind, v: [a, b], d: 0 }
    case EITHER:
        b = item(c2, sol[a])
        do { c = c2 * N + ri(N) } while (c === b)
        return { k: kind, v: rnd() < 0.5 ? [a, b, c] : [a, c, b], d: 0 }
    case SPLIT:
        b = ca * N + ri(N)
        if (b === a) return null
        c = item(c2, sol[a]); d = item(c2, sol[b])
        return rnd() < 0.5 ? { k: kind, v: [a, b, c, d], d: 0 } : { k: kind, v: [b, a, c, d], d: 0 }
    case NEITHER:
        b = ca * N + ri(N)
        if (b === a) return null
        do { c = c2 * N + ri(N) } while (sol[c] === sol[a] || sol[c] === sol[b])
        return { k: kind, v: [a, b, c], d: 0 }
    case LEFT: case BEFORE: case NEXT:
        var e1 = kind === BEFORE ? ri(N) : ri(N - 1), e2 = kind === BEFORE ? ri(N) : e1 + 1
        if (e1 === e2) return null
        if (e1 > e2) { var t = e1; e1 = e2; e2 = t }
        a = item(1 + ri(K - 1), e1); b = item(1 + ri(K - 1), e2)
        return rnd() < 0.5 && kind === NEXT ? { k: kind, v: [b, a], d: 0 } : { k: kind, v: [a, b], d: rnd() < 0.5 ? 0 : 1 }
    }
    return null
}

function clueKey(cl) { return cl.k + ":" + cl.v.join(",") }

// Picks the items of a new puzzle: the theme, which of its categories and which items of each.
function chooseItems(K, N, themeKey, rnd) {
    var th = themeByKey(themeKey) || pick(THEMES, rnd)
    var cats = shuffle(th.cats.map(function (c, i) { return i }), rnd).slice(0, K - 1)
    var items = cats.map(function (ci) { return shuffle(th.cats[ci].items.map(function (x, i) { return i }), rnd).slice(0, N) })
    return { theme: th.key, cats: cats, items: items, base: 1960 + Math.floor(rnd() * 60) }
}

// Makes a puzzle in slices: call step(ms) until it returns true, then read g.puzzle.
// Clues that are true in a random solution are added until the clues alone fix it (by propagation, or by search on Hard);
// then every clue that isn't needed is dropped, in random order.
function generator(level, themeKey, rnd) {
    rnd = rnd || Math.random
    var lv = LEVELS[level] || LEVELS.medium, K = lv.K, N = lv.N, MAXCLUES = 40
    var g = { puzzle: null }, sol = null, clues, dom, order, pos
    function settled(cl) {
        var d = startDom(K, N)
        if (!propagate(d, cl, K, N)) return false
        if (!lv.search) return allSettled(d)
        if (allSettled(d)) return true
        var bud = { n: 400, out: false }
        return count(d, cl, K, N, 2, bud) === 1 && !bud.out
    }
    function gain(cl) {
        var d = dom.slice()
        if (!propagate(d, clues.concat([cl]), K, N)) return -1
        var s = 0
        for (var i = 0; i < d.length; i++) s += bits(dom[i]) - bits(d[i])
        return s
    }
    function addClue() {
        var cl = randomClue(pick(lv.kinds, rnd), sol, K, N, rnd)
        if (!cl || clues.some(function (o) { return clueKey(o) === clueKey(cl) }) || gain(cl) <= 0) return
        clues.push(cl)
        propagate(dom, clues, K, N)
        if (settled(clues)) { order = shuffle(clues.slice(), rnd); pos = 0 }
        else if (clues.length > MAXCLUES) sol = null
    }
    g.step = function (ms) {
        var end = Date.now() + ms
        for (;;) {
            if (!sol) { sol = solution(K, N, rnd); clues = []; dom = startDom(K, N); order = null }
            if (!order) addClue()
            else if (pos < order.length && clues.length > lv.keep) {
                var drop = order[pos++], rest = clues.filter(function (c) { return c !== drop })
                if (settled(rest)) clues = rest
            } else break
            if (Date.now() > end) return false
        }
        var it = chooseItems(K, N, themeKey, rnd)
        g.puzzle = { level: level, K: K, N: N, theme: it.theme, cats: it.cats, items: it.items, base: it.base, sol: sol, clues: clues }
        return true
    }
    return g
}

// ── pages of the grid ──
// The grid is shown in pages: a page holds the blocks of some columns (categories c0..c1) and some rows (categories r0..r1,
// only those above the diagonal, r < c). A cell is at least minCs px so a finger hits it; w x h is the area for the cells.
// Returns { cs, perPage, rowsPer, list: [{ c0, c1, r0, r1 }] } with r1 already cut to the rows that have a block.
function pageLayout(K, N, w, h, minCs, maxCs) {
    var perPage = Math.max(1, Math.min(K - 1, Math.floor(w / (N * minCs))))
    var rowsPer = Math.max(1, Math.min(K - 1, Math.floor(h / (N * minCs))))
    var cs = Math.min(maxCs, Math.floor(w / (N * perPage)), Math.floor(h / (N * rowsPer)))
    var list = []
    for (var c0 = 1; c0 < K; c0 += perPage) {
        var c1 = Math.min(K - 1, c0 + perPage - 1)
        for (var r0 = 0; r0 < c1; r0 += rowsPer) list.push({ c0: c0, c1: c1, r0: r0, r1: Math.min(c1 - 1, r0 + rowsPer - 1) })
    }
    return { cs: cs, perPage: perPage, rowsPer: rowsPer, list: list }
}

// ── the grid ──
function blockCount(K) { return K * (K - 1) / 2 }
// the block of categories r < c; blocks are numbered column by column
function blockOf(r, c) { return c * (c - 1) / 2 + r }
function cellCount(K, N) { return blockCount(K) * N * N }
// index of the cell between item i of category r and item j of category c (r < c)
function cellIndex(K, N, r, i, c, j) { return blockOf(r, c) * N * N + i * N + j }
// the other way: { r, i, c, j }
function cellOf(K, N, idx) {
    var b = Math.floor(idx / (N * N)), rest = idx % (N * N), c = 1
    while ((c + 1) * c / 2 <= b) c++
    return { r: b - c * (c - 1) / 2, i: Math.floor(rest / N), c: c, j: rest % N }
}
// the cell between two items of different categories
function cellBetween(K, N, a, b) {
    var ca = Math.floor(a / N), cb = Math.floor(b / N)
    return ca < cb ? cellIndex(K, N, ca, a % N, cb, b % N) : cellIndex(K, N, cb, b % N, ca, a % N)
}
function cellItems(K, N, idx) { var o = cellOf(K, N, idx); return [o.r * N + o.i, o.c * N + o.j] }
function truth(sol, K, N, idx) { var it = cellItems(K, N, idx); return sol[it[0]] === sol[it[1]] }

// cell values: 0 empty, 1 tick, 2 cross
function encode(st) { return st.join("") }
function decode(s) { return s.split("").map(Number) }

// The cells of one row or column of a block, as index lists.
function lineOf(N, idx, byRow) {
    var base = idx - idx % (N * N), rest = idx % (N * N), i = Math.floor(rest / N), j = rest % N, out = []
    for (var k = 0; k < N; k++) out.push(base + (byRow ? i * N + k : k * N + j))
    return out
}

// Applies the automatic steps to a copy of st: a new tick crosses the rest of its row and column (o.cross), and a row or
// column with one open cell left and no tick gets a tick there (o.tick). touched = the cells the player just changed;
// one the player just emptied is not ticked again.
function autoFix(st, K, N, touched, o) {
    st = st.slice()
    var queue = touched.slice(), cells = cellCount(K, N)
    var emptied = touched.filter(function (i) { return st[i] === 0 })
    var cross = function (idx) {
        var moved = false
        ;[true, false].forEach(function (byRow) {
            lineOf(N, idx, byRow).forEach(function (m) { if (st[m] === 0) { st[m] = 2; moved = true } })
        })
        return moved
    }
    var lastOpen = function (idx, byRow) {
        var open = 0, tick = false
        lineOf(N, idx, byRow).forEach(function (m) { if (st[m] === 1) tick = true; else if (st[m] === 0) open++ })
        return !tick && open === 1
    }
    for (;;) {
        var changed = false
        while (queue.length) { var idx = queue.pop(); if (o.cross && st[idx] === 1 && cross(idx)) changed = true }
        if (o.tick) for (var k = 0; k < cells; k++) {
            if (st[k] === 0 && emptied.indexOf(k) < 0 && (lastOpen(k, true) || lastOpen(k, false))) { st[k] = 1; queue.push(k); changed = true }
        }
        if (!changed) return st
    }
}

// Marks that disagree with the solution: [cell, ...]
function wrongCells(st, sol, K, N) {
    var out = []
    for (var i = 0; i < st.length; i++) if ((st[i] === 1 || st[i] === 2) && (st[i] === 1) !== truth(sol, K, N, i)) out.push(i)
    return out
}
// Solved: the ticks are exactly the true cells.
function isSolved(st, sol, K, N) {
    for (var i = 0; i < st.length; i++) if ((st[i] === 1) !== truth(sol, K, N, i)) return false
    return true
}

// ── hints ──
// The marks as clues: a tick says "same place", a cross "not the same place".
function marksAsClues(st, K, N) {
    var out = []
    for (var i = 0; i < st.length; i++) if (st[i]) out.push({ k: st[i] === 1 ? SAME : DIFF, v: cellItems(K, N, i), d: 0 })
    return out
}
// What the domains say about a cell: 1 the items share a place, 2 they can't, 0 open.
function cellState(dom, a, b) {
    if (!(dom[a] & dom[b])) return 2
    return dom[a] === dom[b] && !(dom[a] & (dom[a] - 1)) ? 1 : 0
}
// The first unmarked cell the domains decide, looking at cells of the given items first. { cell, val } or null.
function decided(dom, st, K, N, items) {
    var n = K * N, a, b
    var look = function (x, y) {
        if (Math.floor(x / N) === Math.floor(y / N)) return null
        var idx = cellBetween(K, N, x, y), s = st[idx] === 0 ? cellState(dom, x, y) : 0
        return s ? { cell: idx, val: s } : null
    }
    var r
    for (var q = 0; q < items.length; q++) for (b = 0; b < n; b++) if ((r = look(items[q], b))) return r
    for (a = 0; a < n; a++) for (b = a + 1; b < n; b++) if ((r = look(a, b))) return r
    return null
}

// The next step for a player at state st. kind: "wrong" (a mark that is wrong), "marks" (follows from the marks alone),
// "clue" (one clue decides a cell, with the marks), "combo" (needs several clues; clue is one that matters),
// "reveal" (nothing simpler: a true cell), "done". cell is a cell index, val 1 (same place) or 2 (not).
function hint(p, st) {
    var K = p.K, N = p.N, sol = p.sol
    var bad = wrongCells(st, sol, K, N)
    if (bad.length) return { kind: "wrong", cell: bad[0] }
    var marks = marksAsClues(st, K, N), dom = startDom(K, N), r
    propagate(dom, marks, K, N)
    if ((r = decided(dom, st, K, N, []))) return { kind: "marks", cell: r.cell, val: r.val }
    var ci, d
    for (ci = 0; ci < p.clues.length; ci++) {
        d = dom.slice()
        if (!propagate(d, marks.concat([p.clues[ci]]), K, N)) continue
        if ((r = decided(d, st, K, N, p.clues[ci].v))) return { kind: "clue", clue: ci, cell: r.cell, val: r.val }
    }
    d = dom.slice()
    propagate(d, marks.concat(p.clues), K, N)
    if ((r = decided(d, st, K, N, []))) {
        var items = cellItems(K, N, r.cell)
        for (ci = 0; ci < p.clues.length; ci++) {
            var d2 = startDom(K, N), others = marks.concat(p.clues.filter(function (c, k) { return k !== ci }))
            propagate(d2, others, K, N)
            if (cellState(d2, items[0], items[1]) !== r.val) return { kind: "combo", clue: ci, cell: r.cell, val: r.val }
        }
        return { kind: "combo", clue: 0, cell: r.cell, val: r.val }
    }
    for (var i = 0; i < st.length; i++) if (st[i] === 0 && truth(sol, K, N, i)) return { kind: "reveal", cell: i, val: 1 }
    return { kind: "done" }
}

// ── saved games ──
function isPerm(a, N) {
    var seen = 0
    for (var i = 0; i < N; i++) { if (a[i] !== Math.floor(a[i]) || a[i] < 0 || a[i] >= N) return false; seen |= 1 << a[i] }
    return seen === (1 << N) - 1
}
function validGame(o) {
    var lv = LEVELS[o.level]
    if (!lv || o.K !== lv.K || o.N !== lv.N) return false
    var K = o.K, N = o.N, th = themeByKey(o.theme), i
    if (!th || !Array.isArray(o.cats) || o.cats.length !== K - 1 || !Array.isArray(o.items) || o.items.length !== K - 1) return false
    if (typeof o.base !== "number") return false
    for (i = 0; i < K - 1; i++) {
        var ci = o.cats[i], it = o.items[i]
        if (!th.cats[ci] || o.cats.indexOf(ci) !== i || !Array.isArray(it) || it.length !== N) return false
        var list = th.cats[ci].items.length
        for (var j = 0; j < N; j++) if (!(it[j] >= 0 && it[j] < list && it[j] === Math.floor(it[j])) || it.indexOf(it[j]) !== j) return false
    }
    if (!Array.isArray(o.sol) || o.sol.length !== K * N) return false
    for (i = 0; i < K; i++) {
        if (!isPerm(o.sol.slice(i * N, i * N + N), N)) return false
        if (i === 0) for (var z = 0; z < N; z++) if (o.sol[z] !== z) return false
    }
    if (!Array.isArray(o.clues) || !o.clues.length || o.clues.length > 60 || !Array.isArray(o.done) || o.done.length !== o.clues.length) return false
    for (i = 0; i < o.clues.length; i++) {
        var cl = o.clues[i]
        if (!cl || !(cl.k >= 0 && cl.k < ARITY.length) || !Array.isArray(cl.v) || cl.v.length !== ARITY[cl.k]) return false
        for (var q = 0; q < cl.v.length; q++) if (!(cl.v[q] >= 0 && cl.v[q] < K * N) || cl.v[q] !== Math.floor(cl.v[q])) return false
        var e = cl.v.map(function (x) { return o.sol[x] })
        if (!holds(cl.k, e[0], e[1], e[2], e[3])) return false
    }
    var cells = cellCount(K, N)
    if (typeof o.st !== "string" || o.st.length !== cells || !/^[012]+$/.test(o.st)) return false
    if (!Array.isArray(o.hist)) return false
    for (i = 0; i < o.hist.length; i++) if (typeof o.hist[i] !== "string" || o.hist[i].length !== cells || !/^[012]+$/.test(o.hist[i])) return false
    return true
}

if (typeof module !== "undefined") module.exports = {
    LEVELS: LEVELS, THEMES: THEMES, ARITY: ARITY, SAME: SAME, DIFF: DIFF, EITHER: EITHER, SPLIT: SPLIT, NEITHER: NEITHER, LEFT: LEFT, BEFORE: BEFORE, NEXT: NEXT,
    themeByKey: themeByKey, holds: holds, prune: prune, propagate: propagate, startDom: startDom, allSettled: allSettled, count: count,
    solution: solution, randomClue: randomClue, generator: generator, blockCount: blockCount, blockOf: blockOf, cellCount: cellCount,
    cellIndex: cellIndex, cellOf: cellOf, cellBetween: cellBetween, cellItems: cellItems, truth: truth, encode: encode, decode: decode,
    lineOf: lineOf, pageLayout: pageLayout, autoFix: autoFix, wrongCells: wrongCells, isSolved: isSolved, marksAsClues: marksAsClues, cellState: cellState, hint: hint, validGame: validGame
}
