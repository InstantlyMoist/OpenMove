.pragma library
// Hitori logic. A grid of numbers. Shade some cells so that:
//  1. no number appears twice among the unshaded cells of any row or column,
//  2. shaded cells never touch orthogonally,
//  3. all unshaded cells form one connected group.
// Puzzles are generated from a known solution, so they are always solvable.

function rnd(k) { return Math.floor(Math.random() * k); }
function range(k) { var a = []; for (var i = 0; i < k; i++) a.push(i); return a; }
function zeros(k) { var a = []; for (var i = 0; i < k; i++) a.push(0); return a; }
function shuffle(a) {
    for (var i = a.length - 1; i > 0; i--) { var j = rnd(i + 1), t = a[i]; a[i] = a[j]; a[j] = t; }
    return a;
}

function neighbours(n, c) {
    var r = Math.floor(c / n), k = c % n, out = [];
    if (r > 0) out.push(c - n);
    if (r < n - 1) out.push(c + n);
    if (k > 0) out.push(c - 1);
    if (k < n - 1) out.push(c + 1);
    return out;
}

// shade: 0/1 per cell. True when the unshaded cells form one connected group.
function connected(n, shade) {
    var start = -1, white = 0, i;
    for (i = 0; i < n * n; i++) if (!shade[i]) { white++; if (start < 0) start = i; }
    if (!white) return false;
    var seen = zeros(n * n), stack = [start], cnt = 0;
    seen[start] = 1;
    while (stack.length) {
        var c = stack.pop();
        cnt++;
        var nb = neighbours(n, c);
        for (var j = 0; j < nb.length; j++) {
            if (!shade[nb[j]] && !seen[nb[j]]) { seen[nb[j]] = 1; stack.push(nb[j]); }
        }
    }
    return cnt === white;
}

// Random n x n Latin square (every value once per row and column), values 1..n.
function latin(n) {
    var rp = shuffle(range(n)), cp = shuffle(range(n)), sp = shuffle(range(n)), L = [];
    for (var r = 0; r < n; r++) for (var c = 0; c < n; c++) L.push(sp[(rp[r] + cp[c]) % n] + 1);
    return L;
}

// Returns { n, nums, shade } where shade is the solution.
function generate(n) {
    for (var attempt = 0; attempt < 1000; attempt++) {
        var shade = zeros(n * n), target = Math.round(n * n * 0.22), count = 0;
        var order = shuffle(range(n * n));
        for (var i = 0; i < order.length && count < target; i++) {
            var c = order[i], free = true, nb = neighbours(n, c);
            for (var j = 0; j < nb.length; j++) if (shade[nb[j]]) free = false;
            if (free) { shade[c] = 1; count++; }
        }
        if (!connected(n, shade)) continue;
        // Unshaded cells take a Latin square, so they never repeat in a line.
        var L = latin(n), nums = L.slice();
        // Each shaded cell copies a number that still shows in its row or column,
        // so the repeat that makes it shadeable is visible to the player.
        for (var k = 0; k < n * n; k++) {
            if (!shade[k]) continue;
            var r = Math.floor(k / n), col = k % n, pool = [];
            for (var m = 0; m < n; m++) {
                if (!shade[r * n + m]) pool.push(L[r * n + m]);
                if (!shade[m * n + col]) pool.push(L[m * n + col]);
            }
            nums[k] = pool[rnd(pool.length)];
        }
        return { n: n, nums: nums, shade: shade };
    }
    return null;
}

function flagDups(nums, shade, cells, bad) {
    var found = false;
    for (var a = 0; a < cells.length; a++) for (var b = a + 1; b < cells.length; b++) {
        var x = cells[a], y = cells[b];
        if (!shade[x] && !shade[y] && nums[x] === nums[y]) { bad[x] = 1; bad[y] = 1; found = true; }
    }
    return found;
}

// shade: 0/1 per cell (1 = shaded). Returns { bad: 0/1 flags, ok: solved, msg: first problem }.
function check(n, nums, shade) {
    var bad = zeros(n * n), touch = false, dup = false, i, j;
    for (i = 0; i < n * n; i++) {
        if (!shade[i]) continue;
        var nb = neighbours(n, i);
        for (j = 0; j < nb.length; j++) if (shade[nb[j]]) { bad[i] = 1; bad[nb[j]] = 1; touch = true; }
    }
    for (var t = 0; t < n; t++) {
        var rowCells = [], colCells = [];
        for (var m = 0; m < n; m++) { rowCells.push(t * n + m); colCells.push(m * n + t); }
        if (flagDups(nums, shade, rowCells, bad)) dup = true;
        if (flagDups(nums, shade, colCells, bad)) dup = true;
    }
    var conn = connected(n, shade);
    var ok = !touch && !dup && conn;
    var msg = "";
    if (touch) msg = "Shaded cells cannot touch";
    else if (dup) msg = "A number repeats among unshaded cells";
    else if (!conn) msg = "Unshaded cells must join into one group";
    return { bad: bad, ok: ok, msg: msg };
}
