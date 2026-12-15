import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Build all four suits in the columns, each from King down to Ace, one suit per sequence."),
        "",
        root.t("<b>Setup.</b> Seven columns of seven cards. In the first four columns the three lowest cards are face down. The last three cards of the deck are the reserve."),
        "",
        root.t("<b>Moving.</b> Any face-up card can move, together with every card on top of it, even when those cards are not in order. It goes onto a card of the same suit that is one rank higher, and that card must be the last one in its column. A 6 of hearts goes onto a 7 of hearts."),
        "",
        root.t("<b>Empty columns.</b> Only a King, with the cards on it, can go into an empty column. A King that is already at the bottom of its column stays there."),
        "",
        root.t("<b>Face-down cards.</b> When a move uncovers a face-down card, it turns over."),
        "",
        root.t("<b>The reserve.</b> Once, whenever you like, you can deal the three reserve cards, one onto each of the first three columns. They can go there whatever is on those columns."),
        "",
        root.t("<b>Finished suits.</b> When a column ends with a whole suit from King to Ace, the suit is done. With the option Put finished suits aside (on) it leaves the column and shows at the top right."),
        "",
        root.t("<b>How the app works.</b>"),
        root.t("• Tap a face-up card to pick it up with the cards on it. Tap the column it should go on. Tap the card again to put it down."),
        root.t("• Tap the reserve to deal it."),
        root.t("• Hint shows one good move: one that turns up a card or builds a sequence. It says when nothing helps any more."),
        root.t("• Undo takes back moves one by one, up to 200. The game, the time and your record are kept when you leave the app."),
        root.t("• The header shows the time (when Settings has the live timer on) and your moves. After a win the record shows games won out of games started, and your best time."),
        root.t("• No moves left appears when no series of moves can turn up a card or join two cards of a suit."),
        "",
        root.t("<b>Options.</b>"),
        root.t("• Put finished suits aside: on. Off leaves a finished suit in its column."),
        root.t("• Highlight playable cards: on. A blue bar marks every face-up card that has somewhere to go."),
        root.t("• Show stuck warning: on. Shows No moves left in the header and under the cards."),
        "",
        root.t("<b>Tips.</b> Free a column early and keep a King ready for it. Turn up the face-down cards first. Dealing the reserve covers three columns, so hold it back until you need it.")
    ].join("\n")
}
