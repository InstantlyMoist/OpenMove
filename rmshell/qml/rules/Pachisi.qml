import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Pachisi is the old race game of India, played on a cross-shaped board. Bring all four of your tokens once round the board and home to the centre before anyone else does. With teams, you and your partner must bring all eight tokens home."),
        "",
        root.t("<b>The board.</b> Four arms, one for each seat. The squares round the outside form the ring of 52. Squares marked with a star are castles: a token on a castle can't be captured, and a token can't move onto a castle where another side's token stands (except when coming in from the yard, where tokens of different players may share the end square). Each arm's end square is a castle where that player's tokens come in. Your tokens go once round the ring anticlockwise, through the other arms and back past your own, and finish up your own arm's middle column to the centre. Nobody can capture a token in a middle column."),
        "",
        root.t("<b>Two sets of rules.</b> Choose them in Options. They take effect from the next game."),
        "",
        root.t("<b>Classic.</b> Every arm has three castles (its end square and two more). You throw six cowrie shells. The number that fall mouth up gives the throw: none = 25, one = 10, two to five = 2 to 5, all six = 6. A 6, a 10 or a 25 brings a token out of the yard onto your castle square (instead of moving a token) and gives you another throw. With any throw you may instead move a token that is already out. Capturing a token also gives another throw. A token reaches the centre with any throw that takes it there or further. This is a simplification: no throw is a 1, so an exact throw would often be impossible. Two tokens of one side on the same square (not a castle) make a block: it can't be captured, and opponents can't land on it or move past it."),
        "",
        root.t("<b>Simple.</b> Only the four arm end squares are castles. You throw one die. A 6 brings a token out onto your castle square (instead of moving a token) and gives you another throw. Any throw moves a token already out. A token needs the exact throw to reach the centre. There are no blocks. Capturing doesn't give another throw."),
        "",
        root.t("<b>Capturing.</b> If your token ends its move on a square (not a castle) that holds a token of another side, that token goes back to its yard. With teams you never capture your partner's tokens: they may share a square, which makes a block."),
        "",
        root.t("<b>Teams.</b> With 4 players and the Classic rules, you and the player opposite are partners. Once all your own tokens are home, you go on throwing and move your partner's tokens."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap <b>Throw</b>. In Classic the six shells are drawn, grey for mouth down, white with a slit for mouth up."),
        root.t("• Tokens that can move have a green ring. Tap one on the board, tap one in a yard to bring it out, or tap the Token 1 to 4 buttons. Small blue squares show where each token would land."),
        root.t("• If you can't move, tap <b>Pass</b>. A throw of 6, 10 or 25 still gives you another throw."),
        root.t("• <b>Hint</b> rings the token the computer would move, with the reason. Hints are counted."),
        root.t("• The amber square shows where the last move landed. A thick black frame marks the yard of the player whose turn it is."),
        root.t("• Wins and losses against the computer are kept in the corner. Pass-and-play games aren't counted."),
        "",
        root.t("<b>Options.</b>"),
        root.t("• <b>Rules:</b> Classic or Simple. <b>Players:</b> 2, 3 or 4 (two sit opposite each other). <b>Teams:</b> partners, only with 4 players and Classic (off by default). <b>Opponents:</b> the computer (Tablet, or Ada, Bram and Cees) or pass and play on one tablet (Player 1, Player 2 and so on). These apply from the next game."),
        root.t("• <b>Computer level:</b> Easy plays at random but likes captures and getting home. Normal captures, brings tokens out and avoids tokens that could be hit. Hard also weighs the real chance of being hit and makes blocks. <b>Computer speed:</b> how long it waits before each step."),
        root.t("• <b>Throw for me</b> (on by default) throws at the start of your turn. <b>Move for me when I have only one move</b> (on) plays it. <b>Pass for me when I have no move</b> (on) passes. <b>Show where each token lands</b> (on) draws the blue squares."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Keep tokens on castles while an opponent is close behind you, and let them come past."),
        root.t("• A block of two tokens is safe and holds the others up (Classic).")
    ].join("\n")
}
