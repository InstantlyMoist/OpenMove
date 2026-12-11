import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Build all eight foundations up from Ace to King, by suit. That is every card from both decks."),
        "",
        root.t("<b>Setup.</b> Two decks are shuffled together (104 cards). Ten columns of four cards lie face up. The other 64 cards form the stock."),
        "",
        root.t("<b>Columns.</b> Build down by suit: a card can go on a card one rank higher of the same suit only. Move one card at a time. Any card may be placed on an empty column."),
        "",
        root.t("<b>Stock.</b> Tap the stock to turn one card onto the waste pile. There is no redeal, so each card is turned exactly once."),
        "",
        root.t("<b>Waste.</b> Only the top card of the waste can be played. It can go to a column or to a foundation."),
        "",
        root.t("<b>Foundations.</b> Eight piles, two per suit. An empty foundation takes any Ace. The next card of that suit goes on top, one rank higher each time."),
        "",
        root.t("<b>How the app works.</b>"),
        root.t("• Tap a column or the waste to pick up its top card."),
        root.t("• Tap a column that accepts it to move it there."),
        root.t("• Tap a foundation after picking up a card to play it there."),
        root.t("• Tap the picked card again to send it to the first foundation it fits."),
        root.t("• Tap the stock to turn a card. Undo takes back one move."),
        "",
        root.t("<b>Tips.</b> Look for Aces early and free them. Empty columns are valuable, so do not fill one with a card you can move elsewhere. Keep the stock in mind, since a card buried in it cannot be reached until it is turned.")
    ].join("\n")
}
