import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Nine Men's Morris (also called Mill or Molen) is one of the oldest board games in the world. Reduce your opponent to two pieces, or leave them with no legal move."),
        "",
        root.t("<b>The board.</b> Three squares sit inside each other, joined by lines through the middle of each side. The 24 points are where lines meet or end. Each player has nine pieces. You are black, the tablet is white."),
        "",
        root.t("<b>Mills.</b> A <i>mill</i> is three of your pieces in a straight line along a line of the board (a side of a square, or one of the four lines joining the squares). Every time you form a mill, you remove one opposing piece from the board. Pieces that are part of a mill may not be removed, unless every opposing piece is in a mill."),
        "",
        root.t("<b>Phase 1: placing.</b> Players take turns putting one piece from their hand on any empty point. Nobody moves a piece on the board until all eighteen pieces have been placed. Placing smartly matters: try to build a mill, and block your opponent's."),
        "",
        root.t("<b>Phase 2: moving.</b> Now you take turns sliding one of your pieces along a line to a neighbouring empty point. Pieces never jump. You can open a mill by moving a piece out and close it again next turn: that counts as a new mill each time."),
        "",
        root.t("<b>Phase 3: flying.</b> When a player is down to exactly three pieces, they may <i>fly</i>: move any piece to any empty point, even far away. This gives the weaker side a fighting chance."),
        "",
        root.t("<b>Winning.</b> You win when your opponent has fewer than three pieces (counting pieces still in hand), or when it is their turn in the moving phase and none of their pieces can move. If 80 moves in a row pass without any capture, the game is a draw."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• While placing, tap an empty point to put a piece there. Small rings show where you can go."),
        root.t("• While moving, tap one of your pieces (it gets a blue ring), then tap a ringed empty point. Tap another of your pieces to change your choice."),
        root.t("• When you form a mill, the removable opposing pieces get a red ring. Tap one to take it."),
        root.t("• Pieces with a dot in the middle are currently in a mill. An amber dot marks the last piece moved."),
        root.t("• The top line shows what happened; the line under it shows how many pieces each side still has to place or has on the board."),
        root.t("• Tap Easy / Normal / Hard to change the tablet's strength. <b>New game</b> restarts. Your wins, losses and draws are kept in the corner."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• In the placing phase, the middle points (with four neighbours) are worth more than corners: mobility wins games."),
        root.t("• Don't hurry to place all pieces in a clump: a blocked player loses even with many pieces."),
        root.t("• A \"running mill\" (a piece that can swing between two mills) wins pieces every move. Spot and prevent it."),
        root.t("• Remove pieces that block your own planned mill or are about to complete the opponent's.")
    ].join("\n")
}
