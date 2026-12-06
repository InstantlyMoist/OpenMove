.pragma library
// TriPeaks geometry: 28 cards, rows of 3, 6, 9, 10. x in card-width units (0..9).
function layout() {
    var cards = [], p, c
    for (p = 0; p < 3; p++) cards.push({ row: 0, x: 3 * p + 1.5 })
    for (p = 0; p < 3; p++) { cards.push({ row: 1, x: 3 * p + 1 }); cards.push({ row: 1, x: 3 * p + 2 }) }
    for (p = 0; p < 3; p++) for (c = 0; c < 3; c++) cards.push({ row: 2, x: 3 * p + 0.5 + c })
    for (c = 0; c < 10; c++) cards.push({ row: 3, x: c })
    cards.forEach(function(a, i) {
        a.covers = []
        cards.forEach(function(b, j) { if (b.row === a.row + 1 && Math.abs(b.x - a.x) === 0.5) a.covers.push(j) })
    })
    return cards
}
function adjacent(a, b) { var d = Math.abs(a - b); return d === 1 || d === 12 }
