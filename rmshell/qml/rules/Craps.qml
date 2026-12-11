import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Win chips by betting on the outcome of the shooter's dice rolls. Two dice are rolled; you bet on whether the shooter wins or loses."),
        "",
        root.t("<b>Come-out roll.</b> Place a line bet, then roll."),
        root.t("• <b>Pass line:</b> a 7 or 11 wins, a 2, 3 or 12 loses (craps)."),
        root.t("• <b>Don't pass:</b> a 2 or 3 wins, a 12 is a push (bar 12, you keep your chips), a 7 or 11 loses."),
        root.t("• Any other total (4, 5, 6, 8, 9, 10) becomes the <b>point</b>. The puck turns ON to show it."),
        "",
        root.t("<b>Point phase.</b> Keep rolling. Pass wins if the point is rolled again before a 7; a 7 first (seven out) loses. Don't pass is the reverse: a 7 wins and making the point loses. Other numbers change nothing."),
        "",
        root.t("<b>Odds.</b> Once a point is set, you may add Odds behind your line bet, up to 3 times the line bet. Odds pay true odds with no house edge: 4 or 10 pays 2 to 1, 5 or 9 pays 3 to 2, 6 or 8 pays 6 to 5. Don't pass odds pay the reverse (1 to 2, 2 to 3, 5 to 6)."),
        "",
        root.t("<b>Controls.</b> Pick a chip, then tap Pass or Don't to place the line bet. Odds adds one chip of odds. Roll throws the dice and settles the round when it ends. The puck shows the current point; the bets panel shows what you have out."),
        "",
        root.t("<b>Tips.</b> The line bet has the lowest house edge on the table (about 1.4 percent). Odds have no edge at all, so taking the maximum odds is the best value available. Avoid the proposition bets, which carry much higher edges.")
    ].join("\n")
}
