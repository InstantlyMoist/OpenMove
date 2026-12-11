import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Complete a 9×9 Sudoku grid, using the coloured \"cages\" as extra clues instead of lots of given digits."),
        "",
        root.t("<b>Sudoku rules.</b> Every row, every column and every 3×3 box (thick lines) must contain each digit 1–9 exactly once."),
        "",
        root.t("<b>Cage rules.</b> The grid is divided into small coloured groups of connected squares called cages. The small number in a cage's top-left corner is the total the digits in that cage must add up to. A digit may not repeat inside a cage."),
        "",
        root.t("<b>Setup.</b> Only 10 squares are given at the start (bold black). Everything else you deduce from the cage sums."),
        "",
        root.t("<b>Turn.</b> Pick a square and decide which digit belongs there. For example, a two-square cage with sum 3 must be 1 and 2; a cage of 2 squares totalling 17 must be 8 and 9. Combine this with the usual row/column/box logic."),
        "",
        root.t("<b>Scoring / winning.</b> No points. You win when the grid is full and there are no conflicts."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap a square (it turns yellow), then tap a digit 1–9 on the pad to write it; <i>Del</i> clears it. Given squares cannot be changed. Your digits are blue."),
        root.t("• A digit turns red as soon as it conflicts: a repeat in its row, column or box, a cage whose total is already too high, or a finished cage whose total is wrong."),
        root.t("• Cages are tinted in different colours so neighbours are easy to tell apart. Cages here are 1–4 squares."),
        root.t("• \"Solved!\" shows when everything fits. <i>New puzzle</i> deals another one."),
        root.t("• Red only flags broken rules, so a puzzle with no red but empty squares is not finished."),
        "",
        root.t("<b>Tips.</b> Start with small cages: a cage of 2 with sum 3, 4, 16 or 17 has only one possible pair. A cage that sits inside a single row, column or box tells you which digits are used up there.")
    ].join("\n")
}
