import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Move all 52 cards to the four foundations, built from Ace to King by suit."),
        "",
        root.t("<b>Setup.</b> The four Aces start on the foundations. The other 48 cards are dealt face up into eight columns of six. Nothing is hidden and there is no stock."),
        "",
        root.t("<b>Moving.</b> Only the last card of a column can move, one card at a time. It goes onto a card that is one rank higher, in any suit: a 6 can go on any 7. It can also go into an empty column, or to the foundation of its suit when it is the next rank up."),
        "",
        root.t("<b>How the app works.</b>"),
        root.t("• Tap a column to pick up its last card. Tap the column it should go on, or tap a foundation."),
        root.t("• Tap the picked-up card again to send it to its foundation."),
        root.t("• Hint shows one good move: the shortest way to get the next card up to a foundation. It says when no such way is clear."),
        root.t("• Undo takes back moves one by one, up to 200. The game, the time and your record are kept when you leave the app."),
        root.t("• The header shows the time (when Settings has the live timer on) and your moves. After a win the record shows games won out of games started, and your best time."),
        root.t("• No moves left appears when no series of moves can get another card to a foundation."),
        "",
        root.t("<b>Options.</b>"),
        root.t("• Auto-move to foundations: Safe moves (default). A card goes up by itself when every card one rank lower is up already, so no card in the columns needs it as a support. All: every card that can go up does. Off: you do every move."),
        root.t("• Highlight playable cards: on. A blue bar marks a last card that can move somewhere."),
        root.t("• Show stuck warning: on. Shows No moves left in the header and under the cards."),
        "",
        root.t("<b>Tips.</b> Look for the lowest cards that are buried, and dig for them first. Keep columns empty when you can: an empty column takes any card.")
    ].join("\n")
}
