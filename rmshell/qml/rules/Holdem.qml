import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Win chips by holding the best five-card poker hand at showdown, or by making everyone else fold. You play against three computer players (Ada, Bram, Cees)."),
        "",
        root.t("<b>Setup.</b> Everyone starts with 1000 chips. One player holds the dealer button (marked D). The player after the button posts the small blind (10), the next posts the big blind (20). Heads-up (two players left), the dealer posts the small blind. Each player gets two private cards (hole cards)."),
        "",
        root.t("<b>Betting rounds.</b> On your turn you may:"),
        root.t("• <b>Fold</b> - give up your hand and your chips in the pot."),
        root.t("• <b>Check</b> - bet nothing (only if nobody has bet this round)."),
        root.t("• <b>Call</b> - match the current bet."),
        root.t("• <b>Raise</b> - increase the bet; others must call the new amount or fold."),
        root.t("• <b>All-in</b> - bet every chip you have."),
        root.t("A round ends when everyone still able to act has matched the bet."),
        "",
        root.t("<b>The streets.</b>"),
        root.t("1. Pre-flop: betting after hole cards (starts left of the big blind)."),
        root.t("2. Flop: three shared cards face up, then betting."),
        root.t("3. Turn: a fourth shared card, then betting."),
        root.t("4. River: a fifth shared card, then final betting."),
        root.t("Betting after the flop starts left of the dealer."),
        "",
        root.t("<b>Showdown.</b> Make your best five cards from your two hole cards plus the five shared cards (any mix). Best hand wins the pot. Ranking, high to low: royal flush, straight flush, four of a kind, full house, flush, straight, three of a kind, two pair, pair, high card. Ties split the pot. If a player is all-in for less, side pots are made so they can only win what they matched."),
        "",
        root.t("<b>Winning the game.</b> Play hand after hand. You are out when you have no chips; you win by taking everyone's chips."),
        "",
        root.t("<b>How to play here.</b> Tap Deal to start each hand. When it is your turn four buttons appear: Fold, Check/Call, Raise to (a preset amount: the current bet plus the larger of the minimum raise or about half the pot) and All-in. Computer players act after a short \"thinking\" pause. Computer hands are revealed at showdown. The screen shows the pot, the shared cards, each opponent's last action and, for you, the name of your current best hand. \"New table\" resets everyone to 1000 chips. These chips are separate from the casino chips in other games."),
        "",
        root.t("<b>Tips.</b> Pairs, high aces and suited connected cards are good starting hands. Folding weak hands against big raises saves chips. Position matters: acting last is an advantage.")
    ].join("\n")
}
