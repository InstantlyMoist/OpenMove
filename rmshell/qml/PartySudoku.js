.pragma library
// Co-op sudoku for several tablets. Everyone works on one puzzle; the host checks each entry against the
// solution and shows who filled each square. The puzzle comes from Sudoku.js (generate). Pure: no Qt, no root.

// puz, sol: 81-number arrays from Sudoku.generate (puz has 0 for empty squares).
function create(puz, sol, ids) {
    var scores = {}, wrong = {}
    ids.forEach(function (id) { scores[id] = 0; wrong[id] = 0 })
    var owner = []
    for (var i = 0; i < 81; i++) owner.push(puz[i] ? "given" : "")
    return { puz: puz.slice(), sol: sol.slice(), grid: puz.slice(), owner: owner, scores: scores, wrong: wrong, order: ids.slice() }
}

// A player fills square i with value v (1-9). Only empty squares take a value. Returns { ok, correct, error }.
function fill(state, id, i, v) {
    // t: "No such square."
    if (!(i >= 0 && i < 81)) return { ok: false, error: "No such square." }
    // t: "Pick a number from 1 to 9."
    if (!(v >= 1 && v <= 9)) return { ok: false, error: "Pick a number from 1 to 9." }
    // t: "That square was given."
    if (state.puz[i]) return { ok: false, error: "That square was given." }
    // t: "Someone has already filled that square."
    if (state.grid[i]) return { ok: false, error: "Someone has already filled that square." }
    if (v === state.sol[i]) {
        state.grid[i] = v
        state.owner[i] = id
        state.scores[id] = (state.scores[id] || 0) + 1
        return { ok: true, correct: true }
    }
    state.wrong[id] = (state.wrong[id] || 0) + 1
    // t: "That number does not fit there."
    return { ok: false, correct: false, error: "That number does not fit there." }
}

function done(state) {
    for (var i = 0; i < 81; i++) if (state.grid[i] !== state.sol[i]) return false
    return true
}

// Everything the table may see: the grid, who filled what, and the scores.
function publicView(state) {
    return { grid: state.grid.slice(), owner: state.owner.slice(), puz: state.puz.slice(), scores: Object.assign({}, state.scores),
        wrong: Object.assign({}, state.wrong), order: state.order.slice(), done: done(state) }
}

if (typeof module !== "undefined") module.exports = { create: create, fill: fill, done: done, publicView: publicView }
