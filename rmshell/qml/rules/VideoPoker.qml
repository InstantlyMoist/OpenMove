import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Make the best five-card poker hand you can. Any hand of Jacks or better (a pair of J, Q, K or A, or higher) wins a prize."),
        "",
        root.t("<b>Setup.</b> Choose your bet (1 to 5 chips), then you are dealt five cards."),
        "",
        root.t("<b>Turn.</b> Decide which cards to keep (\"hold\"). Cards you do not hold are replaced by new ones from the same deck, once only. Your final five cards are paid by the table."),
        "",
        root.t("<b>Paytable (per 1 chip bet).</b>"),
        root.t("• Royal flush (A-K-Q-J-10 of one suit): 250 (4000 total at the maximum 5-chip bet)"),
        root.t("• Straight flush: 50"),
        root.t("• Four of a kind: 25"),
        root.t("• Full house: 9"),
        root.t("• Flush: 6"),
        root.t("• Straight: 4"),
        root.t("• Three of a kind: 3"),
        root.t("• Two pair: 2"),
        root.t("• Jacks or better (a pair of J, Q, K or A): 1"),
        root.t("Anything lower, including a pair of 10s or less, pays nothing. Multiply by your bet. Payout is a \"9/6 Jacks or Better\" table."),
        "",
        root.t("<b>How to play here.</b> Tap \"Bet\" to cycle your bet 1 to 5 (before dealing). Tap Deal. Tap cards to mark them HELD (tap again to release), then tap Draw. The paytable row for your result lights up. Chips are shared with the other casino games; if you run short tap \"Refill 1000 chips\"."),
        "",
        root.t("<b>Tips.</b> Keep any made pair of Jacks or better, any four-to-a-flush or open four-to-a-straight, and three to a royal. Never keep a kicker with a pair. Bet 5 chips for the big royal-flush bonus.")
    ].join("\n")
}
