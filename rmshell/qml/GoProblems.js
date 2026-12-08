.pragma library
// Life-and-death and capture problems for the Go app. Generated with a seeded search over small positions and
// checked with the rules engine in Go.js (each has at least one winning first move within `depth` plies).
// Diagram rows: X = black, O = white, . = empty. Black always plays first (to: 1).
//   goal "capture": black wins by taking every white stone.
//   goal "live":    black wins by making all its stones live (one group with two eyes).
var PROBLEMS = [
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". X . X O", ". . X O .", ". . . X .", ". . X . .", ". . . . ."] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: [". O . . . .", ". . O . . .", ". . X . . .", ". . . X . .", "X X X X . .", ". X X . . ."] },
    { n: 6, to: 1, goal: "capture", depth: 5, rows: [". . . . . .", ". . . . . .", ". . . . . .", ". . . . X O", ". . . X O O", ". . . . X O"] },
    { n: 5, to: 1, goal: "live", depth: 5, rows: [". X X X .", ". X X X .", ". X X . .", ". . O O .", ". . O O ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . O O", ". . X O O", ". . X X X", ". . . . .", ". . . . ."] },
    { n: 7, to: 1, goal: "live", depth: 5, rows: [". O X . X X .", "O O X X X . .", ". O X . . . .", "O . . . . . .", ". . . . . . .", ". . . . . . .", ". . . . . . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", ". . . . .", "O X . . .", "O O X . .", "X X X . ."] },
    { n: 7, to: 1, goal: "live", depth: 5, rows: ["X . . . . . .", ". X . . . . .", "X X X . . . .", ". X X . . . .", ". X . . . . .", ". O . . . . .", ". O O . . . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", ". . . . .", ". . . X .", ". X X O O", ". X X O O"] },
    { n: 5, to: 1, goal: "live", depth: 5, rows: [". . . . .", "O . . . .", "O O X . X", ". O X X X", ". . O X ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: ["O O X . .", "O O X . .", ". X X . .", ". X . . .", ". . . . ."] },
    { n: 5, to: 1, goal: "live", depth: 5, rows: [". . O . .", "O O X . .", ". . X . X", ". . X X .", ". . X X ."] },
    { n: 6, to: 1, goal: "capture", depth: 5, rows: [". . . . . .", ". . . . . .", ". . . . . .", ". . . X X .", ". . X X O .", ". . . X O O"] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: [". . . . . .", ". . . . O O", ". . . . O .", ". . X . X .", ". . . X . X", ". . . X X ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: ["O O O X .", ". O X X .", ". X . X .", ". . . . .", ". . . . ."] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: [". . . . X .", ". . . X X X", ". . . O X .", ". . O X . .", ". . . . . .", ". . . . . ."] },
    { n: 6, to: 1, goal: "capture", depth: 5, rows: [". . . . . .", ". . . . . .", ". . . X . .", ". . . . X .", ". . . X O X", ". . X O . O"] },
    { n: 5, to: 1, goal: "live", depth: 5, rows: [". . . . .", ". X O O .", ". X O . .", "X X . . .", "X . X . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: ["O O O . .", "X O X . .", ". X X X .", ". . . . .", ". . . . ."] },
    { n: 5, to: 1, goal: "live", depth: 5, rows: [". . . . .", ". . . O O", ". X . O .", ". . X X X", ". . . X ."] },
    { n: 6, to: 1, goal: "capture", depth: 5, rows: [". . . . . .", "X . . . . .", ". X . . . .", ". X . . . .", "X O X . . .", "O O . . . ."] },
    { n: 5, to: 1, goal: "live", depth: 5, rows: [". . X . X", ". X . X .", "X X X . O", ". X O . O", ". . O O ."] },
    { n: 6, to: 1, goal: "capture", depth: 5, rows: ["O O . . . .", "O O X . . .", "X X . X . .", ". . . . . .", ". . . . . .", ". . . . . ."] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: [". . . . . .", ". . . . . .", ". . . . . .", "O O . X X .", ". O . X . .", ". . X X X ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", ". . . . .", ". X . . .", "O O X . .", "O O X . ."] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: [". O . O . .", ". . O . . .", ". . . X . .", ". . . . X .", ". X X X X .", ". . . . X ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", ". . . . .", ". X X . .", ". X O X .", "X O O O ."] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: [". . X . . .", ". . X X X .", ". . O . X .", ". O . . . .", "O . . . . .", ". . . . . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", ". . . . .", ". . . X .", ". X X O O", ". . . X O"] },
    { n: 5, to: 1, goal: "live", depth: 5, rows: ["X . . . .", "X X X X .", ". X O . .", "O O . . .", ". O O . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . O", ". . X O O", ". X X X O", ". . . . X", ". . . . ."] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: [". X . . . .", ". X X X X .", ". . X . X .", ". O O . . .", "O . . . . .", ". . . . . ."] },
    { n: 6, to: 1, goal: "capture", depth: 5, rows: [". . . . . .", ". . . . . .", ". X . . . .", "X X X . . .", "O O X . . .", "O O . . . ."] },
    { n: 5, to: 1, goal: "live", depth: 5, rows: [". X . X .", ". X X . .", ". . X X .", ". . . O O", ". . . O ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", "X X . . .", "O X . . .", "O O X X .", "O . . . ."] },
    { n: 7, to: 1, goal: "live", depth: 5, rows: [". . . . . . .", ". . O . . . .", ". O O O . X .", ". . . . X X .", ". . . . X X X", ". . . . . X .", ". . . . . . X"] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", ". . . . .", ". X . . .", "O O X . .", "O X X X ."] },
    { n: 7, to: 1, goal: "live", depth: 5, rows: [". . . . . . .", ". O . . . . .", ". . O . . . .", "X X O . . . .", ". X X . . . .", ". X X . . . .", ". . . . . . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: ["X O O O .", ". X O X .", ". X X . .", ". . . . .", ". . . . ."] },
    { n: 5, to: 1, goal: "live", depth: 5, rows: [". O O O .", ". . O X .", "X X X X .", ". X . X .", ". . . . ."] },
    { n: 7, to: 1, goal: "capture", depth: 5, rows: [". . . . . . .", ". . . . . . .", ". . . . . . .", ". . . . . . .", ". X X . . . .", ". X O X . . .", "X O O . . . ."] },
    { n: 5, to: 1, goal: "live", depth: 5, rows: [". X . . .", ". X X X .", ". O O X .", ". . O . .", ". O O . ."] },
    { n: 6, to: 1, goal: "capture", depth: 5, rows: [". . . . . .", "X . . . . .", "O X . . . .", ". O X . . .", ". X . . . .", ". . . . . ."] },
    { n: 5, to: 1, goal: "live", depth: 5, rows: [". . O O .", ". X O . .", ". . X . .", "X X . X .", ". . X X ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", "O X . . .", "O O X . .", "X X X . .", ". . . . ."] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: [". . X X . .", ". X . X . .", ". . X X X .", ". . O O . .", ". . . O . .", ". . . . . ."] },
    { n: 6, to: 1, goal: "capture", depth: 5, rows: [". . . . . .", ". . . . . .", ". . X . . .", "X X . . . .", "O O X . . .", "O . . . . ."] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: ["O O O . . .", ". O O X X .", ". . . . X .", ". . . . X .", ". . . . X .", ". . . X X ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". X . . .", "O O X . .", "O X . . .", "X . . . .", "X . . . ."] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: [". . . . . .", ". . O O X .", ". . . O . X", ". . . X X .", ". . X X . X", ". . . X . ."] },
    { n: 6, to: 1, goal: "capture", depth: 5, rows: [". . . . O O", ". . X O O X", ". . . X X .", ". . . . . X", ". . . . . .", ". . . . . ."] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: ["O . . . X .", ". O X X X .", ". O O X X .", ". O . X . .", ". . . . . .", ". . . . . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", ". . . X .", ". . X X X", ". . X O O", ". . . O O"] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: [". . . . . .", ". . . O . .", ". . . . O .", ". . X X . O", ". . X X X .", ". X . X . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", ". . . X .", ". X X . .", ". O X . .", "O X . . ."] },
    { n: 7, to: 1, goal: "live", depth: 5, rows: [". X X X . . .", ". . X X . . .", ". X . X O . .", ". . X . O O .", ". . . . . O .", ". . . . . . .", ". . . . . . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", ". . . . .", ". X . X .", "X O X . .", "O O . . ."] },
    { n: 6, to: 1, goal: "live", depth: 5, rows: [". . . . X .", ". . X X X .", ". . O . X X", ". O . X . .", "O . . . . .", ". O O . . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", ". . . . .", ". X . . .", "O O X . .", "O X . . ."] },
    { n: 5, to: 1, goal: "live", depth: 5, rows: [". . X X .", "X X . X .", "X . . . .", "O O O . .", "O . O . ."] },
    { n: 7, to: 1, goal: "capture", depth: 5, rows: [". . . . . . .", ". . . . . . .", ". . . . . . .", "X . . . . . .", ". X . . . . .", "X O X . . . .", "O . . . . . ."] },
    { n: 7, to: 1, goal: "capture", depth: 5, rows: ["O O . . . . .", "X O X . . . .", ". X . . . . .", ". . X . . . .", ". X . . . . .", ". . . . . . .", ". . . . . . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . O", ". . X O O", ". . . X X", ". . . . .", ". . . . ."] },
    { n: 6, to: 1, goal: "capture", depth: 5, rows: [". . . . . .", ". . . . . .", ". . . . . .", ". . . . X .", ". . . X O .", ". . X O O O"] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . . . .", ". . . . .", ". . . X X", ". . X O O", ". X . O O"] },
    { n: 7, to: 1, goal: "capture", depth: 5, rows: [". . . . . . O", ". . . . X O X", ". . . . . X .", ". . . . . X X", ". . . . . . .", ". . . . . . .", ". . . . . . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: [". . X . .", ". . X . .", ". . . X .", ". . X O .", ". . X O O"] },
    { n: 6, to: 1, goal: "capture", depth: 5, rows: [". . . . . .", ". . . . . .", ". . . . . X", ". . . . X X", ". . . X O O", ". . . X . O"] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: ["O X . . .", ". O X . .", "X X . . .", ". . . . .", ". . . . ."] },
    { n: 5, to: 1, goal: "capture", depth: 5, rows: ["O O O X .", ". O X . .", ". X . . .", ". . . . .", ". . . . ."] }
]
// Board array for a problem (index = row * n + col, 0 empty, 1 black, 2 white).
function board(p) {
    var b = []
    for (var r = 0; r < p.rows.length; r++) {
        var cells = p.rows[r].split(" ")
        for (var c = 0; c < cells.length; c++) b.push(cells[c] === "X" ? 1 : cells[c] === "O" ? 2 : 0)
    }
    return b
}
if (typeof module !== "undefined") module.exports = { PROBLEMS: PROBLEMS, board: board }
