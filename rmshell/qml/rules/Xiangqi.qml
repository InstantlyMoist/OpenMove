import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Checkmate the enemy general (the king): it is in check and has no way out. Pieces move onto the points where the lines cross, not into the squares."),
        "",
        root.t("<b>Setup.</b> You are Red, at the bottom, and you move first. The tablet (or the second player) is Black, at the top. Each side has a general, two advisors, two elephants, two horses, two chariots, two cannons and five soldiers."),
        "",
        root.t("<b>Palace.</b> The general and the advisors stay inside the 3 x 3 palace, marked with crossed diagonals. The general moves one point straight. An advisor moves one point diagonally."),
        "",
        root.t("<b>Elephants.</b> Two points diagonally, and never across the river. An elephant can't jump: the point in the middle must be empty."),
        "",
        root.t("<b>Horses.</b> One point straight and then one point to the side, like a knight in chess. The horse is blocked if the point next to it in the direction of the move is occupied."),
        "",
        root.t("<b>Chariots.</b> Any number of points straight in any direction, as long as nothing is in the way."),
        "",
        root.t("<b>Cannons.</b> Move like a chariot without capturing. To capture, a cannon must jump over exactly one piece (the screen) to the enemy piece beyond it."),
        "",
        root.t("<b>Soldiers.</b> One point straight forward. After crossing the river they can also move one point sideways. They never move backwards."),
        "",
        root.t("<b>Capturing.</b> You take an enemy piece by moving onto its point, as in the normal moves above."),
        "",
        root.t("<b>The generals can't face.</b> If the two generals are on one file with nothing between them, that is illegal. A move that opens such a file is also illegal."),
        "",
        root.t("<b>Losing.</b> You lose if your general is checkmated, or if you have no legal move at all (stalemate also loses here). Three repetitions of the same position is a draw."),
        "",
        root.t("<b>Controls.</b> Tap one of your pieces to see where it can go: green dots are empty points, red rings are captures. The last move is shaded. Undo steps back a move (against the tablet, both its move and yours). Flip board turns the board round. Level sets how hard the tablet thinks.")
    ].join("\n")
}
