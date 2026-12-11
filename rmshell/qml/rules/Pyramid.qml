import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Remove all 28 cards of the pyramid by pairing cards that add up to 13."),
        "",
        root.t("<b>Card values.</b> Ace 1, 2-10 face value, Jack 11, Queen 12, King 13. A King is removed on its own. Other pairs: A+Q, 2+J, 3+10, 4+9, 5+8, 6+7."),
        "",
        root.t("<b>Setup.</b> 28 cards are laid out as a pyramid of seven rows (1 card at the top up to 7 at the bottom). The remaining 24 form the stock."),
        "",
        root.t("<b>Free cards.</b> A card may be used only when it is uncovered, meaning no cards remain on the two cards that overlap it from below. The bottom row is always free. Covered cards are shown faded."),
        "",
        root.t("<b>Turn.</b> Remove a free King alone, or two free cards (pyramid or the top waste card) that sum to 13. Tap the stock to flip a card onto the waste pile. Only the top waste card can be paired. When the stock is empty you may recycle the waste back into the stock, up to 2 times."),
        "",
        root.t("<b>Scoring.</b> 5 points per card removed plus 100 bonus for clearing the whole pyramid. The header shows points and cards left."),
        "",
        root.t("<b>How to play here.</b> Tap a free card to select it (tapping a King removes it immediately), then tap its partner. Tap the same card again to deselect. Tap the stock to draw; the number under it shows cards left and redeals remaining. Tap the waste card to use it. \"New game\" starts a fresh deal."),
        "",
        root.t("<b>Tips.</b> Clear cards from the top of the pyramid downward in a way that frees the most cards. Watch the remaining Kings and the cards you need to make pairs, do not pair a card if its other partner is buried.")
    ].join("\n")
}
