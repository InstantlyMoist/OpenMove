import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Fill the whole grid with 0s and 1s following three simple rules. This is also known as Takuzu or Binairo."),
        "",
        root.t("<b>Rules.</b>"),
        root.t("• No more than two of the same digit may sit next to each other, horizontally or vertically (so 0 0 0 and 1 1 1 are forbidden)."),
        root.t("• Every row and every column must contain the same number of 0s and 1s (in an 8×8 grid: four of each)."),
        root.t("• No two rows may be identical, and no two columns may be identical."),
        "",
        root.t("<b>Setup.</b> Some squares are given at the start (bold, with a black border). They are fixed. Each puzzle has exactly one solution reachable by logic."),
        "",
        root.t("<b>Turn.</b> Look for forced squares. If two equal digits are side by side, both neighbours must be the other digit. If a row already has its full quota of one digit, all remaining squares are the other. If a gap between two equal digits is one square wide (1 _ 1), that square must be 0."),
        "",
        root.t("<b>Scoring / winning.</b> No points. You win when the grid is complete and matches the solution."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Pick 6×6, 8×8 or 10×10, or press <i>New puzzle</i> for another grid."),
        root.t("• Tap an empty square to cycle it: empty, then 0 (blue square), then 1 (red-tinted square), then empty again. Given squares cannot be changed."),
        root.t("• A red border highlights squares that make three in a row. The game does not warn about count or duplicate-row mistakes, so check those yourself."),
        root.t("• \"Solved!\" appears when every square matches the solution."),
        "",
        root.t("<b>Tips.</b> Work with pairs and with the 1 _ 1 pattern first, then use the counts per line. When a line has only two squares left, count which digits it still needs.")
    ].join("\n")
}
