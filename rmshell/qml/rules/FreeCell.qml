import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Move all 52 cards onto four foundation piles, one per suit, from Ace up to King."),
        "",
        root.t("<b>Setup.</b> All cards are dealt face up into eight columns (the first four columns get 7 cards, the others 6). There are four free cells at the top left, each holding one card, and four foundations at the top right."),
        "",
        root.t("<b>Moves.</b>"),
        root.t("• Build tableau columns downward in alternating colours: a red 6 goes on a black 7."),
        root.t("• Only one card at a time may be moved to a free cell or foundation."),
        root.t("• You may move a sequence of cards (properly ordered and alternating) as one move, but only as many as you have room for: (free cells + 1) x 2 for each empty column used (the app computes this limit)."),
        root.t("• An empty column can take any card or sequence."),
        root.t("• Foundations take the next card of their suit: Ace first, then 2, 3, ... King."),
        "",
        root.t("<b>Winning.</b> All four foundations complete. Almost every deal can be won with careful planning."),
        "",
        root.t("<b>How to play here.</b> Tap a card (or the lowest card of an ordered run) to select it, then tap the destination column, a free cell or a foundation. Tap the selected card again to send it home to a foundation, or to a free cell if it cannot go home. Tap a card in a free cell to select it. If you try to move too many cards, a hint tells you the limit. Buttons: \"New deal\", \"Undo\" (up to 60 moves) and \"Auto home\" (send every card that fits to its foundation). The game is saved automatically."),
        "",
        root.t("<b>Tips.</b> Keep free cells empty. Work to empty a column. Look for Aces and 2s buried deep and plan to uncover them first.")
    ].join("\n")
}
