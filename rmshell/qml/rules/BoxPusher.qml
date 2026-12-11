import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> You are a warehouse worker (the blue figure). Push every crate onto a storage spot (the red rings) to finish the level."),
        "",
        root.t("<b>Setup.</b> Each level is a small room drawn on a grid. Dark squares are walls. Crates are the orange boxes; the red rings on the floor mark the spots they must end up on. There are exactly as many rings as crates."),
        "",
        root.t("<b>Moves.</b>"),
        root.t("• You move one square at a time: up, down, left or right. No diagonals."),
        root.t("• You cannot walk through walls or through crates."),
        root.t("• To move a crate you walk into it: it slides one square in the direction you are walking."),
        root.t("• You can only <i>push</i>. You can never pull a crate."),
        root.t("• You can push only one crate at a time: a crate cannot be pushed into a wall or into another crate."),
        "",
        root.t("<b>Winning.</b> The level is solved when every crate sits on a ring (crates on a ring turn green). There is no time limit. Your score is the number of moves; the best result for each level is saved, and a tick marks solved levels."),
        "",
        root.t("<b>Getting stuck.</b> A crate pushed into a corner can never be moved again (it can only slide along a wall, never away from it). If that corner is not a ring, the level cannot be finished any more. Use Undo or Restart."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Use the four arrow buttons, or tap on the board: the figure steps one square towards where you tapped (horizontal or vertical, whichever is further)."),
        root.t("• <b>Undo</b> takes back one move as often as you like. <b>Restart level</b> resets the room."),
        root.t("• ‹ and › switch level. Tap the \"Level\" button to see all levels at once and jump to any of them."),
        root.t("• After solving a level, the big button becomes <b>Next level</b>."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Before pushing, look ahead: where will the crate end up and can you still get behind it afterwards?"),
        root.t("• Never push a crate against a wall unless a ring is along that wall."),
        root.t("• Often the crate nearest the finish should be placed last, so it does not block your way."),
        root.t("• Early levels are tiny to teach you; later ones have several crates that must be placed in the right order.")
    ].join("\n")
}
