import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Be the first to line up four of your discs in a row horizontally, vertically or diagonally."),
        "",
        root.t("<b>Setup.</b> A 7-column, 6-row upright grid. You play yellow and move first; the tablet is red."),
        "",
        root.t("<b>Turn.</b> Players alternate dropping one disc into any column that is not full. The disc falls to the lowest empty slot."),
        "",
        root.t("<b>Winning.</b> The first line of four wins. If the board fills with no line, the game is a draw."),
        "",
        root.t("<b>How to play here.</b> Tap anywhere on a column to drop your disc. The winning four are outlined in green. Scores for You, Draws and Tablet are tallied at the top across games. \"Easy / Medium / Hard\" cycles the tablet's strength (button at the bottom left). \"New game\" starts another game; the scores stay."),
        "",
        root.t("<b>Tips.</b> Take the centre column, it takes part in the most lines. Build two threats at once, so one move creates two ways to win. Always check whether the tablet is about to make four before you move.")
    ].join("\n")
}
