import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Turn over all 52 cards. Every card is turned by the rule below, and you win if none of the piles you need runs out."),
        "",
        root.t("<b>Setup.</b> Thirteen piles of four face-down cards are laid out like a clock. Piles 1 to 12 sit around the rim, with the numbers matching the card ranks: Ace 1, Jack 11, Queen 12. The thirteenth pile, King, sits in the centre."),
        "",
        root.t("<b>Turning.</b> The first card comes from the centre pile. Each turn takes the top face-down card of the current pile and places it face up on the pile numbered by its rank. Then that pile becomes the current pile, so the next card comes from it."),
        "",
        root.t("<b>Kings.</b> A King goes to the centre pile, so the centre is the current pile again after a King is turned."),
        "",
        root.t("<b>Losing.</b> If the pile you must turn from has no face-down cards left, the game is lost. This happens when the fourth King is turned before the other piles are finished."),
        "",
        root.t("<b>Winning.</b> The game is won when all 52 cards are turned."),
        "",
        root.t("<b>How the app works.</b>"),
        root.t("• The highlighted pile is the one to turn from."),
        root.t("• Tap TURN CARD to turn the next card. The game plays out on its own, so there are no choices to make."),
        root.t("• Best is the most cards turned in any game."),
        "",
        root.t("<b>Tips.</b> Clock is a game of luck, with no decisions to make. Published estimates put the win chance at roughly one deal in thirteen, so play several deals and watch how far the clock runs.")
    ].join("\n")
}
