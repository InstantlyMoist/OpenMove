import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Place queens on the board so that no two queens attack each other."),
        "",
        root.t("<b>The queen.</b> A queen attacks every square in her row, her column and both diagonals, as far as the way is not blocked by another piece. So no two queens may share a row, a column or a diagonal."),
        "",
        root.t("<b>Playing.</b> Tap an empty square to place a queen. Tap a queen to remove it. A square attacked by another queen turns pink and its queen shows in red, so you can see clashes at once."),
        "",
        root.t("<b>Solved.</b> Place the full number of queens (one per row) with no red queens left. The board counts every different solution you find."),
        "",
        root.t("<b>Hint.</b> Removes any red clashes first. If the queens you have are still completable, a green square marks a safe spot in a row that is still empty. If not, undo a queen."),
        "",
        root.t("<b>Sizes.</b> 4 × 4 up to 10 × 10. Tap the board-size button to change. The known number of solutions is shown in the header, for example 92 for the classic 8 × 8 board."),
        "",
        root.t("<b>Tips.</b> Work row by row from one edge. Each placed queen rules out a whole row, column and two diagonals, so look for the square that leaves the most rows still open. On boards of 4 × 4 there are only two solutions, but on 8 × 8 there are 92, so do not be surprised if the first one you find is not the last.")
    ].join("\n")
}
