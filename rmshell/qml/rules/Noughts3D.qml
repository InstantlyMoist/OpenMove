import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Be the first to get four of your marks in a straight line."),
        "",
        root.t("<b>The board.</b> The game is played on a 4 x 4 x 4 cube, drawn as four layers of 4 x 4 squares. Layer 1 is at the front and layer 4 at the back. Each square is a cell that can take one mark."),
        "",
        root.t("<b>Lines.</b> A winning line is any four cells in a straight row. The line can run across a layer, straight up or down through the layers, or diagonally, including the four long diagonals through the whole cube. There are 76 winning lines in all."),
        "",
        root.t("<b>Your turn.</b> You are the noughts (O). Tap any empty cell to place your mark. The tablet then places a cross (X) in one cell, and so on. You start."),
        "",
        root.t("<b>Ending.</b> The first player to complete a line wins. If all 64 cells fill up with no line, the game is a draw."),
        "",
        root.t("<b>Controls.</b> Tap an empty cell to play. The most recent mark is shaded amber, and a winning line is shaded green. Level cycles Easy, Medium and Hard. Easy plays fairly loosely; Hard always makes a winning move when it has one and always blocks your three in a row. Your record is kept between visits."),
        "",
        root.t("<b>Tips.</b> The 8 corner cells and the 8 cells in the middle of the cube each lie on 7 winning lines, while the other 48 cells lie on only 4, so take one of those 16 when you can. Look for double threats: a cell that makes two lines of three at once, so the tablet cannot block both. Always check every layer and the diagonals before you play, because the threat you miss is often a diagonal through the layers.")
    ].join("\n")
}
