import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Fill every square with a diagonal, \\ or /, so that the numbers are right and the diagonals never close a loop."),
        "",
        root.t("<b>Numbers.</b> A number sits on a corner where squares meet. It says how many diagonals touch that point: 0 to 4 in the middle of the board, at most 2 on an edge and at most 1 in a corner. A point with no number can have any count."),
        "",
        root.t("<b>No loops.</b> The diagonals may not join up into a closed shape of any size, not even the smallest diamond of four."),
        "",
        root.t("<b>Controls.</b> Tap a square to cycle \\ → / → empty. With the pen, draw a stroke in a square: from top-left to bottom-right makes \\, from top-right to bottom-left makes /, a scribble clears it, and a dot works like a tap. Undo takes back the last move."),
        "",
        root.t("<b>Marks.</b> A number turns grey when its point has all its diagonals and every square around it is filled. A diagonal on a loop turns red."),
        "",
        root.t("<b>Options.</b> Size (5 × 5, 8 × 8, 10 × 10) and Difficulty (Easy, Medium, Hard) apply from the next puzzle. Easy puzzles can be solved by counting alone; Medium also needs the no-loop rule; Hard may need careful lookahead. Show loops paints loops red as you draw. Dim met numbers greys a number once it is done. Auto-fill forced cells fills what a single number forces (0s, 4s, edge and corner numbers, and numbers your marks have met), except the square you just played. Show mistakes marks diagonals that differ from the solution and numbers that cannot be met any more. Pen input follows the Pen setting for games."),
        "",
        root.t("<b>Tips.</b> Start with the 0s and 4s, and the 1s in corners (the one square must touch) and 2s on edges (both squares touch). When a number has all its diagonals, the other squares around it point away. When one diagonal would close a loop, the other one goes there.")
    ].join("\n")
}
