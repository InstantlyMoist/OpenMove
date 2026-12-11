import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Complete more boxes than your opponent."),
        "",
        root.t("<b>Setup.</b> A grid of 5x5 boxes marked by a 6x6 lattice of dots. Players take turns; you are blue and move first, the tablet is red."),
        "",
        root.t("<b>Turn.</b> Draw one line between two neighbouring dots (horizontal or vertical). If your line completes the fourth side of a box, that box becomes yours and you <b>must take another turn</b>. Otherwise play passes to the other player."),
        "",
        root.t("<b>Winning.</b> When all lines are drawn, the player with more boxes wins. With 25 boxes a tie cannot happen."),
        "",
        root.t("<b>How to play here.</b> Tap near the gap between two dots to draw a line. Completed boxes are filled with your colour and marked Y (you) or T (tablet). If you complete a box the message reminds you to go again. The tablet takes any box it can, avoids giving boxes away where possible and otherwise gives away as few as it can. \"New game\" restarts."),
        "",
        root.t("<b>Tips.</b> Avoid drawing the third side of a box - that hands it to your opponent. Near the end, count the chains of boxes: try to make the opponent be the one forced to open a long chain. Sometimes it pays to decline the last two boxes of a chain so the opponent must open the next.")
    ].join("\n")
}
