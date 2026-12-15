import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Sevens (also called Fan Tan or Domino) is a race to get rid of your cards. Be the first to play your last card."),
        "",
        root.t("<b>Setup.</b> The whole 52-card deck is dealt round the table between you and 2 to 4 computer players (some hands get one card more). The player who holds the 7 of diamonds starts and must play it."),
        "",
        root.t("<b>The table.</b> There is one row for each suit, from A on the left to K on the right. A row is built outwards from its 7: a 6 goes next to the 7, then the 5, down to the A; an 8 goes next to the 7, then the 9, up to the K."),
        "",
        root.t("<b>A turn.</b> You must play a card if you can. You may play any 7 that is not yet on the table, or the card next to either end of a row (one lower than the lowest card, or one higher than the highest). Tap a card to play it. If you have no card that fits, you pass."),
        "",
        root.t("<b>Scoring.</b> When someone plays their last card the round ends. Everybody else scores the cards they still hold (1 point per card), and the lowest total after all rounds wins the match. A tie for the lowest total shares the win."),
        "",
        root.t("<b>Options.</b>"),
        root.t("• <i>Computer players</i> (2–4), <i>rounds</i> (1, 3, 5 or 10) and the <i>starting seven</i> (7 of diamonds, or 7 of hearts) apply from the next match."),
        root.t("• <i>Pass penalty</i>: each time somebody passes they pay one chip into the pot. The winner of the round takes the pot. Chips are shown next to the score."),
        root.t("• <i>Scoring</i>: with <i>Chips</i>, each player who is left with cards pays the winner one chip per card, and the match is won by whoever has the most chips (including the pot and the penalties). With <i>Cards left</i> the chips from the pass penalty are only a side score."),
        root.t("• <i>Computer level</i>: Easy plays any legal card. Normal and Hard prefer cards that free their own cards behind them; Hard also avoids freeing cards the others hold."),
        root.t("• <i>Computer speed</i>: Instant, or a short or long pause so you can follow each move."),
        root.t("• <i>Play my only legal card automatically</i>, <i>pass automatically</i> when you can't play, and <i>highlight the cards I can play</i> (a green frame)."),
        "",
        root.t("<b>Hint.</b> The Hint button suggests a card and says why. Your record of matches won and lost, and the game in progress, are saved."),
        "",
        root.t("<b>Tips.</b> A 7 can always be played later, so keep your sevens as a reserve for when nothing else fits. Play the cards that free your own cards behind them, and hold back the cards that would free many cards for the others: a card you keep can block a whole suit.")
    ].join("\n")
}
