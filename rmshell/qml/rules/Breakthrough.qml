import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Be the first to get a pawn onto the far row, the row where the enemy started. You can also win by capturing every enemy pawn, or by leaving the enemy with no legal move."),
        "",
        root.t("<b>Setup.</b> Each side has 16 pawns on the two rows nearest to it on the 8x8 board. You play white from the bottom and move first, moving toward the top. The tablet plays black from the top."),
        "",
        root.t("<b>Moves.</b> Each turn you move exactly one pawn one square forward. A pawn can:"),
        root.t("• step straight forward onto an empty square, or"),
        root.t("• step diagonally forward onto an empty square, or"),
        root.t("• step diagonally forward onto an enemy pawn, capturing it."),
        "",
        root.t("Pawns never move sideways or backwards, and there is no jumping. A pawn can't capture straight ahead."),
        "",
        root.t("<b>Winning.</b> The moment a pawn reaches the far row, its owner wins at once. If you take the last enemy pawn, or the enemy can't make a move on its turn, you win too."),
        "",
        root.t("<b>Controls.</b> Tap one of your pawns to select it. Green dots show squares it can step to, and red rings show enemy pawns it can capture. Tap a target to move. Level cycles Easy, Medium and Hard, where Hard looks four half-moves ahead."),
        "",
        root.t("<b>Tips.</b> A pawn that is one step from the far row with no enemy pawn able to capture it is almost unstoppable. Advance in pairs, so that a pawn can recapture if an enemy captures one of yours. Keep an eye on the squares diagonally in front of your pawns: the enemy can capture there. Trading pawns is often good for whoever is closer to breaking through.")
    ].join("\n")
}
