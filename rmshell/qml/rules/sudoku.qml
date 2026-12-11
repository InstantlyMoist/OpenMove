import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Fill every square of the 9×9 grid with a digit from 1 to 9 so that no digit repeats in any row, any column, or any of the nine 3×3 boxes (the boxes are marked by the thick lines)."),
        "",
        root.t("<b>Setup.</b> Some squares already hold digits (the \"givens\"). They never change. Every puzzle has exactly one correct solution, so you never need to guess: there is always a square that logic alone can fill in."),
        "",
        root.t("<b>Turn.</b> Pick an empty square and work out which digits are still possible there by looking at its row, column and box. If only one digit fits, write it in. If several fit, leave it and look elsewhere. Each new digit narrows down other squares."),
        "",
        root.t("<b>Scoring / winning.</b> There are no points. You win when all 81 squares are filled correctly."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap a square to select it (it turns black; every other square holding the same digit turns grey, which helps you spot where that digit is still missing)."),
        root.t("• Tap a digit 1–9 on the pad to write it. <i>Del</i> erases the selected square. Given digits (bold black) cannot be changed; your own digits are blue."),
        root.t("• <i>Check</i> marks every wrong digit of yours in red, by comparing with the real solution. The red marks disappear when you enter the next digit."),
        root.t("• <i>Level</i> cycles Easy (40 givens), Medium (32) or Hard (27); it applies to the next puzzle. <i>New</i> makes a fresh puzzle of the chosen level (Hard can take a few seconds to generate)."),
        root.t("• \"SOLVED\" appears top right when you finish. The puzzle is remembered if you leave the page."),
        "",
        root.t("<b>Tips.</b> Scan for a digit that already appears often and see where it is still missing in a box. Look for squares with only one candidate. Use Check sparingly: finding your own mistake is part of the game.")
    ].join("\n")
}
