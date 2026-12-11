import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Remove all 80 tiles from the board by matching them in identical pairs. This is the solitaire game \"Mahjong solitaire\", not the four-player game."),
        "",
        root.t("<b>Setup.</b> The tiles are stacked in a pyramid of three layers (48 on the bottom, 24 in the middle, 8 on top). There are 20 different faces, four tiles of each: the numbers 1–6 in red, the numbers 1–6 in blue (a red 3 and a blue 3 are different faces), and eight symbols (star, note, spade, heart, diamond, club, circle, square)."),
        "",
        root.t("<b>Turn.</b> You may only pick a <b>free</b> tile. A tile is free when (1) no tile lies on top of it, and (2) at least one of its left and right sides is open (no tile directly beside it on that side in the same layer). Select a free tile, then a second free tile with exactly the same face: the pair disappears. Matching tiles of different faces do nothing."),
        "",
        root.t("<b>Scoring / winning.</b> You win by clearing the board. You are stuck when no free tiles match any more. There are no points."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Free tiles have a black outline and bold face; blocked tiles have a grey outline and are dimmed. Higher layers are drawn offset with dots in the corner."),
        root.t("• Tap a free tile to select it (yellow); tap it again to unselect. Tap a second free tile: if the faces match, both vanish; if not, the selection moves to the new tile."),
        root.t("• <i>Hint</i> highlights a free pair in green (the message turns red if there is none)."),
        root.t("• <i>Shuffle</i> rearranges the tiles still on the board (in a way that still has a solution). It lights up when no moves remain. <i>New game</i> deals a fresh layout; every new deal is solvable."),
        "",
        root.t("<b>Tips.</b> Prefer tiles that unlock many others: matching tiles from the top layer or from long rows you need to open. Avoid removing the last free tile of a type if it blocks you. Check all four copies of a face before pairing.")
    ].join("\n")
}
