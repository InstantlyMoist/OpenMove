import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Score as many points as you can by clearing blocks off the board."),
        "",
        root.t("<b>Removing blocks.</b> Tap any block that touches at least one other block of the same colour. The whole connected group of that colour disappears at once. Single blocks with no same-coloured neighbour cannot be removed."),
        "",
        root.t("<b>Falling.</b> Blocks above a gap drop straight down. When a whole column becomes empty, the columns to its right slide left to close the gap."),
        "",
        root.t("<b>Scoring.</b> Removing a group of n blocks scores n x (n - 1): two blocks = 2, four = 12, eight = 56. Clearing the entire board gives a bonus of 1,000."),
        "",
        root.t("<b>Game over.</b> The game ends when no group of two or more same-coloured blocks is left. Your best score is kept."),
        "",
        root.t("<b>Controls.</b> Tap a block to remove its group. Restart board deals a new random board. Your current board and score are saved between visits."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Scoring grows with the square of the group size, so one large group beats several small ones."),
        root.t("• Before you remove a group, look at what will drop into the gap. Blocks that fall next to their own colour can form new groups."),
        root.t("• Work out which colour is most common. Removing it early often creates the biggest groups later."),
        root.t("• The board is over when only isolated single blocks remain.")
    ].join("\n")
}
