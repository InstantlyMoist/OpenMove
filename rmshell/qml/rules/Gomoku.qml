import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Be the first player to make an unbroken line of five or more of your stones, horizontally, vertically or diagonally."),
        "",
        root.t("<b>Setup.</b> A 15x15 board, empty at the start. You play black and move first; the tablet plays white. No restrictions apply to either side in this version (overlines count, there are no forbidden moves)."),
        "",
        root.t("<b>Turn.</b> Players alternate placing one stone on any empty intersection. Stones never move or get captured."),
        "",
        root.t("<b>Winning.</b> The first to get five (or more) in a row wins. A full board with no line is a draw."),
        "",
        root.t("<b>How to play here.</b> Tap an empty point to place a black stone. The tablet answers right away; the most recently placed stone has a red dot. The winning line is outlined. The top bar shows total wins for You and Tablet. \"New game\" starts again (scores stay)."),
        "",
        root.t("<b>Tips.</b> Create an \"open four\" (four in a row with both ends open) or a double threat: it cannot be stopped. Block the opponent's open threes right away. Play near the centre at the start.")
    ].join("\n")
}
