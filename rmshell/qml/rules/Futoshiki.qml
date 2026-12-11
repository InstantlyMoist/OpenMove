import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Fill the 5 × 5 grid with the numbers 1 to 5 so that every rule below holds."),
        "",
        root.t("<b>Rule 1. Latin square.</b> Each row and each column contains every number 1 to 5 exactly once. No number repeats in a line."),
        "",
        root.t("<b>Rule 2. Signs.</b> A sign between two neighbouring squares points at the smaller number. <b>&lt;</b> means the left square is smaller than the right one, and <b>&gt;</b> means it is larger. <b>∧</b> between two squares in a column means the upper square is smaller, and <b>∨</b> means the lower one is smaller."),
        "",
        root.t("<b>Givens.</b> Some squares start with a number in grey. These are fixed and cannot be changed."),
        "",
        root.t("<b>Controls.</b> Tap an empty square to select it (blue outline), then tap a number under the grid to fill it in. Tap a filled square again to deselect, or use <b>clear</b> to empty it. Givens cannot be selected."),
        "",
        root.t("<b>Mistakes.</b> Squares that break a rule are outlined in red and show a message. Turn the Mistakes button off to hide the outlines. The message line names the first problem it finds."),
        "",
        root.t("<b>Tips.</b> Look at the signs first. A sign next to a 1 must point toward the 1, and a sign next to a 5 must point away from the 5. Once a row holds four numbers, the fifth is forced. Pencil in candidate numbers mentally: a square can only hold a number that is not yet used in its row or column.")
    ].join("\n")
}
