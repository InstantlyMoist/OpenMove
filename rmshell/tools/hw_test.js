// Accuracy test for qml/Handwriting.js: synthetic variations of the templates
// (letters and digits are recognised in separate modes, as in the pad) (noise, anisotropic scale, rotation, shear, resampling density). Usage: node hw_test.js [trials-per-template] [seed] [char-height-px] [jitter, fraction of height]
const fs = require("fs"), path = require("path");
const src = fs.readFileSync(path.join(__dirname, "../qml/Handwriting.js"), "utf8").replace(/^\.pragma library/m, "");
const HW = new Function(src + "; return { recognize, DEFS, TEMPLATES }")();
const SIZE = +(process.argv[4] || 300);          // character height in px (sudoku cell: ~65)
let seed = +(process.argv[3] || 1);
const rnd = () => (seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296;
const gauss = () => Math.sqrt(-2 * Math.log(rnd() + 1e-12)) * Math.cos(2 * Math.PI * rnd());
function densify(st, step) {          // resample a stroke to roughly even spacing
    const out = [];
    for (let i = 1; i < st.length; i++) {
        const a = st[i - 1], b = st[i], d = Math.hypot(b[0] - a[0], b[1] - a[1]), n = Math.max(1, Math.round(d / step));
        for (let k = 0; k < n; k++) out.push([a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n]);
    }
    out.push(st[st.length - 1]);
    return out;
}
function vary(strokes, noise, rot, scl, shear) {
    const th = (rnd() * 2 - 1) * rot * Math.PI / 180, sx = 1 + (rnd() * 2 - 1) * scl, sy = 1 + (rnd() * 2 - 1) * scl, sh = (rnd() * 2 - 1) * shear;
    const S = SIZE, ox = 2 * SIZE / 3 + rnd() * SIZE / 3, oy = SIZE / 3 + rnd() * SIZE / 3, step = 0.03 + rnd() * 0.05;
    return strokes.map(st => densify(st, step).map(([x, y]) => {
        x += gauss() * noise; y += gauss() * noise;       // per-point jitter
        x = (x - .3) * sx + (y - .5) * sh; y = (y - .5) * sy;
        const c = Math.cos(th), s = Math.sin(th);
        return { x: ox + S * (x * c - y * s), y: oy + S * (x * s + y * c) };
    }));
}
const trials = +(process.argv[2] || 30), noise = +(process.argv[5] || 0.02), rot = 15, scl = 0.2, shear = 0.15;
const seen = new Set(), chars = [];
HW.DEFS.forEach(d => { if (!seen.has(d[0])) { seen.add(d[0]); chars.push(d[0]); } });
let ok = 0, tot = 0; const conf = {}, per = {};
HW.DEFS.forEach(d => {
    for (let t = 0; t < trials; t++) {
        const r = HW.recognize(vary(d[1], noise, rot, scl, shear), 800, d[0] >= "0" && d[0] <= "9").ch;
        tot++; per[d[0]] = per[d[0]] || [0, 0]; per[d[0]][1]++;
        if (r === d[0]) { ok++; per[d[0]][0]++; } else { const k = d[0] + "->" + (r || "?"); conf[k] = (conf[k] || 0) + 1; }
    }
});
console.log("accuracy " + (100 * ok / tot).toFixed(1) + "% (" + ok + "/" + tot + "), noise " + noise + " rot +-" + rot + " scale +-" + scl * 100 + "% shear +-" + shear);
console.log("worst chars:", chars.map(c => [c, per[c][0] / per[c][1]]).filter(x => x[1] < 0.9).map(x => x[0] + " " + (100 * x[1]).toFixed(0) + "%").join(", ") || "none below 90%");
console.log("top confusions:", Object.entries(conf).sort((a, b) => b[1] - a[1]).slice(0, 12).map(e => e.join(":")).join(" "));
const D9 = "123456789".split("");
console.log("digits 1-9 (char height " + SIZE + " px):", D9.map(c => c + " " + (100 * per[c][0] / per[c][1]).toFixed(0) + "%").join(", "), "overall " + (100 * D9.reduce((a, c) => a + per[c][0], 0) / D9.reduce((a, c) => a + per[c][1], 0)).toFixed(1) + "%");
