import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Score 100 points over several hands by melding your cards and keeping the leftover cards (<i>deadwood</i>) as low as possible."),
        "",
        root.t("<b>Cards.</b> Standard 52-card deck, ace low. Ace = 1 point, 2–10 = face value, J, Q, K = 10 points each."),
        "",
        root.t("<b>Melds.</b>"),
        root.t("• A <i>set</i>: three or four cards of the same rank (7♠ 7♥ 7♦)."),
        root.t("• A <i>run</i>: three or more cards in sequence of the same suit (4♣ 5♣ 6♣). Ace is low only: A-2-3 is a run, Q-K-A is not."),
        root.t("Cards that are in no meld are <b>deadwood</b>; their points are added up. Lower is better."),
        "",
        root.t("<b>Setup.</b> Each player gets 10 cards. One card is turned face up as the discard pile; the rest is the stock. The player who did not deal acts first."),
        "",
        root.t("<b>Opening.</b> The first player may take the upcard or pass. If they pass, the dealer may take it or pass. If both pass, the first player must draw from the stock."),
        "",
        root.t("<b>Turn.</b> Draw one card (top of the stock or the top of the discard pile), then discard one card. You may not discard the card you just picked up from the discard pile. You then have 10 cards again."),
        "",
        root.t("<b>Knocking.</b> After drawing, if the deadwood in your hand is 10 points or less once you discard, you may <b>knock</b> by discarding face-up and ending the hand. If you have <b>no</b> deadwood at all you go <b>gin</b>."),
        "",
        root.t("<b>Laying off.</b> When someone knocks (not gin), the opponent may lay off their deadwood cards onto the knocker's melds: a fourth card of the same rank onto a set, or a card continuing a run at either end. This lowers their deadwood."),
        "",
        root.t("<b>Scoring a hand.</b>"),
        root.t("• <b>Knock:</b> if the knocker's deadwood is lower, they score the difference."),
        root.t("• <b>Gin:</b> the knocker scores 20 plus the opponent's deadwood (no laying off against gin)."),
        root.t("• <b>Undercut:</b> if the opponent's deadwood is equal or lower than the knocker's after laying off, the opponent scores 25 plus the difference."),
        root.t("• If the stock is down to 2 cards and the player discards without knocking, the hand is drawn and nobody scores."),
        "",
        root.t("<b>Winning the game.</b> First to 100 points ends the game. The winner adds a 100-point game bonus, and each player adds 20 points for every hand they won. Higher total wins."),
        "",
        root.t("<b>How to play here.</b> Your 10 or 11 cards are shown sorted for you: tinted cards belong to a meld (each meld has its own tint), untinted cards are deadwood. Tap <b>Draw stock</b> or <b>Take discard</b>, then tap a card to select it and tap <b>Discard</b>. The line above your hand tells you how much deadwood you would have. When it is 10 or less the <b>Knock</b> button lights up; at 0 it says <b>GIN!</b>. The bot's cards are revealed after each hand. Your game record and the score are saved."),
        "",
        root.t("<b>Tips.</b> Take the discard only if it completes or nearly completes a meld. Throw high cards (10s and face cards) early. Don't knock with 10 deadwood too eagerly: the opponent can undercut you. If the bot keeps picking up a suit, don't feed it.")
    ].join("\n")
}
