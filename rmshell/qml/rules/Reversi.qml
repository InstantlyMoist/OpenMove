import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Have more discs of your colour than the opponent when the board is full or neither player can move."),
        "",
        root.t("<b>Setup.</b> An 8x8 board with four discs in the centre, two for each player in a diagonal pattern. You play black and move first; the tablet plays white."),
        "",
        root.t("<b>Turn.</b> Place one disc on an empty square so that it <b>outflanks</b> at least one line of the opponent's discs: that is, in a straight line (horizontal, vertical or diagonal) from your new disc there is one or more consecutive opponent discs, followed by one of your own discs. All outflanked discs flip to your colour. A move may flip lines in several directions at once."),
        "",
        root.t("<b>Passing.</b> If you have no legal move your turn is skipped. When neither player can move the game ends."),
        "",
        root.t("<b>Winning.</b> Whoever has more discs wins; equal counts are a draw."),
        "",
        root.t("<b>How to play here.</b> Yellow dots show every square where you may play. Tap one to place your disc; flips happen instantly. The tablet then thinks and moves. Scores are shown above the board. If a player has to pass it is skipped automatically. \"New game\" restarts at any time."),
        "",
        root.t("<b>Tips.</b> Corners cannot be flipped, so take them. Avoid the squares next to corners early. Having fewer discs in the middle game, but more choices, is often better.")
    ].join("\n")
}
