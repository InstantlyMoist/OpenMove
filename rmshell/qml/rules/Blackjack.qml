import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Beat the dealer by getting a hand total closer to 21 than the dealer's, without going over 21 (a \"bust\")."),
        "",
        root.t("<b>Card values.</b> Number cards are worth their number. J, Q and K are worth 10. An Ace is worth 11 or 1, whichever helps you more. A hand where an Ace is still counted as 11 is called <i>soft</i>."),
        "",
        root.t("<b>Setup.</b> You place a bet, then you and the dealer each get two cards. One dealer card is face down. A 6-deck shoe is used and reshuffled when fewer than 60 cards remain."),
        "",
        root.t("<b>Your turn.</b>"),
        root.t("• <b>Hit</b> takes another card. Go over 21 and you bust and lose at once."),
        root.t("• <b>Stand</b> keeps your total and ends your turn."),
        root.t("• <b>Double</b> (only on your first two cards) doubles your bet, gives you exactly one more card, then your turn ends."),
        root.t("• There is no splitting, insurance or surrender here. Reaching exactly 21 stands automatically."),
        "",
        root.t("<b>Dealer.</b> The dealer reveals the hidden card and must keep drawing until reaching 17 or more. In this version the dealer also draws on a soft 17. If you bust, the dealer does not draw."),
        "",
        root.t("<b>Winning.</b>"),
        root.t("• Blackjack (an Ace plus a 10-value card as your first two cards) pays 3:2 (bet 50 wins 75), unless the dealer also has blackjack, which is a push."),
        root.t("• Normal win pays 1:1. Dealer busts: you win."),
        root.t("• Higher total wins; equal totals are a <b>push</b> and your bet is returned."),
        root.t("• Dealer blackjack beats everything except your own blackjack."),
        "",
        root.t("<b>How to play here.</b> Pick a bet (10, 25, 50, 100 or 250) with the BET buttons, then tap Deal. Use Hit, Stand and Double. Your chips are shared with the other casino games. If you drop below 10 chips, tap \"Out of chips\" to refill to 1000. The bottom line counts your wins and losses."),
        "",
        root.t("<b>Tips.</b> Always hit 11 or less. Stand on hard 17+. Double on 10 or 11 when the dealer shows a weak card. Against a dealer 2-6 (likely to bust), stand on 12-16; against 7 or higher, hit them.")
    ].join("\n")
}
