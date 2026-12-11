import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Build all four suits up from Ace to King on the four foundations at the top."),
        "",
        root.t("<b>Setup.</b> The 52 cards form seven columns. The first column has one card, face up. Each of the other six has five face-up cards on top of a stack of face-down cards."),
        "",
        root.t("<b>Building.</b> In the columns, a card goes on a card one rank higher of the opposite colour. A red 6 can go on a black 7, a black 7 on a red 8, and so on down."),
        "",
        root.t("<b>Moving cards.</b> Any face-up card can move, together with every card on top of it, even when those cards are not in order. Only the card you pick has to fit where it goes."),
        "",
        root.t("<b>Empty columns.</b> Only a King, with any run on top of it, can fill an empty column."),
        "",
        root.t("<b>Foundations.</b> The top card of a column goes to the foundation of its suit when it is the next rank, starting with an Ace and ending with a King."),
        "",
        root.t("<b>Face-down cards.</b> When a column's last face-down card is uncovered, it turns over automatically."),
        "",
        root.t("<b>No stock.</b> Yukon has no draw pile, so the whole game is in the columns. Each move is a decision."),
        "",
        root.t("<b>How the app works.</b>"),
        root.t("• Tap a face-up card to select it and every card on top of it."),
        root.t("• Tap a column that accepts the run to move it there. Tap an empty column to place a King."),
        root.t("• Tap the selected card again to send it to its foundation."),
        root.t("• Tap a foundation after selecting a top card of its suit."),
        root.t("• Undo takes back one move. Best is the fewest moves in a won game."),
        "",
        root.t("<b>Tips.</b> Free a column early so that a King can go in. Dig for Aces and Twos first, since they unlock the foundations. Avoid burying a card you will need soon under a long pile.")
    ].join("\n")
}
