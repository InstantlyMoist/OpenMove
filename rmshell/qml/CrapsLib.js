.pragma library
// Craps come-out / point logic for pass and don't-pass line bets.
// point: 0 when the come-out roll is next, otherwise 4, 5, 6, 8, 9 or 10.
// dont: true for a Don't Pass line bet.
// Returns {ev, msg, point}: ev is "point" (point set), "continue", "win", "lose" or "push".
function step(point, dont, t) {
    if (point === 0) {
        if (!dont) {
            if (t === 7 || t === 11) return { ev: "win", msg: "Natural " + t + " · pass line wins" };   // t: "Natural %1 · pass line wins"
            if (t === 2 || t === 3 || t === 12) return { ev: "lose", msg: "Craps " + t + " · pass line loses" };   // t: "Craps %1 · pass line loses"
        } else {
            if (t === 7 || t === 11) return { ev: "lose", msg: "Natural " + t + " · don't pass loses" };   // t: "Natural %1 · don't pass loses"
            if (t === 2 || t === 3) return { ev: "win", msg: "Craps " + t + " · don't pass wins" };   // t: "Craps %1 · don't pass wins"
            if (t === 12) return { ev: "push", msg: "Twelve · bar 12, push" };   // t: "Twelve · bar 12, push"
        }
        return { ev: "point", point: t, msg: "Point is " + t };   // t: "Point is %1"
    }
    if (t === point) return dont ? { ev: "lose", msg: "Point " + t + " made · don't pass loses" } : { ev: "win", msg: "Point " + t + " made · pass line wins" };   // t: "Point %1 made · don't pass loses"  // t: "Point %1 made · pass line wins"
    if (t === 7) return dont ? { ev: "win", msg: "Seven out · don't pass wins" } : { ev: "lose", msg: "Seven out · pass line loses" };   // t: "Seven out · don't pass wins"  // t: "Seven out · pass line loses"
    return { ev: "continue", msg: "Rolled " + t + " · the point is still " + point };   // t: "Rolled %1 · the point is still %2"
}

// True odds paid for each point: returns [numerator, denominator] profit ratio.
function oddsPay(point, dont) {
    if (!dont) {
        if (point === 4 || point === 10) return [2, 1];
        if (point === 5 || point === 9) return [3, 2];
        return [6, 5];
    }
    if (point === 4 || point === 10) return [1, 2];
    if (point === 5 || point === 9) return [2, 3];
    return [5, 6];
}

// Cash returned for a round that ended with `ev` (line bet `line`, odds bet `odds`, point `point`).
function settleCash(ev, dont, point, line, odds) {
    var oddsProfit = 0;
    if (odds > 0 && point > 0 && ev === "win") {
        var p = oddsPay(point, dont);
        oddsProfit = Math.floor(odds * p[0] / p[1]);
    }
    if (ev === "win") return line * 2 + odds + oddsProfit;
    if (ev === "push") return line + odds;
    return 0;
}
