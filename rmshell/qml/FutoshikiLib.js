.pragma library
// Futoshiki logic. Fill a 5 x 5 grid with 1..5 so that every row and column holds each number once,
// and every < or > sign between neighbouring squares is obeyed. Some squares start filled in.
// Relations: H[r*(n-1)+c] between (r,c) and (r,c+1); V[r*n+c] between (r,c) and (r+1,c).
// Value 1 means the first (left / upper) square is smaller, 2 means it is larger, 0 means no sign.
// Puzzles are generated with a unique solution, checked by a small backtracking counter.

function rnd(k) { return Math.floor(Math.random() * k); }
function range(k) { var a = []; for (var i = 0; i < k; i++) a.push(i); return a; }
function zeros(k) { var a = []; for (var i = 0; i < k; i++) a.push(0); return a; }
function shuffle(a) {
    for (var i = a.length - 1; i > 0; i--) { var j = rnd(i + 1), t = a[i]; a[i] = a[j]; a[j] = t; }
    return a;
}

function latin(n) {
    var rp = shuffle(range(n)), cp = shuffle(range(n)), sp = shuffle(range(n)), L = [];
    for (var r = 0; r < n; r++) for (var c = 0; c < n; c++) L.push(sp[(rp[r] + cp[c]) % n] + 1);
    return L;
}

// Number of solutions, counted up to limit. givens: 0 or fixed value per cell.
// vals (optional): current player values (0 = empty) used only by check helpers, not here.
function countSolutions(n, givens, H, V, limit) {
    var vals = zeros(n * n), rowU = zeros(n * (n + 1)), colU = zeros(n * (n + 1)), found = 0;
    function fits(i, v) {
        var r = Math.floor(i / n), c = i % n;
        if (givens[i] && givens[i] !== v) return false;
        if (rowU[r * (n + 1) + v] || colU[c * (n + 1) + v]) return false;
        if (c > 0) {
            var h = H[r * (n - 1) + c - 1], left = vals[i - 1];
            if (h === 1 && !(left < v)) return false;
            if (h === 2 && !(left > v)) return false;
        }
        if (r > 0) {
            var vv = V[(r - 1) * n + c], up = vals[i - n];
            if (vv === 1 && !(up < v)) return false;
            if (vv === 2 && !(up > v)) return false;
        }
        return true;
    }
    function rec(i) {
        if (found >= limit) return;
        if (i === n * n) { found++; return; }
        var r = Math.floor(i / n), c = i % n;
        for (var v = 1; v <= n; v++) {
            if (!fits(i, v)) continue;
            vals[i] = v; rowU[r * (n + 1) + v] = 1; colU[c * (n + 1) + v] = 1;
            rec(i + 1);
            vals[i] = 0; rowU[r * (n + 1) + v] = 0; colU[c * (n + 1) + v] = 0;
            if (found >= limit) return;
        }
    }
    rec(0);
    return found;
}

// Returns { n, givens, H, V, sol } with a unique solution.
function generate(n) {
    var sol = latin(n), H = zeros(n * (n - 1)), V = zeros(n * n), G = zeros(n * n);
    var cands = [], i, r, c;
    for (r = 0; r < n; r++) for (c = 0; c < n; c++) {
        if (c < n - 1) cands.push({ k: "h", i: r * (n - 1) + c });
        if (r < n - 1) cands.push({ k: "v", i: r * n + c });
        cands.push({ k: "g", i: r * n + c });
    }
    function setClue(cd, on) {
        if (cd.k === "g") { G[cd.i] = on ? sol[cd.i] : 0; return; }
        if (cd.k === "h") {
            var a = Math.floor(cd.i / (n - 1)), b = cd.i % (n - 1);
            H[cd.i] = on ? (sol[a * n + b] < sol[a * n + b + 1] ? 1 : 2) : 0;
            return;
        }
        var rr = Math.floor(cd.i / n), cc = cd.i % n;
        V[rr * n + cc] = on ? (sol[rr * n + cc] < sol[(rr + 1) * n + cc] ? 1 : 2) : 0;
    }
    shuffle(cands);
    var applied = [];
    for (i = 0; i < cands.length; i++) {
        setClue(cands[i], true);
        applied.push(cands[i]);
        if (countSolutions(n, G, H, V, 2) === 1) break;
    }
    // Drop clues that are no longer needed, keeping the solution unique.
    for (i = applied.length - 1; i >= 0; i--) {
        setClue(applied[i], false);
        if (countSolutions(n, G, H, V, 2) !== 1) setClue(applied[i], true);
    }
    return { n: n, givens: G, H: H, V: V, sol: sol };
}

// vals: player values (0 = empty). Returns flags (1 = mistake), ok (fully solved) and a message.
function check(n, givens, H, V, vals) {
    var bad = zeros(n * n), dup = false, sign = false, full = true, r, c, i;
    for (i = 0; i < n * n; i++) if (!vals[i]) full = false;
    function pairDup(a, b) {
        if (vals[a] && vals[b] && vals[a] === vals[b]) { bad[a] = 1; bad[b] = 1; dup = true; }
    }
    for (r = 0; r < n; r++) for (c = 0; c < n; c++) {
        var k = r * n + c;
        for (var m = c + 1; m < n; m++) pairDup(k, r * n + m);
        for (var q = r + 1; q < n; q++) pairDup(k, q * n + c);
    }
    for (r = 0; r < n; r++) for (c = 0; c < n - 1; c++) {
        var h = H[r * (n - 1) + c], a = vals[r * n + c], b = vals[r * n + c + 1];
        if (h && a && b && ((h === 1 && !(a < b)) || (h === 2 && !(a > b)))) {
            bad[r * n + c] = 1; bad[r * n + c + 1] = 1; sign = true;
        }
    }
    for (r = 0; r < n - 1; r++) for (c = 0; c < n; c++) {
        var v = V[r * n + c], up = vals[r * n + c], dn = vals[(r + 1) * n + c];
        if (v && up && dn && ((v === 1 && !(up < dn)) || (v === 2 && !(up > dn)))) {
            bad[r * n + c] = 1; bad[(r + 1) * n + c] = 1; sign = true;
        }
    }
    var ok = full && !dup && !sign;
    var msg = "";
    if (dup) msg = "A number repeats in a row or column";
    else if (sign) msg = "A < or > sign is broken";
    else if (!full) msg = "Fill every square";
    return { bad: bad, ok: ok, msg: msg };
}
