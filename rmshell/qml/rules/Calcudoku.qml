import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Fill the whole square grid with digits so that every row and every column contains each digit exactly once, and every heavily outlined group of cells (a <i>cage</i>) produces its target number using its arithmetic sign."),
        "",
        root.t("<b>Setup.</b> The grid is 4×4, 5×5 or 6×6. In a 4×4 grid you use the digits 1 to 4, in a 5×5 grid 1 to 5, in a 6×6 grid 1 to 6. Thick black lines mark the cages. The small blue number in the top-left corner of each cage is its clue: a target and an operation."),
        "",
        root.t("<b>Reading a clue.</b>"),
        root.t("• <b>7+</b> the digits in the cage add up to 7."),
        root.t("• <b>12×</b> the digits in the cage multiply to 12."),
        root.t("• <b>3-</b> (two cells) the bigger digit minus the smaller digit is 3. Order does not matter."),
        root.t("• <b>2÷</b> (two cells) the bigger digit divided by the smaller is 2."),
        root.t("• A single cell with just a number: that digit is given, so write it in."),
        "",
        root.t("<b>Rules in short.</b>"),
        root.t("• Each digit once per row, once per column."),
        root.t("• Inside a cage a digit MAY repeat, as long as the repeats are not in the same row or column (for example an L-shaped cage)."),
        root.t("• Subtraction and division cages always have exactly two cells."),
        "",
        root.t("<b>Winning.</b> The puzzle is solved when the grid is full and every rule is satisfied. Each puzzle is generated to have exactly one solution, so you never need to guess."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap a cell to select it (blue). Tap the digit buttons under the grid to write a digit. Tap the same digit again to remove it."),
        root.t("• <b>Notes</b> switches to pencil marks: digit buttons then toggle small candidate digits in the cell instead."),
        root.t("• <b>Erase</b> clears the selected cell. <b>Hint</b> fills the selected cell with the right digit (or the first wrong or empty cell)."),
        root.t("• Cells turn red when a digit repeats in a row or column, or a completely filled cage gives the wrong result. Red is a warning, not a verdict: an unfinished grid can still be fine."),
        root.t("• Choose 4×4, 5×5 or 6×6, or tap New puzzle. Your game is saved automatically."),
        "",
        root.t("<b>Tips.</b> Start with single-cell cages and with big products like 20× or 30× that have few possible digit sets. A 2-cell cage with a sum of 3 must be 1 and 2. In a cage with × and a prime target such as 5×, one cell is that prime. Use notes, then eliminate candidates row by row.")
    ].join("\n")
}
