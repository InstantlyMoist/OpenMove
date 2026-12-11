.pragma library
// Moon phase maths. Pure: no Qt, no root.

function moonAge(d) { return ((d.getTime() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000 % 29.530588853 + 29.530588853) % 29.530588853 }
function moonName(a) {
    // t: "NEW MOON"  // t: "WAXING CRESCENT"  // t: "FIRST QUARTER"  // t: "WAXING GIBBOUS"
    // t: "FULL MOON"  // t: "WANING GIBBOUS"  // t: "LAST QUARTER"  // t: "WANING CRESCENT"
    return a < 1.85 ? "NEW MOON" : a < 5.54 ? "WAXING CRESCENT" : a < 9.23 ? "FIRST QUARTER" : a < 12.92 ? "WAXING GIBBOUS"
         : a < 16.61 ? "FULL MOON" : a < 20.3 ? "WANING GIBBOUS" : a < 23.99 ? "LAST QUARTER" : a < 27.68 ? "WANING CRESCENT" : "NEW MOON"
}

if (typeof module !== "undefined") module.exports = { moonAge: moonAge, moonName: moonName }
