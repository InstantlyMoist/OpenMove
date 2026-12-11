import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Ultimate noughts and crosses (ultimate tic-tac-toe) is normal noughts and crosses played on a grid of nine small boards. Win three small boards in a row on the big board."),
        "",
        root.t("<b>Setup.</b> The big board is a 3 by 3 grid. Each cell of it is a small 3 by 3 noughts and crosses board. You are X (blue) and always start. The tablet is O (red)."),
        "",
        root.t("<b>The twist: where you play.</b> The position of your move inside its small board decides which small board your opponent must play in next. If you put your X in the top-right cell of any small board, the opponent must play their next move in the top-right small board of the big grid. And so on, for all nine positions."),
        "",
        root.t("<b>Winning a small board.</b> Get three of your marks in a row (across, down or diagonal) inside a small board. That board is then won: it is shown filled with a big X or O, and no more moves can be played in it. If a small board fills up with no winner, it is dead and counts for nobody."),
        "",
        root.t("<b>Sent to a closed board.</b> If you are sent to a small board that is already won or full, you may play in <i>any</i> open small board instead."),
        "",
        root.t("<b>Winning the game.</b> Win three small boards in a row on the big board (across, down or diagonal). If all boards are decided and nobody has a line, the game is drawn."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• The small board you must play in is shaded amber and outlined. Small grey dots mark every cell you may choose. If every open board is amber, you may play anywhere."),
        root.t("• Tap a cell to place your X. The tablet answers after a moment, and a short black bar under a mark shows the last move."),
        root.t("• The line at the top says where you have to play next."),
        root.t("• Tap Easy / Normal / Hard to change how long the tablet thinks. <b>New game</b> restarts. Wins, losses and draws are kept."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Don't just win small boards: think about where each move sends your opponent. Sending them to a board where you are about to win is a strong move."),
        root.t("• The centre small board and centre cells are strongest."),
        root.t("• Avoid sending the opponent to a board where they can make three in a row."),
        root.t("• Sometimes it is worth giving up a small board to get the free choice of any board later.")
    ].join("\n")
}
