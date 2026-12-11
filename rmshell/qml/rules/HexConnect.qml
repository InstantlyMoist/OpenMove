import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Hex is a pure connection game with no draws. Red wins by building an unbroken chain of red stones from the top edge to the bottom edge. Blue wins by building an unbroken chain of blue stones from the left edge to the right edge. Only one of you can succeed, because completing one chain always blocks the other."),
        "",
        root.t("<b>Setup.</b> The board is an 11×11 rhombus of hexagonal cells, empty at the start. The red edges are top and bottom, the blue edges are left and right. Red moves first."),
        "",
        root.t("<b>Turn.</b> Players alternate. On your turn place one stone of your colour on any empty cell. Stones are never moved or removed, and you cannot pass."),
        "",
        root.t("<b>Connected.</b> Every cell touches six neighbours (two on its row, two above, two below). Stones of one colour that touch edge-to-edge are connected. Corner cells belong to both edge colours."),
        "",
        root.t("<b>Swap rule (optional).</b> Moving first is a big advantage, so with the swap rule on, the second player may, instead of making a normal move, swap: they take over the first stone and play as its colour, and the other player moves next. This means the first player should open with a stone that is not too strong and not too weak. The app lets you turn the rule on or off with the Swap rule button."),
        "",
        root.t("<b>Winning.</b> The game ends the moment a chain links the right pair of edges; the winning chain is outlined in black."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• You choose Red (moves first, top to bottom) or Blue (moves second, left to right) with the New: Red / New: Blue buttons."),
        root.t("• Tap an empty cell to place your stone. A white dot marks the last move."),
        root.t("• The two boxes below the board show the shortest chain each side still needs, counting empty cells only. Lower is better."),
        root.t("• If the swap rule is on and you are Blue, the Swap button becomes available after the tablet's first move. If you are Red and open with a strong central move, the tablet may swap."),
        root.t("• Undo takes back your last move and the reply. Your wins and losses are kept."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• The centre is the strongest area. Opening there is great without the swap rule."),
        root.t("• Two stones one cell apart with two shared empty neighbours (a bridge) are as good as connected: if the opponent takes one gap, fill the other."),
        root.t("• Block by playing in front of your opponent's chain, not directly beside it. Keep your own chain flexible rather than building a solid wall.")
    ].join("\n")
}
