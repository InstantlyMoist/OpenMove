.pragma library
// Light Up (Akari) logic. On a grid with black walls, place light bulbs on white squares so that:
//  1. every white square is lit: it is in the same row or column as a bulb with no wall between,
//  2. no bulb lights another bulb,
//  3. each numbered wall touches exactly that many bulbs on its four sides.
// Bulbs are placed first and the numbers are read off them, so every puzzle is solvable.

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

// Light a bulb casts from cell i: the cell itself plus every white square in the four directions until a wall.
function rays(n, black, i) {
    var r0 = Math.floor(i / n), c0 = i % n, out = [i], d, dr, dc;
    var dirs = [[-1, 0], [1, 0], [0, -1], [0, 1]];
    for (d = 0; d < 4; d++) {
        dr = dirs[d][0]; dc = dirs[d][1];
        var r = r0 + dr, c = c0 + dc;
        while (r >= 0 && c >= 0 && r < n && c < n && !black[r * n + c]) {
            out.push(r * n + c);
            r += dr; c += dc;
        }
    }
    return out;
}

// Returns { lit: 0/1 per cell, lights: number of bulbs lighting each cell (excluding itself) }.
function lightMap(n, black, bulb) {
    var lit = zeros(n * n), lights = zeros(n * n), i, j;
    for (i = 0; i < n * n; i++) if (bulb[i]) {
        var rs = rays(n, black, i);
        for (j = 0; j < rs.length; j++) { lit[rs[j]] = 1; if (rs[j] !== i) lights[rs[j]]++; }
    }
    return { lit: lit, lights: lights };
}

// black: 0/1 walls; num: -1 for plain walls, 0..4 for numbered walls; bulb: 0/1 per cell.
// Returns { n, black, num, bulb } with a solution.
function generate(n) {
    var black = zeros(n * n), bulb = zeros(n * n), i;
    for (i = 0; i < n * n; i++) black[i] = Math.random() < 0.2 ? 1 : 0;
    var order = shuffle(range(n * n));
    var lit = zeros(n * n);
    for (var k = 0; k < order.length; k++) {
        var c = order[k];
        if (black[c] || lit[c]) continue;
        bulb[c] = 1;
        var rs = rays(n, black, c);
        for (var j = 0; j < rs.length; j++) lit[rs[j]] = 1;
    }
    var num = [];
    for (i = 0; i < n * n; i++) num.push(-1);
    for (i = 0; i < n * n; i++) {
        if (!black[i] || Math.random() > 0.5) continue;
        var cnt = 0, nb = adj4(n, i);
        for (var q = 0; q < nb.length; q++) if (bulb[nb[q]]) cnt++;
        num[i] = cnt;
    }
    return { n: n, black: black, num: num, bulb: bulb };
}

// bulb: player's bulbs (0/1). Returns flags (1 = mistake), ok (solved), msg, lit and per-number status.
function check(n, black, num, bulb) {
    var map = lightMap(n, black, bulb), bad = zeros(n * n), i;
    var clash = false, dark = 0, short = false, over = false, numDone = zeros(n * n);
    for (i = 0; i < n * n; i++) {
        if (bulb[i] && map.lights[i] > 0) { bad[i] = 1; clash = true; }
        if (!black[i] && !map.lit[i]) dark++;
    }
    for (i = 0; i < n * n; i++) {
        if (!black[i] || num[i] < 0) continue;
        var cnt = 0, nb = adj4(n, i);
        for (var q = 0; q < nb.length; q++) if (bulb[nb[q]]) cnt++;
        if (cnt > num[i]) { bad[i] = 1; over = true; }
        else if (cnt === num[i]) numDone[i] = 1;
        else short = true;
    }
    var ok = !clash && !over && !short && dark === 0;
    var msg = "";
    // t: "Bulbs cannot shine on each other"
    // t: "A numbered wall has too many bulbs"
    // t: "1 white square is still dark"
    // t: "%1 white squares are still dark"
    // t: "A numbered wall needs more bulbs"
    if (clash) msg = "Bulbs cannot shine on each other";
    else if (over) msg = "A numbered wall has too many bulbs";
    else if (dark) msg = dark + " white square" + (dark === 1 ? " is" : "s are") + " still dark";
    else if (short) msg = "A numbered wall needs more bulbs";
    return { bad: bad, ok: ok, msg: msg, lit: map.lit, numDone: numDone };
}
