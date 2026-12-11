import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Uncover every safe square on the board without ever uncovering a mine."),
        "",
        root.t("<b>Setup.</b> A 9-wide, 12-tall field with 18 hidden mines. All squares start covered."),
        "",
        root.t("<b>Turn.</b> Uncover a square. If it is a mine, you lose. If it is safe it shows a number: how many of its up to 8 neighbours (including diagonals) are mines. If the number is 0, all its neighbours open automatically, spreading across any empty region. Use the numbers to deduce which covered squares are mines (mark them with a flag) and which are safe."),
        "",
        root.t("<b>Scoring / winning.</b> You win when only the 18 mines remain covered. Your time is shown; faster is better."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• The <i>Mode</i> button switches between <i>dig</i> and <i>flag</i>. In dig mode, tap a square to uncover it; in flag mode, tap a covered square to place or remove a flag (an F). Flagged squares cannot be dug until the flag is removed."),
        root.t("• Your first tap is always safe: no mine is placed on it or on any of its neighbours, so it opens an area."),
        root.t("• The top bar shows mines left (18 minus flags) and seconds elapsed. The clock starts on your first dig."),
        root.t("• Tapping an already opened number does nothing (there is no chording)."),
        root.t("• On a loss, every mine is revealed and the header says BOOM. <i>New game</i> starts over."),
        "",
        root.t("<b>Tips.</b> A 1 touching only one covered square means that square is a mine. If a number already has all its mines flagged, every other covered neighbour is safe. Where there is no safe deduction, look at two numbers sharing neighbours. Flag only when you are sure; a wrong flag can mislead you.")
    ].join("\n")
}
