.pragma library
// Nim solver. A position is an array of heap sizes. The player to move takes one or more objects from one heap.
// Normal play: whoever takes the last object wins. Misere: whoever takes the last object loses.
var memo = {};

// True if the player to move in position h wins.
function winning(h, misere) {
    var hs = h.filter(function(x) { return x > 0 }).sort(function(a, b) { return a - b });
    if (!hs.length) return !!misere;          // the previous player took the last object
    var k = hs.join(",") + (misere ? "m" : "n");
    if (memo[k] !== undefined) return memo[k];
    var res = false;
    outer: for (var i = 0; i < hs.length; i++) {
        for (var t = 1; t <= hs[i]; t++) {
            var nh = hs.slice(); nh[i] -= t;
            if (!winning(nh, misere)) { res = true; break outer }
        }
    }
    memo[k] = res;
    return res;
}

// A move that leaves the opponent in a lost position, as {heap, take}, or null if none exists.
function perfectMove(h, misere) {
    for (var i = 0; i < h.length; i++) {
        for (var t = 1; t <= h[i]; t++) {
            var nh = h.slice(); nh[i] -= t;
            if (!winning(nh, misere)) return { heap: i, take: t };
        }
    }
    return null;
}

// Any legal move, chosen at random (uses rnd() in [0,1)).
function randomMove(h, rnd) {
    var opts = [];
    for (var i = 0; i < h.length; i++) for (var t = 1; t <= h[i]; t++) opts.push({ heap: i, take: t });
    if (!opts.length) return null;
    return opts[Math.floor((rnd ? rnd() : Math.random()) * opts.length)];
}

function apply(h, m) {
    var nh = h.slice();
    nh[m.heap] -= m.take;
    return nh;
}

function total(h) {
    return h.reduce(function(a, x) { return a + x }, 0);
}

// ---- Hint: { m: {heap, take} | null, why } ----
function hint(h, misere) {
    var m = perfectMove(h, misere)
    // t: "No hint: every move loses against perfect play"
    // t: "Leaves the tablet in a losing position"
    if (!m) return { m: null, why: "No hint: every move loses against perfect play" }
    return { m: m, why: "Leaves the tablet in a losing position" }
}
if (typeof module !== "undefined") module.exports = { winning: winning, perfectMove: perfectMove, apply: apply, hint: hint }
