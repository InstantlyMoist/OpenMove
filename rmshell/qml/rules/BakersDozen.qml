import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Move all 52 cards to the four foundations, built from Ace to King by suit."),
        "",
        root.t("<b>Setup.</b> The deck is dealt face up into thirteen piles of four cards. Nothing is hidden, and there is no stock."),
        "",
        root.t("<b>Piles.</b> Only the top card of a pile can move. It goes onto another pile whose top card is one rank higher, in any suit. A 9 can go on a 10 of any suit."),
        "",
        root.t("<b>Empty piles.</b> A pile that you empty stays empty. Nothing can be placed on it."),
        "",
        root.t("<b>Foundations.</b> Each suit has its own foundation. Start it with that suit's Ace, then add the 2, 3, and so on, up to the King."),
        "",
        root.t("<b>How the app works.</b>"),
        root.t("• Tap a pile to select its top card. Tap another pile to move the card there, if it fits."),
        root.t("• Tap a foundation to send the selected card there, if it is the next card of that suit."),
        root.t("• Tap the selected pile again to send its top card to a foundation."),
        root.t("• Undo takes back one move. Best is the fewest moves in a won game."),
        "",
        root.t("<b>Tips.</b> Aces cannot go on a pile, so each one should go straight to its foundation once it is on top. Watch for Aces buried deep in a pile. Think before emptying a pile, because an empty pile stays unusable.")
    ].join("\n")
}
