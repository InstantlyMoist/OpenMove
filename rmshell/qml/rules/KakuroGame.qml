import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Fill all the white squares with digits 1–9 so that every run of white squares adds up to the number shown for it, with no digit repeated within a run. Think of it as a crossword made of sums."),
        "",
        root.t("<b>Setup.</b> Dark squares hold clues. A dark square with a diagonal line can carry two numbers: the white number at its top right is the total for the run of white squares going <b>across</b> (to the right); the yellow number at its bottom left is the total for the run going <b>down</b>."),
        "",
        root.t("<b>Turn.</b> Pick a run and work out which sets of different digits make its total. For example, 2 squares totalling 3 must be 1 and 2; 3 squares totalling 24 must be 7, 8, 9. Use squares where an across run and a down run cross to narrow things down."),
        "",
        root.t("<b>Scoring / winning.</b> No points. The puzzle is solved when every run has the right total and no digit repeats in a run."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Pick the size with the 6×6, 8×8 or 10×10 buttons (bigger is harder); <i>New puzzle</i> generates another. Runs are 2 to 9 squares long."),
        root.t("• Tap a white square (it turns cream), then tap a digit on the pad. <i>Del</i> clears the square."),
        root.t("• Digits turn red if their run repeats a digit, goes over its total, or is full with the wrong total. The status line says \"Something doesn't add up\" when anything is red."),
        root.t("• \"Solved!\" appears when you are done. Red only catches mistakes it can already see, so a correct-looking grid is not necessarily finished until it says Solved."),
        "",
        root.t("<b>Tips.</b> Memorize the unique combinations: 3 = 1+2, 4 = 1+3, 16 = 7+9, 17 = 8+9 (two squares); 6 = 1+2+3, 7 = 1+2+4, 23 = 6+8+9, 24 = 7+8+9 (three squares).")
    ].join("\n")
}
