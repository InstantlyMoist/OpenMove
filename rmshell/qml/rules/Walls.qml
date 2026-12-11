import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Be the first to move your pawn onto the far edge of the board, the top row for you and the bottom row for the tablet."),
        "",
        root.t("<b>Setup.</b> The board has 9 x 9 squares. Your pawn starts in the centre of the bottom row and the tablet's pawn in the centre of the top row. Each player has 10 walls. You move first."),
        "",
        root.t("<b>On your turn</b> you do one of two things:"),
        root.t("• Move your pawn one square forward, back, or sideways, to an empty neighbouring square. Walls block movement."),
        root.t("• Place one wall. A wall is two squares long and sits in the groove between squares, either flat (horizontal) or upright (vertical). Walls never move once placed."),
        "",
        root.t("<b>Jumping.</b> If the tablet's pawn is directly in front of yours, you jump over it and land on the square beyond, if that square is free and no wall is in the way. If the square beyond is blocked, you may step diagonally to either side of it instead."),
        "",
        root.t("<b>Walls must leave a route.</b> A wall is illegal if it crosses or overlaps another wall, or if it would leave either pawn with no path to its goal edge. Pawns do not count as blocking when checking this."),
        "",
        root.t("<b>Winning.</b> The first pawn to reach the far edge wins."),
        "",
        root.t("<b>Controls.</b> Move mode is the default: tap a green square to move there. Tap Wall to switch to wall mode, tap a grid corner to place a wall there, and choose Flat or Upright with the orientation button. The preview turns green when the wall is legal and red when it is not. Confirm with Place wall. Level cycles Easy, Medium and Hard."),
        "",
        root.t("<b>Tips.</b> A wall in front of a pawn that is almost home costs the opponent a lot of walking. Walls placed early in the middle of the board often gain only one or two steps, so save them for when the opponent is close. Do not spend all your walls at once, and count the steps for both pawns after each move.")
    ].join("\n")
}
