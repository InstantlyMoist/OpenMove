.pragma library
// Diameters in km; au = average distance from the Sun in astronomical units; per = orbital period text.
var BODIES = [
{ n: "Sun", k: "star", dia: 1392700, per: "225 million years to orbit the galaxy", temp: "5,500 °C surface",
  fact: "Makes up about 99.8% of the mass of the Solar System." },
{ n: "Mercury", k: "planet", au: 0.39, dia: 4879, per: "88 Earth days", moons: 0, temp: "167 °C average",
  fact: "A day from sunrise to sunrise lasts 176 Earth days, longer than its year." },
{ n: "Venus", k: "planet", au: 0.72, dia: 12104, per: "225 Earth days", moons: 0, temp: "464 °C average",
  fact: "Hotter than Mercury despite being farther from the Sun. It spins backwards." },
{ n: "Earth", k: "planet", au: 1.0, dia: 12742, per: "365.25 days", moons: 1, temp: "15 °C average",
  fact: "The only world known to have liquid water on its surface." },
{ n: "Mars", k: "planet", au: 1.52, dia: 6779, per: "687 Earth days", moons: 2, temp: "-63 °C average",
  fact: "Olympus Mons is about 22 km high, almost three times the height of Everest." },
{ n: "Jupiter", k: "planet", au: 5.2, dia: 139820, per: "11.9 Earth years", moons: 95, temp: "-110 °C cloud tops",
  fact: "The Great Red Spot is a storm wider than Earth that has raged for centuries." },
{ n: "Saturn", k: "planet", au: 9.54, dia: 116460, per: "29.5 Earth years", moons: 274, temp: "-140 °C cloud tops",
  fact: "Its average density is less than water, so it would float in a big enough bath." },
{ n: "Uranus", k: "planet", au: 19.2, dia: 50724, per: "84 Earth years", moons: 28, temp: "-195 °C cloud tops",
  fact: "It rolls around the Sun on its side, tilted about 98 degrees." },
{ n: "Neptune", k: "planet", au: 30.1, dia: 49244, per: "165 Earth years", moons: 16, temp: "-200 °C cloud tops",
  fact: "Has the fastest winds in the Solar System, over 2,000 km/h." },
{ n: "Ceres", k: "dwarf", au: 2.77, dia: 939, per: "4.6 Earth years", fact: "The largest object in the asteroid belt, which lies between Mars and Jupiter." },
{ n: "Pluto", k: "dwarf", au: 39.5, dia: 2377, per: "248 Earth years", fact: "Has five known moons. Its largest moon, Charon, is about half its size." },
{ n: "Haumea", k: "dwarf", au: 43.1, dia: 1560, per: "284 Earth years", fact: "Stretched into an egg shape by a spin of about four hours." },
{ n: "Makemake", k: "dwarf", au: 45.8, dia: 1430, per: "305 Earth years", fact: "Has a reddish surface and no significant atmosphere." },
{ n: "Eris", k: "dwarf", au: 67.8, dia: 2326, per: "558 Earth years", fact: "Its discovery in 2005 led to Pluto being reclassified as a dwarf planet." },
{ n: "Moon", k: "moon", par: "Earth", dia: 3475, per: "27.3 days", fact: "Always shows the same face to Earth because it is tidally locked." },
{ n: "Phobos", k: "moon", par: "Mars", dia: 22, per: "0.32 days", fact: "Orbits Mars three times a day." },
{ n: "Deimos", k: "moon", par: "Mars", dia: 12, per: "1.26 days", fact: "The smaller and outer of Mars's two moons." },
{ n: "Io", k: "moon", par: "Jupiter", dia: 3643, per: "1.77 days", fact: "The most volcanically active body in the Solar System." },
{ n: "Europa", k: "moon", par: "Jupiter", dia: 3122, per: "3.55 days", fact: "An icy shell probably hides a salty ocean beneath." },
{ n: "Ganymede", k: "moon", par: "Jupiter", dia: 5268, per: "7.15 days", fact: "The largest moon in the Solar System, bigger than Mercury." },
{ n: "Callisto", k: "moon", par: "Jupiter", dia: 4821, per: "16.7 days", fact: "Heavily cratered, with some of the oldest surfaces in the Solar System." },
{ n: "Titan", k: "moon", par: "Saturn", dia: 5150, per: "15.9 days", fact: "The only moon with a thick atmosphere; it has lakes of liquid methane." },
{ n: "Enceladus", k: "moon", par: "Saturn", dia: 504, per: "1.37 days", fact: "Jets of water ice spray from cracks near its south pole." },
{ n: "Rhea", k: "moon", par: "Saturn", dia: 1527, per: "4.5 days", fact: "Saturn's second-largest moon." },
{ n: "Iapetus", k: "moon", par: "Saturn", dia: 1470, per: "79 days", fact: "One hemisphere is bright ice and the other is dark, like a two-tone ball." },
{ n: "Titania", k: "moon", par: "Uranus", dia: 1578, per: "8.7 days", fact: "The largest moon of Uranus." },
{ n: "Oberon", k: "moon", par: "Uranus", dia: 1523, per: "13.5 days", fact: "The outermost of Uranus's large moons." },
{ n: "Triton", k: "moon", par: "Neptune", dia: 2707, per: "5.9 days", fact: "Orbits backwards, probably a captured Kuiper Belt object." },
{ n: "Charon", k: "moon", par: "Pluto", dia: 1212, per: "6.4 days", fact: "Half the size of Pluto; the two orbit a point in empty space between them." }
];

