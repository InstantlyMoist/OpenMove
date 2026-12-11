import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Win chips by betting on the faces of three dice. Chuck-a-Luck is a fast game of chance with no decisions beyond where to bet."),
        "",
        root.t("<b>Number bets.</b> Bet on a face from 1 to 6. Each die showing your number pays you 1 to 1, so:"),
        root.t("• one matching die pays 1 to 1"),
        root.t("• two matching dice pay 2 to 1"),
        root.t("• three matching dice pay 3 to 1"),
        root.t("If no die shows your number, you lose the stake."),
        "",
        root.t("<b>Big and Small.</b> Bet on the total of the three dice. <b>Small</b> is 4 to 10, <b>Big</b> is 11 to 17. Both pay 1 to 1. A <b>triple</b> (all three dice the same) is a loss for both Big and Small."),
        "",
        root.t("<b>Controls.</b> Pick a chip, then tap a face or Big or Small to place one chip. Roll throws the dice and settles every bet. Undo takes back your last chip, Clear returns all chips on the table, and Repeat places last round's bets again. The face counts at the bottom show how often each face has come up across all rolls."),
        "",
        root.t("<b>Odds.</b> A single face has a 1 in 6 chance per die. The chance of winning a single-number bet is about 42 percent, and the house keeps about 7.9 percent of every chip wagered. Big and Small each lose about 2.8 percent of the time to triples, so they are the same edge on paper."),
        "",
        root.t("<b>Tips.</b> Every bet on this table loses slightly in the long run. Pick the bets you enjoy and keep the stakes small. Number bets are more exciting; Big and Small win more often.")
    ].join("\n")
}
