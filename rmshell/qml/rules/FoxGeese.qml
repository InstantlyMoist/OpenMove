import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Fox and Geese is an asymmetric hunt. One player controls 13 geese who try to trap the fox. The other controls a single fox who tries to eat enough geese that they can no longer corner him."),
        "",
        root.t("<b>Setup.</b> The board is a cross shape with 33 points, joined by straight lines (no diagonals). The 13 geese start at the bottom: a full row of 7 and two rows of 3 below it. The fox starts near the top middle. The geese move first."),
        "",
        root.t("<b>Geese move.</b> On their turn the geese player moves one goose one step along a line to an empty neighbouring point: forward (up the board) or sideways. Geese can never move backward, and they cannot jump."),
        "",
        root.t("<b>Fox move.</b> The fox moves one step along a line in any direction, including backward, onto an empty point. Alternatively he can jump: if a goose is next to him and the point directly behind it (in a straight line) is empty, he leaps over it, landing there, and the goose is captured and removed. He may keep jumping in the same turn if another jump is available from where he lands, capturing several geese, and may stop after any jump. The fox is not forced to jump."),
        "",
        root.t("<b>Winning.</b> The geese win when the fox is trapped: it is his turn and he has no step and no jump available. The fox wins by capturing 6 geese (leaving fewer than 8), or if the geese have no legal move."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Choose your side with New: I am Geese or New: I am Fox. The tablet plays the other side."),
        root.t("• As the geese: tap one of your black geese (it gets an amber ring), then tap one of the green points to move it there."),
        root.t("• As the fox: green points show your steps, red-tinted points show jumps that capture. Tap a point to go there; a multi-jump needs just one tap on its final point, and tapping an earlier landing point stops after that jump."),
        root.t("• The amber rings mark the last move. Undo takes back your last move and the reply. Resign concedes. Level switches the tablet between easy and hard. Your records for each side are kept."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Geese: advance in a solid line with no gaps and keep every goose backed up by another goose or the board edge, so it cannot be jumped. Move the back rows up together."),
        root.t("• Fox: stay central, wait for the geese to leave a goose with an empty point behind it, and look for double jumps.")
    ].join("\n")
}