var EARTH = 12742;
var SUN = 1392700;

function find(n) { for (var i = 0; i < BODIES.length; i++) if (BODIES[i].n === n) return BODIES[i]; return null; }
function planets() { return BODIES.filter(function (b) { return b.k === "planet"; }); }
function ofKind(k) { return BODIES.filter(function (b) { return b.k === k; }); }

function group(n) { return String(n).replace(/\B(?=(\d{3})+(?!\d))/g, ","); }
function kmText(d) { return group(d) + " km"; }
// Diameter as a multiple of Earth, one decimal below 10, whole numbers above.
function earthRatio(d) {
    var r = d / EARTH;
    if (r >= 10) return Math.round(r) + "×";
    if (r >= 1) return r.toFixed(1) + "×";
    return r.toFixed(2) + "×";
}
// Log-scale width in px of a diameter, mapped so the Sun gets maxW and 1 km gets 0.
function logWidth(d, maxW) { return Math.max(4, maxW * Math.log(d) / Math.log(SUN)); }
// Orbit map radius in px for distance au on a log scale. Mercury 0.39 AU sits near the centre; Neptune near the edge.
function orbitR(au) { return 70 + 330 * (Math.log(au) / Math.LN10 + 0.45) / 2.0; }

// Quiz: kinds rotate 0 position-from-Sun, 1 parent of moon, 2 widest of four bodies.
function makeQuiz(rnd, n) {
    var plan = planets(), moons = ofKind("moon"), out = [], guard = 0;
    var parents = ["Earth", "Mars", "Jupiter", "Saturn", "Uranus", "Neptune", "Pluto"];
    var pool = BODIES.filter(function (b) { return b.k !== "star"; });
    while (out.length < n && guard++ < 5000) {
        var kind = out.length % 3, q, opts, ans, pick = function (arr, k) {
            var a = arr.slice(), r = [];
            while (r.length < k && a.length) r.push(a.splice(Math.floor(rnd() * a.length), 1)[0]);
            return r;
        };
        if (kind === 0) {
            var pi = Math.floor(rnd() * plan.length);
            q = "Which planet is number " + (pi + 1) + " from the Sun?";
            var others = plan.filter(function (p, i) { return i !== pi; });
            opts = pick(others, 3).map(function (p) { return p.n; });
            opts.push(plan[pi].n);
            ans = plan[pi].n;
        } else if (kind === 1) {
            var mo = moons[Math.floor(rnd() * moons.length)];
            q = "Which body does " + mo.n + " orbit?";
            var po = parents.filter(function (p) { return p !== mo.par; });
            opts = pick(po, 3); opts.push(mo.par); ans = mo.par;
        } else {
            var four = pick(pool, 4);
            var big = four.reduce(function (a, b) { return b.dia > a.dia ? b : a; });
            var dup = four.some(function (b) { return b !== big && b.dia === big.dia; });
            if (four.length < 4 || dup) continue;
            q = "Which of these is the widest?";
            opts = four.map(function (b) { return b.n; }); ans = big.n;
        }
        // shuffle options; ensure answer is in them
        for (var i = opts.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)); var t = opts[i]; opts[i] = opts[j]; opts[j] = t; }
        if (opts.length !== 4 || new Set(opts).size !== 4 || opts.indexOf(ans) < 0) continue;
        out.push({ q: q, opts: opts, ans: opts.indexOf(ans) });
    }
    return out;
}
