// Harder benchmark for qml/Handwriting.js: held-out writing styles, stroke order changes, extra / missing small strokes,
// size 40-90 px, slant +-20 deg, per-sample jitter and uneven pen speed. Also measures context constraints on realistic
// Sudoku boards. Usage: node hw_bench.js [trials-per-style=40] [seed=7] [path/to/Handwriting.js]
const fs = require("fs"), path = require("path");
const file = process.argv[4] || path.join(__dirname, "../qml/Handwriting.js");
const src = fs.readFileSync(file, "utf8").replace(/^\.pragma library/m, "");
const HW = new Function(src + "; return { recognize: recognize, DEFS: DEFS, TEMPLATES: TEMPLATES, learnSample: typeof learnSample === 'function' ? learnSample : null, setPersonal: typeof setPersonal === 'function' ? setPersonal : null }")();
let seed = +(process.argv[3] || 7);
const rnd = () => (seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296;
const gauss = () => Math.sqrt(-2 * Math.log(rnd() + 1e-12)) * Math.cos(2 * Math.PI * rnd());
function arc(cx, cy, rx, ry, a0, a1) { const n = Math.max(3, Math.ceil(Math.abs(a1 - a0) / 12)), p = []; for (let i = 0; i <= n; i++) { const a = (a0 + (a1 - a0) * i / n) * Math.PI / 180; p.push([cx + rx * Math.cos(a), cy + ry * Math.sin(a)]) } return p }
const L = (...p) => p;
// held-out styles (not copies of the built-in templates): a few ways real people write each digit
const STYLES = {
  1: [[L([.3, .05], [.3, 1])], [L([.1, .25], [.35, 0], [.35, 1]), L([.1, 1], [.6, 1])], [L([.15, .3], [.4, 0], [.4, 1])]],
  2: [[arc(.3, .27, .27, .27, 190, 390).concat(L([.55, .5], [.03, 1], [.62, 1]))], [arc(.3, .27, .27, .27, 180, 400).concat(L([.05, 1], [.65, 1]))]],
  3: [[arc(.28, .25, .25, .25, -160, 100).concat(arc(.28, .75, .3, .25, -100, 160))], [L([0, 0], [.55, 0], [.25, .4]).concat(arc(.28, .72, .3, .3, -90, 150))]],
  4: [[L([.5, 0], [0, .7], [.7, .7]), L([.5, .2], [.5, 1])], [L([0, 0], [0, .6], [.6, .6]), L([.55, 0], [.55, 1])], [L([.5, 0], [.5, 1]), L([.05, 0], [.05, .6], [.7, .6])]],
  5: [[L([.55, 0], [.1, 0], [.05, .45]).concat(arc(.28, .7, .3, .3, -100, 160))], [L([.1, 0], [.05, .45]).concat(arc(.28, .7, .3, .3, -100, 160)), L([.1, 0], [.55, 0])]],
  6: [[arc(.3, .72, .27, .28, 180, 540).concat(L([.03, .72], [.1, .3], [.45, 0]))], [L([.45, .05], [.1, .5], [.05, .75]).concat(arc(.3, .72, .27, .28, 170, 530))]],
  7: [[L([0, 0], [.6, 0], [.25, 1])], [L([0, 0], [.6, 0], [.15, 1]), L([.15, .5], [.45, .5])], [L([.05, .1], [.05, 0], [.6, 0], [.2, 1])]],
  8: [[arc(.3, .25, .24, .25, 90, 450).concat(arc(.3, .75, .28, .25, -90, 270))], [L([.5, .1], [.1, .4], [.5, .65], [.3, 1], [.05, .7], [.5, .35], [.3, 0], [.08, .15])]],
  9: [[arc(.3, .28, .27, .28, 0, 360).concat(L([.57, .28], [.5, .65], [.25, 1]))], [arc(.3, .28, .27, .28, 0, 360), L([.57, .28], [.57, 1])], [arc(.3, .28, .27, .28, 20, 380).concat(L([.57, .3], [.57, .6], [.4, 1]))]]
};
function densify(st, step) { const out = []; for (let i = 1; i < st.length; i++) { const a = st[i - 1], b = st[i], d = Math.hypot(b[0] - a[0], b[1] - a[1]), n = Math.max(1, Math.round(d / step)); for (let k = 0; k < n; k++) out.push([a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n]) } out.push(st[st.length - 1]); return out }
// returns pixel strokes of one handwritten sample
function sample(strokes, o) {
  o = o || {};
  const size = o.size || 40 + rnd() * 50, slant = (rnd() * 2 - 1) * 20 * Math.PI / 180, rot = (rnd() * 2 - 1) * 10 * Math.PI / 180;
  const sx = 0.8 + rnd() * 0.4, sy = 0.9 + rnd() * 0.2, jit = 0.012 + rnd() * 0.012;
  let st = strokes.map(s => s.slice());
  if (rnd() < 0.3) st.sort(() => rnd() - 0.5);                              // stroke order
  st = st.map(s => rnd() < 0.2 ? s.slice().reverse() : s);                  // direction
  if (st.length > 1 && rnd() < 0.15) st.pop();                              // missing small stroke (cross bar, tail)
  if (rnd() < 0.15) { const x = rnd() * .7, y = rnd() * 1.1; st.push([[x, y], [x + 0.03, y + 0.04]]) }   // stray tick
  return st.map(s => {
    const ph = rnd() * 6.28, amp = 0.02 + rnd() * 0.03;
    const d = densify(s, 0.02), out = []; let acc = 0;
    for (let i = 0; i < d.length; i++) {                                   // uneven pen speed: skip a random number of samples
      acc += 0.4 + rnd() * 1.6; if (acc < 1 && i < d.length - 1) continue; acc = 0;
      let x = d[i][0], y = d[i][1];
      x += gauss() * jit + amp * Math.sin(ph + i * 0.15); y += gauss() * jit + amp * Math.cos(ph + i * 0.13);
      x = (x - .3) * sx + (y - .5) * Math.tan(slant); y = (y - .5) * sy;
      const c = Math.cos(rot), sn = Math.sin(rot);
      out.push({ x: 60 + size * (x * c - y * sn), y: 50 + size * (x * sn + y * c) });
    }
    return out;
  });
}
// a Sudoku-like board context for cell i: the digits already in its row/column/box, from a random valid-ish grid
function legalSet(grid, i) {
  const r = Math.floor(i / 9), c = i % 9, used = {};
  for (let k = 0; k < 9; k++) { used[grid[r * 9 + k]] = 1; used[grid[k * 9 + c]] = 1 }
  const br = r - r % 3, bc = c - c % 3;
  for (let y = 0; y < 3; y++) for (let x = 0; x < 3; x++) used[grid[(br + y) * 9 + bc + x]] = 1;
  return "123456789".split("").filter(d => !used[d]).join("");
}
module.exports = { sample, STYLES, rnd, gauss, HW, legalSet };
if (require.main === module) {
  const trials = +(process.argv[2] || 40), D = "123456789".split("");
  const per = {}, conf = {}; let ok = 0, tot = 0, calls = 0;
  const t0 = Date.now();
  D.forEach(c => { per[c] = [0, 0]; STYLES[c].forEach(sty => { for (let t = 0; t < trials; t++) {
    const r = HW.recognize(sample(sty), 800, true).ch; calls++; per[c][1]++; tot++;
    if (r === c) { ok++; per[c][0]++ } else { const k = c + "->" + (r || "?"); conf[k] = (conf[k] || 0) + 1 } } }) });
  console.log("hard benchmark, digits 1-9, held-out styles: " + (100 * ok / tot).toFixed(1) + "% (" + ok + "/" + tot + "), " + ((Date.now() - t0) / calls).toFixed(2) + " ms/call (node)");
  console.log("per digit:", D.map(c => c + " " + (100 * per[c][0] / per[c][1]).toFixed(0) + "%").join(", "));
  console.log("top confusions:", Object.entries(conf).sort((a, b) => b[1] - a[1]).slice(0, 12).map(e => e.join(":")).join(" "));

  // ── context constraints: write the solution digit into random empty cells of realistic partly-solved boards ──
  const { load } = require("../../tests/run.js"), Sudoku = load("Sudoku");
  const penSrc = fs.readFileSync(path.join(path.dirname(file), "SudokuPen.js"), "utf8").replace(/^\.pragma.*$/m, "").replace(/^\.import.*$/m, "");
  const Pen = new Function("HW", penSrc + "; return { classify: classify, legalDigits: legalDigits, settleDelay: settleDelay }")(HW);
  const sty = (c) => STYLES[c][Math.floor(rnd() * STYLES[c].length)];
  let plain = 0, ctx = 0, n = 0, early = 0, earlyBad = 0, one = 0, ms = [];
  const nb = +(process.env.BOARDS || 12);
  for (let b = 0; b < nb; b++) {
    const g = Sudoku.generate([40, 32, 27][b % 3]);
    const board = g.puz.slice();
    for (let i = 0; i < 81; i++) if (!board[i] && rnd() < 0.35) board[i] = g.sol[i];       // part-filled by the user
    const empties = []; for (let i = 0; i < 81; i++) if (!board[i]) empties.push(i);
    for (let k = 0; k < 14 && k < empties.length; k++) {
      const i = empties[Math.floor(rnd() * empties.length)], want = String(g.sol[i]);
      const strokes = sample(sty(want), { size: 40 + rnd() * 25 }), allowed = Pen.legalDigits(board, i);
      n++;
      if (HW.recognize(strokes, 800, true).ch === want) plain++;
      const t0 = Date.now();
      if (HW.recognize(strokes, 800, true, { allowed }).ch === want) ctx++;
      ms.push(Date.now() - t0);
      if (strokes.length === 1) { one++; const d = Pen.settleDelay(strokes, 94, { allowed }); if (d === 0) { early++; if (Pen.classify(strokes, 94, { allowed }).v !== +want) earlyBad++ } }
    }
  }
  console.log("sudoku boards (" + nb + " boards, " + n + " cells): without constraints " + (100 * plain / n).toFixed(1) + "%, with legal-digit constraint " + (100 * ctx / n).toFixed(1) + "%");
  console.log("early finish on pen lift: " + early + "/" + one + " single-stroke samples decided at once, wrong among those: " + earlyBad);
  // lift -> result: 0 ms wait for early ones else 350 ms wait, plus recognition time (node ms x10 for the tablet estimate)
  const rec = ms.sort((a, b) => a - b)[Math.floor(ms.length / 2)], frac = early / one;
  console.log("median lift-to-result (all strokes): new " + (frac >= 0.5 ? "0" : "350") + " ms wait (" + (100 * frac).toFixed(0) + "% of single-stroke digits finish at once, rest wait 350) + recognition " + rec + " ms node (~" + rec * 10 + " ms tablet); old: 600 ms wait for every digit");
  if (HW.learnSample) {   // one person's idiosyncratic style per digit (the last listed), taught with 3 samples each
    const quirky = (c) => STYLES[c][0].map(s => densify(s, 0.05).map(([x, y]) => [x + 0.3 * Math.sin(4 * y + +c), y + 0.18 * Math.sin(5 * x + +c)]));
    const test = () => { let o = 0, t = 0; for (const c of "123456789") { const sty = quirky(c); for (let k = 0; k < 30; k++) { t++; if (HW.recognize(sample(sty), 800, true).ch === c) o++ } } return 100 * o / t };
    const base = test(); let store = {};
    for (const c of "123456789") for (let k = 0; k < 3; k++) store = HW.learnSample(store, c, sample(quirky(c), { size: 300 }));
    HW.setPersonal(store); const taught = test(); HW.setPersonal({});
    console.log("personal templates (3 samples per digit, one quirky writer): " + base.toFixed(1) + "% -> " + taught.toFixed(1) + "%");
  }
}
