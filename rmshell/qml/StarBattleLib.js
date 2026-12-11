.pragma library
// Star Battle logic (one star per row, column and region).
// Place exactly one star in every row, column and coloured region so that no two stars touch,
// not even diagonally. Puzzles come from a known star layout. Uniqueness is tried but not
// guaranteed; any arrangement that obeys the rules is accepted.

function rnd(k) { return Math.floor(Math.random() * k); }
function range(k) { var a = []; for (var i = 0; i < k; i++) a.push(i); return a; }
function zeros(k) { var a = []; for (var i = 0; i < k; i++) a.push(0); return a; }
function shuffle(a) {
    for (var i = a.length - 1; i > 0; i--) { var j = rnd(i + 1), t = a[i]; a[i] = a[j]; a[j] = t; }
    return a;
}

function adj4(n, c) {
    var r = Math.floor(c / n), k = c % n, out = [];
    if (r > 0) out.push(c - n);
    if (r < n - 1) out.push(c + n);
    if (k > 0) out.push(c - 1);
    if (k < n - 1) out.push(c + 1);
    return out;
}

function adj8(n, c) {
    var r = Math.floor(c / n), k = c % n, out = [];
    for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) {
        if (!dr && !dc) continue;
        var rr = r + dr, cc = k + dc;
        if (rr >= 0 && cc >= 0 && rr < n && cc < n) out.push(rr * n + cc);
    }
    return out;
}

// One column per row, no two columns equal or adjacent in neighbouring rows. Returns cols[row].
function randomStars(n) {
    var pc = [], used = zeros(n);
    function rec(r) {
        if (r === n) return true;
        var order = shuffle(range(n));
        for (var k = 0; k < n; k++) {
            var c = order[k];
            if (used[c] || (r > 0 && Math.abs(c - pc[r - 1]) <= 1)) continue;
            used[c] = 1; pc[r] = c;
            if (rec(r + 1)) return true;
            used[c] = 0;
        }
        return false;
    }
    rec(0);
    return pc;
}

// Grow one region from each star by repeatedly claiming a random free square beside a claimed one.
// Every region is connected and holds exactly one star.
function growRegions(n, pc) {
    var reg = [], i, r;
    for (i = 0; i < n * n; i++) reg.push(-1);
    for (r = 0; r < n; r++) reg[r * n + pc[r]] = r;
    var free = n * n - n;
    while (free > 0) {
        var cand = [];
        for (i = 0; i < n * n; i++) {
            if (reg[i] >= 0) continue;
            var nb = adj4(n, i);
            for (var a = 0; a < nb.length; a++) if (reg[nb[a]] >= 0) { cand.push([i, reg[nb[a]]]); break; }
        }
        var pick = cand[rnd(cand.length)];
        reg[pick[0]] = pick[1];
        free--;
    }
    return reg;
}

// Number of star layouts for a region map, counting up to limit.
function countSolutions(n, reg, limit) {
    var used = zeros(n), regUsed = zeros(n), pc = [], found = 0;
    function rec(r) {
        if (found >= limit) return;
        if (r === n) { found++; return; }
        for (var c = 0; c < n; c++) {
            var g = reg[r * n + c];
            if (used[c] || regUsed[g]) continue;
            if (r > 0 && Math.abs(c - pc[r - 1]) <= 1) continue;
            used[c] = 1; regUsed[g] = 1; pc[r] = c;
            rec(r + 1);
            used[c] = 0; regUsed[g] = 0;
        }
    }
    rec(0);
    return found;
}

// Returns { n, reg, stars (0/1 per cell), unique }.
function generate(n) {
    var last = null;
    for (var attempt = 0; attempt < 60; attempt++) {
        var pc = randomStars(n), reg = growRegions(n, pc), stars = zeros(n * n);
        for (var r = 0; r < n; r++) stars[r * n + pc[r]] = 1;
        last = { n: n, reg: reg, stars: stars, unique: false };
        if (countSolutions(n, reg, 2) === 1) { last.unique = true; return last; }
    }
    return last;
}

// stars: 0/1 per cell. Returns flags for conflicts, ok (solved) and a message.
function check(n, reg, stars) {
    var bad = zeros(n * n), rowC = zeros(n), colC = zeros(n), regC = zeros(n);
    var total = 0, touch = false, i, j;
    for (i = 0; i < n * n; i++) if (stars[i]) {
        total++;
        rowC[Math.floor(i / n)]++;
        colC[i % n]++;
        regC[reg[i]]++;
    }
    for (i = 0; i < n * n; i++) {
        if (!stars[i]) continue;
        var nb = adj8(n, i);
        for (j = 0; j < nb.length; j++) if (stars[nb[j]]) { bad[i] = 1; bad[nb[j]] = 1; touch = true; }
    }
    var over = false;
    for (i = 0; i < n * n; i++) {
        if (!stars[i]) continue;
        if (rowC[Math.floor(i / n)] > 1 || colC[i % n] > 1 || regC[reg[i]] > 1) { bad[i] = 1; over = true; }
    }
    var ok = !touch && !over && total === n;
    var msg = "";
    // t: "Stars cannot touch, even diagonally"
    // t: "Two stars share a row, column or region"
    // t: "Stars placed: %1 of %2"
    if (touch) msg = "Stars cannot touch, even diagonally";
    else if (over) msg = "Two stars share a row, column or region";
    else if (!ok) msg = "Stars placed: " + total + " of " + n;
    return { bad: bad, ok: ok, msg: msg };
}
