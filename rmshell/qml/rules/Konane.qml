import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Make the last jump. A player who has no legal jump on their turn loses."),
        "",
        root.t("<b>Setup.</b> The 8 x 8 board starts full, with black and white stones alternating like a chessboard. You are black and move first in the main game."),
        "",
        root.t("<b>Opening.</b> Black begins by removing one of the two black stones in the centre of the board, shown with blue rings. White then removes a white stone right next to the gap that was made. That leaves two empty squares, and the real game begins."),
        "",
        root.t("<b>Jumping.</b> A stone may jump over one adjacent enemy stone, moving in a straight line (up, down, left or right, never diagonally), into an empty square directly beyond it. The jumped stone is taken off the board. Each turn is one jump by one of your stones. Stones never move without jumping."),
        "",
        root.t("<b>Empty squares grow.</b> Every jump leaves two empty squares, where the jumper started and where the jumped stone was, while the landing square fills up. Plan your jumps so that you keep moves for later."),
        "",
        root.t("<b>Controls.</b> Tap one of your black stones to select it. Green dots show the squares it can jump to, and red rings mark the enemy stone that would be taken. Tap a green dot to jump. The last jump is shaded blue. Level cycles Easy, Medium and Hard, where Hard looks four half-moves ahead."),
        "",
        root.t("<b>Tips.</b> Count the jumps available to each side, not just the stones. Keeping a stone back as a reserve jumper can win the endgame. Avoid jumps that open up many new moves for the enemy, and look for jumps that leave the enemy with no move at all.")
    ].join("\n")
}
