.pragma library
// Gear Draw: hypotrochoid curves. A pen at distance d from the centre of a circle of radius r
// that rolls inside a fixed circle of radius R.
//   x(t) = (R - r) cos t + d cos((R - r) / r * t)
//   y(t) = (R - r) sin t - d sin((R - r) / r * t)

function gcd(a, b) { a = Math.abs(a); b = Math.abs(b); while (b) { var t = b; b = a % b; a = t; } return a; }

// Number of full revolutions of the outer circle before the curve closes.
function loops(R, r) { return r / gcd(R, r); }

// Flat array [x0, y0, x1, y1, ...] in canvas pixels, centred on (cx, cy), fitted to a square of half-size `half`.
// maxPoints caps the total so the canvas stays fast on the tablet.
function points(R, r, d, cx, cy, half, maxPoints) {
    var L = loops(R, r);
    var perLoop = Math.max(24, Math.min(360, Math.floor(maxPoints / L)));
    var total = L * perLoop;
    var ext = Math.abs(R - r) + d;
    var s = ext > 0 ? half / ext : 1;
    var k = (R - r) / r, out = [];
    var tMax = 2 * Math.PI * L;
    for (var i = 0; i <= total; i++) {
        var t = tMax * i / total;
        var x = (R - r) * Math.cos(t) + d * Math.cos(k * t);
        var y = (R - r) * Math.sin(t) - d * Math.sin(k * t);
        out.push(cx + x * s, cy + y * s);
    }
    return out;
}
