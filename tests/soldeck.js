// Test helpers shared by the card solitaire tests: card numbers (suit * 13 + rank - 1, +64 face down), a seeded deck,
// and running a Stuck.js search (slice by slice, like the games do) to the end.
const face = (r, s) => s * 13 + r - 1
function lcg(seed) { let s = seed; return () => (s = (s * 1664525 + 1013904223) % 4294967296) / 4294967296 }
function shuffled(rnd) {
    const d = Array.from({ length: 52 }, (_, i) => i), r = rnd || Math.random
    for (let i = 51; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [d[i], d[j]] = [d[j], d[i]] }
    return d
}
// true when the piles hold exactly the 52 different cards (face ignored)
function isFullDeck(piles) {
    const seen = new Set()
    for (const p of piles) for (const v of p) seen.add(v & 63)
    return seen.size === 52 && piles.reduce((n, p) => n + p.length, 0) === 52
}
// runs the search in 25 ms slices; returns { result, worst: the slowest slice in ms }
function finish(s) {
    let worst = 0
    for (;;) { const t = Date.now(); const d = s.run(25); worst = Math.max(worst, Date.now() - t); if (d) break }
    return { result: s.result, worst }
}
module.exports = { face, lcg, shuffled, isFullDeck, finish }
