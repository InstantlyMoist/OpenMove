import QtQuick
Item {
    property string text: [
        root.t("<b>Goal.</b> Be first to carry your pieces round the board and off the far end. In the Finkel game that means all seven; in Blitz the first to bear off five wins."),
        "",
        root.t("<b>Board.</b> Each player has seven pieces and walks them along a path of fourteen squares: four in your own start lane, eight in the middle lane that both players share, then two in your own end lane. The pieces travel the same way along the middle lane. The flower squares are rosettes."),
        "",
        root.t("<b>A turn.</b> Roll four dice. Each has a marked tip; the number of tips showing up (0 to 4) is your move. 2 is the most common, 0 and 4 are rare. Then move one piece exactly that many squares, or bring a new one in from the start pool: it lands on that square of your lane. If you roll 0 or have no legal move, your turn passes."),
        "",
        root.t("<b>Rules of movement.</b> You cannot land on your own piece. To bear a piece off you must roll the exact number to step just past your last square. Landing on an opponent's piece in the middle lane sends it back to its owner's start pool. Pieces in the private lanes cannot be hit."),
        "",
        root.t("<b>Rosettes.</b> Landing on a rosette gives you another roll (when that option is on). The rosette in the centre of the board is also safe: while a piece sits there it cannot be hit, and nobody can land on it."),
        "",
        root.t("<b>Playing.</b> Tap the Roll button (or let it roll for you), then tap the piece you want to move, or your start pool to enter a piece. Blue rings show the pieces that can move and the squares they would land on. You can also tap the landing square or the Off box. The tablet's moves are marked with an amber dot on the piece it moved last."),
        "",
        root.t("<b>Options.</b>"),
        root.t("• Variant: Finkel (seven off) or Blitz (first to five off). Applies from the next game."),
        root.t("• Opponent: the tablet, or two players taking turns on the tablet. Tablet's level: Easy plays any legal move, Normal picks the best looking move, Hard looks several rolls ahead."),
        root.t("• Centre rosette is safe, and rosettes give another roll: switch either off for a more brutal game. Applies from the next game."),
        root.t("• Auto-roll rolls the dice for you. Auto-move plays the move when there is only one. Auto-pass passes when you rolled 0 or cannot move."),
        root.t("• Show where a piece will land marks the destination squares. The tablet's speed sets the pause before the tablet and the automatic steps act."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Hold the centre rosette as long as you can: it blocks the opponent and is a safe stop."),
        root.t("• A piece in the middle lane just in front of an opponent's piece is at risk; 2 steps away is the most likely hit."),
        root.t("• Rosettes are worth a free roll: plan your moves to land on them.")
    ].join("\n")
}
