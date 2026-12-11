import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Gather all 52 cards into one pile."),
        "",
        root.t("<b>Dealing.</b> Cards are dealt one at a time into a row of piles, one new pile per card. Tap DEAL NEXT CARD to deal, and keep dealing as you like. The row reads left to right and wraps onto the next line."),
        "",
        root.t("<b>Moving.</b> A pile can move onto the pile immediately to its left, or onto the pile three places to its left. The two top cards must match by rank or by suit. The whole pile moves onto the other pile's top card, and the piles to its right close up."),
        "",
        root.t("<b>Ending.</b> When all 52 cards are dealt and no move is possible, the game is over. A win leaves one pile."),
        "",
        root.t("<b>How the app works.</b>"),
        root.t("• Tap a pile to select it. Tap a legal target to move it there."),
        root.t("• Tap the selected pile again to cancel the selection."),
        root.t("• Best is the fewest piles left at the end of a game. One pile is a win."),
        "",
        root.t("<b>Tips.</b> A full win is rare, so aim to leave as few piles as you can. Pick moves that close gaps, since fewer piles usually means more options. Moving a pile three places left can clear a route for later moves. Plan a move before you deal, because each new card can change everything.")
    ].join("\n")
}
