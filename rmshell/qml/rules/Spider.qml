import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Clear the table by assembling eight complete runs of one suit from King down to Ace. Each completed run is removed automatically."),
        "",
        root.t("<b>Setup.</b> Two decks (104 cards) are used. Ten columns are dealt: the first four have 6 cards, the rest 5, and only the top card of each is face up. The other 50 cards form the stock, dealt later 10 at a time. You choose 1, 2 or 4 suits (fewer suits is easier; the cards are still two full decks' worth of ranks)."),
        "",
        root.t("<b>Moves.</b>"),
        root.t("• Move a card onto a column whose top card is exactly one rank higher. The suit does not matter for the destination."),
        root.t("• To move several cards at once they must all be of the same suit and in descending order (for example 7, 6, 5 of spades)."),
        root.t("• An empty column may take any card or run."),
        root.t("• When you uncover a face-down card it is turned face up."),
        root.t("• Deal a new row from the stock (one card face up on every column) when you are stuck. All columns must be non-empty before you may deal."),
        "",
        root.t("<b>Winning.</b> Eight K to A same-suit runs removed (\"8/8 runs\")."),
        "",
        root.t("<b>How to play here.</b> Tap a card that starts a valid same-suit descending run to select it, then tap the destination column (or an empty column). Tap the same column again to deselect. A red hint explains illegal taps. Buttons: \"Deal row (n)\" shows how many deals are left, \"Undo\" (up to 40 moves), the suit button that cycles 1, 2 or 4 suits and starts a new game, and \"New\". The game is saved automatically."),
        "",
        root.t("<b>Tips.</b> Try to empty a column early, build in one suit as much as possible, and prefer moves that uncover face-down cards. Deal a row only as a last resort.")
    ].join("\n")
}
