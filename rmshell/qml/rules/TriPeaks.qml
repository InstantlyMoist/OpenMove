import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Clear all 28 cards of the three peaks onto the waste pile, scoring as many points as possible."),
        "",
        root.t("<b>Setup.</b> 28 cards are laid out in three overlapping pyramids (peaks): 3 cards on the top row, then 6, 9 and finally 10 on the bottom row. The bottom row is face up; each higher card is face down until nothing overlaps it. The other 24 cards are the stock. One stock card is turned over to start the waste pile."),
        "",
        root.t("<b>Turn.</b> A card is <b>available</b> once no card lies on top of it (the two cards beneath a peak card are the ones covering it). You may move any available card onto the waste pile if its rank is <b>one higher or one lower</b> than the top waste card, regardless of suit. The ranks wrap round: an ace goes on a king or a 2, and a king goes on a queen or an ace. If no card fits, turn the top stock card onto the waste pile. You cannot move cards back."),
        "",
        root.t("<b>Scoring.</b>"),
        root.t("• Every card taken from the peaks scores <b>5 × your current streak</b>: the first card in a row is 5, the second 10, the third 15 and so on."),
        root.t("• Drawing from the stock resets the streak to zero."),
        root.t("• Clearing the top card of a peak gives a bonus: 30 for the first peak, 60 for the second, 90 for the third."),
        root.t("• If you clear the whole board, each card left in the stock gives 10 more points."),
        "",
        root.t("<b>End of the game.</b> It ends when the board is cleared, or when the stock is empty and no available card fits the waste."),
        "",
        root.t("<b>How to play here.</b> Tap an available card with a <b>green outline</b> to play it, or tap the face-down stock to draw. Cards that are still buried are shown face down. <b>Undo</b> reverses your last move or draw. Your best score, games played and boards cleared are saved."),
        "",
        root.t("<b>Tips.</b> Think before you play: a long streak is worth far more than many short ones, so look for a chain of cards that links one after another before starting. Prefer to uncover buried cards, particularly ones that open up a peak. Try not to draw from the stock if a play exists, because every draw ends your streak, and an unused stock card is worth 10 at the end.")
    ].join("\n")
}
