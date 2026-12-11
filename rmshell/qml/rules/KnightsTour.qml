import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Make a knight visit every square of the board exactly once. The route is called a tour."),
        "",
        root.t("<b>The knight.</b> From any square it jumps in an L shape: two squares in one direction and one square sideways (or one and two). It jumps over whatever is in between. Up to eight moves are possible from the middle of the board, fewer from the edges."),
        "",
        root.t("<b>Playing.</b> Tap any square to place the knight there; the number 1 appears. Then tap one of the small blue dots, which mark the legal knight moves to unvisited squares. Each square you visit is numbered in order."),
        "",
        root.t("<b>Stuck.</b> If the knight has no unvisited square to jump to before the board is full, the tour fails. Tap Undo to step back one move at a time, or Restart."),
        "",
        root.t("<b>Hint.</b> Uses Warnsdorff's rule, a classic tour heuristic: move to the unvisited square that has the fewest onward moves left. The glowing square is that suggestion. Hints are counted, and the fewest hints for a finished tour is kept as your best."),
        "",
        root.t("<b>Sizes.</b> 5 × 5 to 8 × 8. Tap Size to change board size; the number of completed tours is kept per size."),
        "",
        root.t("<b>Tips.</b> Work the edges and corners early, because squares near the edge have few neighbours and are easy to strand. Leave the centre for last. On a 5 × 5 board a tour takes some trial and error, so do not be discouraged by early dead ends.")
    ].join("\n")
}
