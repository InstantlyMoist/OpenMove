.pragma library
// European single-zero roulette: wheel order, colours, bet coverage and settlement.
var WHEEL = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26];
var RED = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36];

// "r" red, "b" black, "g" green zero
function colour(n) { return n === 0 ? "g" : (RED.indexOf(n) >= 0 ? "r" : "b"); }

// Bet keys: "n<k>" straight up, "red", "black", "odd", "even", "low" (1-18), "high" (19-36),
// "d1"/"d2"/"d3" dozens, "c1"/"c2"/"c3" columns (c1 = 1,4,7..34; c2 = 2,5..35; c3 = 3,6..36)
function covers(key, n) {
    if (key.charAt(0) === "n") return parseInt(key.slice(1), 10) === n;
    if (key === "red") return colour(n) === "r";
    if (key === "black") return colour(n) === "b";
    if (key === "odd") return n > 0 && n % 2 === 1;
    if (key === "even") return n > 0 && n % 2 === 0;
    if (key === "low") return n >= 1 && n <= 18;
    if (key === "high") return n >= 19 && n <= 36;
    if (key.charAt(0) === "d") { var d = parseInt(key.charAt(1), 10); return n >= (d - 1) * 12 + 1 && n <= d * 12; }
    if (key.charAt(0) === "c") { var c = parseInt(key.charAt(1), 10); return n > 0 && (n - c) % 3 === 0; }
    return false;
}

// Profit multiple paid on a win (stake is returned in addition)
function payout(key) {
    var k = key.charAt(0);
    if (k === "n") return 35;
    if (k === "d" || k === "c") return 2;
    return 1;
}

// bets: {key: amount}. Returns total cash returned to the player (stakes of winners plus winnings).
function settle(bets, n) {
    var returned = 0, staked = 0, winners = [];
    for (var k in bets) {
        var a = bets[k];
        staked += a;
        if (covers(k, n)) { returned += a * (payout(k) + 1); winners.push(k); }
    }
    return { returned: returned, staked: staked, net: returned - staked, winners: winners };
}

function spin() { return Math.floor(Math.random() * 37); }

// Numbers within `span` pockets either side of n on the physical wheel
function neighbours(n, span) {
    var i = WHEEL.indexOf(n), out = [];
    for (var d = -span; d <= span; d++) out.push(WHEEL[(i + d + 37 * 4) % 37]);
    return out;
}

// Grid position of straight-up number n on the 3 x 12 table (0 is handled separately)
function gridCol(n) { return Math.ceil(n / 3) - 1; }
function gridRow(n) { return n % 3 === 0 ? 0 : (n % 3 === 2 ? 1 : 2); }
