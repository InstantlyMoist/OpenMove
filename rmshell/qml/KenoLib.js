.pragma library
// Keno: 80 numbers, 20 drawn at random. PAY[spot][hits] is the total return per chip staked
// (the stake comes back inside that figure). 0 means nothing is paid.
var PAY = {
    1: [0, 3],
    2: [0, 0, 12],
    3: [0, 0, 4, 13],
    4: [0, 0, 0, 14, 41],
    5: [0, 0, 1, 3, 14, 60],
    6: [0, 0, 0, 3, 9, 24, 67],
    7: [0, 0, 0, 1, 5, 23, 111, 532],
    8: [0, 0, 0, 0, 0, 24, 94, 376, 1505],
    9: [0, 0, 0, 0, 0, 11, 43, 171, 686, 2742],
    10: [0, 0, 0, 0, 0, 7, 21, 62, 186, 558, 1674]
};

function pay(spot, hits) {
    var t = PAY[spot];
    return t && hits >= 0 && hits < t.length ? t[hits] : 0;
}

// Pay-table rows for a spot: [{k, m}] for every hit count that pays something
function rows(spot) {
    var out = [], t = PAY[spot] || [];
    for (var k = 0; k < t.length; k++) if (t[k] > 0) out.push({ k: k, m: t[k] });
    return out;
}

// 20 different numbers from 1..80, sorted
function draw() {
    var pool = [], i, j, tmp;
    for (i = 1; i <= 80; i++) pool.push(i);
    for (i = 0; i < 20; i++) {
        j = i + Math.floor(Math.random() * (80 - i));
        tmp = pool[i]; pool[i] = pool[j]; pool[j] = tmp;
    }
    return pool.slice(0, 20).sort(function (a, b) { return a - b; });
}

// Picked numbers that also appear in the drawn numbers
function hitList(picks, drawn) {
    return picks.filter(function (n) { return drawn.indexOf(n) >= 0; }).sort(function (a, b) { return a - b; });
}

// Random selection of `count` distinct numbers 1..80, sorted
function quickPick(count) {
    var pool = [], i, j, tmp;
    for (i = 1; i <= 80; i++) pool.push(i);
    for (i = 0; i < count; i++) {
        j = i + Math.floor(Math.random() * (80 - i));
        tmp = pool[i]; pool[i] = pool[j]; pool[j] = tmp;
    }
    return pool.slice(0, count).sort(function (a, b) { return a - b; });
}

// Exact expected return for a spot, using the hypergeometric distribution
function rtp(spot) {
    function c(n, k) { if (k < 0 || k > n) return 0; var r = 1; for (var i = 1; i <= k; i++) r = r * (n - k + i) / i; return r; }
    var total = c(80, 20), e = 0;
    for (var k = 0; k <= spot; k++) e += c(spot, k) * c(80 - spot, 20 - k) / total * pay(spot, k);
    return e;
}
