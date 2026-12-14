import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Move all 52 cards to the four foundations."),
        "",
        root.t("<b>Setup.</b> An Ace, a 2, a 3 and a 4 (any suits) start the four foundations. The other 48 cards are the stock. Below are four waste piles, empty at the start."),
        "",
        root.t("<b>Foundations.</b> Each foundation counts up by a different step, in any suit, and ends on a King. The first goes by ones: A 2 3 4 5 6 7 8 9 10 J Q K. The second by twos: 2 4 6 8 10 Q A 3 5 7 9 J K. The third by threes: 3 6 9 Q 2 5 8 J A 4 7 10 K. The fourth by fours: 4 8 Q 3 7 J 2 6 10 A 5 9 K. The labels +1 to +4 under the foundations show the step and the next card each one needs."),
        "",
        root.t("<b>Turning cards.</b> Tap the stock to turn one card. It must be played, onto a foundation or onto any of the four waste piles, before the next card is turned."),
        "",
        root.t("<b>Waste piles.</b> Only the top card of a waste pile can be played, and only onto a foundation. Cards cannot move from one pile to another. Piles can grow as long as they like."),
        "",
        root.t("<b>How the app works.</b>"),
        root.t("• Tap the card in your hand, then a foundation or a waste pile. Or tap a pile's top card, then a foundation."),
        root.t("• Tap a picked-up card again to send it to a foundation that needs it."),
        root.t("• Tap an empty pile to put your hand card there."),
        root.t("• Hint shows one good move: a card that fits goes up, otherwise the pile where the card blocks least."),
        root.t("• Undo takes back moves one by one, up to 200. The game, the time and your record are kept when you leave the app."),
        root.t("• The header shows the time (when Settings has the live timer on) and your moves. After a win the record shows games won out of games started, and your best time."),
        root.t("• No moves left appears when the stock is used up, your hand is empty and no pile top fits a foundation."),
        "",
        root.t("<b>Options.</b>"),
        root.t("• Auto-move to foundations: Safe moves (default). A card goes up by itself when only one foundation can take it. All: also when two can; the lower one is used. Off: you do every move."),
        root.t("• Show which foundation a card fits: on. The card in hand and the top cards of the piles show the numbers of the foundations they can go on."),
        root.t("• Highlight playable cards: on. A blue bar marks a card that can go on a foundation now."),
        root.t("• Show stuck warning: on. Shows No moves left in the header and under the cards."),
        "",
        root.t("<b>Tips.</b> Pile cards so that the ones needed first lie on top: put a card on another that is needed later. Keep an empty pile for as long as you can.")
    ].join("\n")
}
