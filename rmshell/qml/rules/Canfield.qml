import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Move all 52 cards to the four foundations."),
        "",
        root.t("<b>Setup.</b> Thirteen cards form the reserve, and only its top card is face up and playable. Four tableau columns start with one card each. The first card of the stock is the base card. It starts the first foundation, and its rank, shown in the empty foundation slots, is the rank that starts all four."),
        "",
        root.t("<b>Columns.</b> Build down, alternating colour. Any card may go on an empty column, and a run that counts down and alternates colour can be moved as a unit."),
        "",
        root.t("<b>Foundations.</b> Each foundation starts with a card of the base rank, of any suit. After that it builds up by suit, one rank at a time. After King comes Ace, and a foundation holds 13 cards."),
        "",
        root.t("<b>Stock.</b> The rest of the deck is the stock. Tap it to turn one card onto the waste. When the stock runs out, tap REDEAL to turn the waste back over. Redeals are unlimited."),
        "",
        root.t("<b>How the app works.</b>"),
        root.t("• Tap the reserve, the waste, or a column card to select it. A run in a column is selected from the tapped card downward."),
        root.t("• Tap a column that accepts the selection to move it there. Tap an empty column too."),
        root.t("• Tap a foundation to send a single selected card there."),
        root.t("• Tap the selected card again to send it to a foundation."),
        root.t("• Undo takes back one move. Best is the fewest moves in a won game."),
        "",
        root.t("<b>Tips.</b> Play from the reserve when a column card can be covered. Empty columns are valuable, so fill one only with a card that unlocks something. Keep the stock moving, because a card you need may be waiting in the waste.")
    ].join("\n")
}
