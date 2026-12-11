import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Checkmate the opponent's king: attack it so that it cannot escape, block or capture the attacker. You play White (bottom) against the computer's Black."),
        "",
        root.t("<b>Setup.</b> Each side has 16 pieces: a king, a queen, two rooks, two bishops, two knights and eight pawns. White moves first, then players alternate."),
        "",
        root.t("<b>How pieces move.</b>"),
        root.t("• King: one square any direction."),
        root.t("• Queen: any number of squares in a straight line or diagonal."),
        root.t("• Rook: any number of squares along a rank or file."),
        root.t("• Bishop: any number of squares diagonally."),
        root.t("• Knight: an \"L\" - two squares one way and one at right angles. It jumps over pieces."),
        root.t("• Pawn: forward one square (two from its starting square), captures one square diagonally forward."),
        root.t("You capture by moving onto an enemy piece. You cannot jump over pieces (except knights)."),
        "",
        root.t("<b>Special moves.</b>"),
        root.t("• <b>Castling:</b> the king moves two squares toward a rook and the rook jumps over it, if neither has moved, the squares between are empty and the king is not in check and does not pass through or land in check."),
        root.t("• <b>En passant:</b> a pawn that just advanced two squares can be captured by an adjacent enemy pawn as if it had moved one square."),
        root.t("• <b>Promotion:</b> a pawn reaching the far rank becomes a piece (here always a queen automatically)."),
        "",
        root.t("<b>Check and ending.</b> A king under attack is in check and you must resolve it. You may never make a move that leaves your own king in check. <b>Checkmate</b> wins. <b>Stalemate</b> (no legal move but not in check) is a draw. This app does not detect other draws (repetition, 50-move rule, insufficient material)."),
        "",
        root.t("<b>How to play here.</b> Tap one of your pieces; dots mark where it can legally go (rings mark captures). Tap a dot to move. Castle by tapping the king and then the square two away; en passant and promotion happen automatically. The computer replies after \"Thinking...\". The last move is highlighted. Captured pieces and material lead appear above and below the board. Buttons: \"New game\", \"Undo\" (takes back your move and the computer's reply) and \"Level\" (Easy, Medium, Hard). The game is saved automatically."),
        "",
        root.t("<b>Tips.</b> Develop knights and bishops, castle early, control the centre, keep your king safe, and do not leave pieces undefended. Before moving, ask what the opponent threatens."),
        "",
        root.t("<b>Levels.</b> Easy, Medium and Hard use the small built-in engine. The next four use Stockfish, one of the strongest chess programs in the world, running on the tablet: Club 1400, Strong 1900 and Master 2400 play at roughly that rating, and Stockfish plays at full strength (about 4 seconds a move, far beyond any human). Tap the level button to cycle through them.")
    ].join("\n")
}
