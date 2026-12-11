import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Checkmate the enemy king: attack it so that it can't escape, block or capture the attacker. If a player has no legal move at all, that player loses."),
        "",
        root.t("<b>Setup.</b> The board has 9 x 9 squares. You are Sente, the side at the bottom, and you move first. The tablet (or the second player) is Gote, at the top. Each side has a king, a gold, two silvers, two knights, two lances, a rook, a bishop and nine pawns."),
        "",
        root.t("<b>Moves.</b> Pieces move in their own direction, one turn at a time:"),
        root.t("• King: one square in any direction."),
        root.t("• Gold: forward, diagonally forward, sideways or straight back."),
        root.t("• Silver: forward, diagonally forward or diagonally back."),
        root.t("• Knight: two squares forward and one to the side. It can jump over pieces."),
        root.t("• Lance: any number of squares straight forward."),
        root.t("• Rook: any number of squares straight in any direction."),
        root.t("• Bishop: any number of squares diagonally."),
        root.t("• Pawn: one square straight forward."),
        "",
        root.t("<b>Captures.</b> A piece takes an enemy piece by moving onto its square. The captured piece goes into your hand, and it is yours from then on."),
        "",
        root.t("<b>Drops.</b> Instead of moving a piece, you may put a piece from your hand onto any empty square. Tap the piece in your hand, then an empty square. You can't drop a pawn on a file where you already have an unpromoted pawn, and you can't drop a pawn to give checkmate."),
        "",
        root.t("<b>Promotion.</b> Pieces in the three rows nearest the enemy (the promotion zone) can promote when they move into, out of or within it. Choose Promote or Don't promote. A promoted rook is a dragon (+R), a bishop becomes a horse (+B), and the others move like gold. Promotion is forced when a pawn or lance would be stuck on the last row, or a knight on the last two rows."),
        "",
        root.t("<b>Draws.</b> If the same position appears four times, the game is a draw."),
        "",
        root.t("<b>Controls.</b> Tap a piece to see where it can go: green dots are empty squares, red rings are captures. The last move is shaded. Undo steps back a move (against the tablet, both its move and yours). Flip board turns the board round. Level sets how hard the tablet thinks.")
    ].join("\n")
}
