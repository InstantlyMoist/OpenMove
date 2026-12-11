import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Race the computer around the peg board. The first player to reach 121 points wins."),
        "",
        root.t("<b>Deal.</b> Each player gets six cards. Each player then gives two cards to the <b>crib</b>, a bonus hand that belongs to the dealer. Dealing swaps every hand."),
        "",
        root.t("<b>Starter.</b> The top card of the rest of the deck is turned up: the starter. If it is a jack, the dealer scores 2 points (his heels)."),
        "",
        root.t("<b>Pegging.</b> The non-dealer plays first. Players take turns laying a card on the table and say the running count, which may not go over 31. Points are scored for:"),
        root.t("• reaching exactly 15 (2 points) or 31 (2 points)"),
        root.t("• a pair of the same rank played in a row: 2 points; three of a kind: 6; four: 12"),
        root.t("• a run of three or more ranks in a row, played in any order: 1 point per card"),
        root.t("• the last card of a count when the other player cannot play (a go): 1 point"),
        "",
        root.t("Aces count 1, picture cards count 10. When a player cannot play, the other player scores the last card and the count starts again at 0."),
        "",
        root.t("<b>Counting the hands.</b> The non-dealer counts first, then the dealer, then the dealer's crib. Each hand counts these with the starter card:"),
        root.t("• fifteens: every group of cards that adds to 15 scores 2"),
        root.t("• pairs: 2 each (pair royal 6, double pair royal 12)"),
        root.t("• runs: the length of each run, times the number of ways it is made"),
        root.t("• flush: 4 for four cards of one suit, 5 if the starter is that suit too (the crib needs all five)"),
        root.t("• his nobs: a jack in your hand of the same suit as the starter scores 1"),
        "",
        root.t("<b>How to play here.</b> Tap two cards to throw them into the crib, then press the button. In the peg phase tap a card to play it; dimmed cards would go over 31. The computer plays on its own. The count is shown on the table. Each count shows every scoring combination, so you can see where the points come from. Press Add to score each hand, then Next hand.")
    ].join("\n")
}
