import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Capture all of your opponent's pieces, or leave them with no legal move."),
        "",
        root.t("<b>Setup.</b> Each side has 12 men on the dark squares of the three rows nearest to it. White (you) moves first and always moves diagonally toward the top."),
        "",
        root.t("<b>Moves.</b> A man steps one square diagonally forward onto an empty dark square."),
        "",
        root.t("<b>Captures.</b> A piece jumps diagonally over an adjacent enemy piece onto the empty square directly beyond it, and the jumped piece is removed. Men may also capture backwards."),
        "",
        root.t("<b>Mandatory capture.</b> If any capture is available you must make one. If you have several captures to choose from, you pick any of them."),
        "",
        root.t("<b>Multi-jumps.</b> A jump must be continued for as long as another capture is available with the same piece. A piece may never jump the same enemy piece twice."),
        "",
        root.t("<b>Kings.</b> A man whose move ends on the far row is crowned with a king, shown by a crown. A man that only passes through the far row during a multi-jump is not crowned. Kings move and capture any distance along a diagonal, jumping over one enemy piece with empty squares beyond it."),
        "",
        root.t("<b>Draw.</b> If 40 moves each pass without a capture, the game is a draw."),
        "",
        root.t("<b>Controls.</b> Tap one of your pieces to select it; green dots show where it can go. For a multi-jump, tap each landing square in turn, and the last one completes the move. Level cycles Easy, Medium and Hard, where a harder level searches more moves ahead. Your win, loss and draw record is kept between visits."),
        "",
        root.t("<b>Tips.</b> Keep a few back-row men at home as long as you can, so the tablet has a hard time crowning a king. Pieces on the edge of the board cannot be jumped. Look for forced captures that pull an enemy piece into a trap, and trade pieces when you are ahead.")
    ].join("\n")
}
