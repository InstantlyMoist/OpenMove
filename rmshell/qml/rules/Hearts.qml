import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Finish with the LOWEST score. The game ends when anyone reaches 100 points; the lowest total wins. You play against three computer players (Ada, Bram, Cees)."),
        "",
        root.t("<b>Cards that score.</b> Every heart is 1 point and the Queen of Spades is 13 points. A hand holds 26 points in total. You want to avoid taking them."),
        "",
        root.t("<b>Setup.</b> A standard 52-card deck is dealt, 13 cards each. Ace is high."),
        "",
        root.t("<b>Passing.</b> Before playing, each player passes 3 cards. The direction rotates every hand: left, right, across, then no pass. Passing high hearts, the Queen of Spades and other high cards is usually wise."),
        "",
        root.t("<b>Playing a trick.</b>"),
        root.t("• The player holding the 2 of Clubs must lead it to start the first trick."),
        root.t("• Others must follow suit if they can. If they cannot, they may play any card (on the first trick they may not play a scoring card if they have any other card)."),
        root.t("• The highest card of the suit led wins the trick; that player takes all four cards and leads next."),
        root.t("• You may not lead a heart until hearts are \"broken\" (someone has played a heart), unless you hold only hearts."),
        "",
        root.t("<b>Scoring a hand.</b> Add up the hearts and Queen of Spades each player took. <b>Shooting the moon:</b> if one player takes all 13 hearts and the Queen of Spades, that player scores 0 and everyone else gets 26."),
        "",
        root.t("<b>How to play here.</b> At the start of a hand the top message says how many cards to pass and in which direction. Tap 3 of your cards (they lift up; tap again to deselect) and press \"Pass these 3\". Then tap a card to play it. Cards that are not legal are dimmed and cannot be played. The row above the table shows each player's total, points taken this hand (+n) and cards left; a dot shows whose turn it is. After the hand tap \"Next hand\". When the game ends tap \"New game\"."),
        "",
        root.t("<b>Tips.</b> Get rid of high cards in the suit early. Try to dump the Queen of Spades on someone else. Watch for a player collecting every heart.")
    ].join("\n")
}
