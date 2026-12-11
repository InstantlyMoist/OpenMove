import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Capture all of the opponent's pieces or block them so they cannot move. This is international draughts (Dammen) on a 10x10 board. You are White (at the bottom); the tablet plays Black."),
        "",
        root.t("<b>Setup.</b> Each side has 20 pieces on the dark squares of the four rows nearest to them. White moves first."),
        "",
        root.t("<b>Moves.</b>"),
        root.t("• A man moves one square diagonally forward onto an empty dark square."),
        root.t("• A man captures by jumping over an adjacent enemy piece diagonally, <b>forwards or backwards</b>, landing on the empty square directly beyond. Several jumps can be chained in one move; captured pieces are removed after the whole move."),
        root.t("• <b>Capturing is compulsory.</b> If you can capture you must, and you must choose the sequence that captures the <b>most</b> pieces."),
        root.t("• A man reaching the far row at the <b>end of its move</b> becomes a king (marked with a crown). If it only passes through the row during a capture and can continue capturing, it does not promote."),
        root.t("• A <b>king</b> (\"flying king\") moves any distance diagonally over empty squares and captures at a distance: it may jump an enemy piece with any number of empty squares before it, and land on any empty square beyond it."),
        root.t("• A piece may not be jumped twice in one capture."),
        "",
        root.t("<b>Winning.</b> The player who has no pieces or no legal move loses. This app has no draw rule."),
        "",
        root.t("<b>How to play here.</b> Tap one of your pieces, then tap a dot marking its destination. When a capture is available the message says \"You must capture\" and only pieces able to make the biggest capture can be selected; tap the final landing square of the chosen sequence. The tablet answers after \"Thinking...\". The count of pieces left for each side is shown above the board and the last move is highlighted. Buttons: \"Level\" (Easy, Medium, Hard) and \"New game\". The game is saved automatically."),
        "",
        root.t("<b>Tips.</b> Keep your pieces together, control the centre, and watch for forced captures that set up multi-piece jumps for you. Getting a king is very powerful.")
    ].join("\n")
}
