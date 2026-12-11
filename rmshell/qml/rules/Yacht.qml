import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Score as many points as you can over 13 turns by rolling five dice for combinations. This is a solitaire version of the dice game Yacht, a cousin of Yahtzee."),
        "",
        root.t("<b>Setup.</b> Five dice and a score sheet with 13 categories. Each category can be used exactly once per game."),
        "",
        root.t("<b>Turn.</b> Roll all five dice. You may then keep any dice you like and reroll the rest, up to two more times (three rolls in all). After your last roll, or earlier if you wish, you must write a score in one empty category. If your dice don't fit, you must still pick a category and score zero in it."),
        "",
        root.t("<b>Categories.</b>"),
        root.t("• Ones to Sixes: the sum of the dice showing that number (four 5s = 20)."),
        root.t("• Three of a kind: if at least three dice match, the sum of all five dice; else 0."),
        root.t("• Four of a kind: if at least four match, the sum of all five dice; else 0."),
        root.t("• Full house: three of one number and two of another = 25."),
        root.t("• Small straight: four in a row (1-2-3-4, 2-3-4-5 or 3-4-5-6) = 30."),
        root.t("• Large straight: five in a row (1-2-3-4-5 or 2-3-4-5-6) = 40."),
        root.t("• Yacht: all five the same = 50."),
        root.t("• Chance: any dice, the sum of all five."),
        "",
        root.t("<b>Scoring / winning.</b> Your total is the sum of all categories, plus a 35-point bonus if Ones to Sixes add up to 63 or more (that's three of each number). The game ends after 13 turns. Your best total is saved. This version has no extra-Yacht bonus, and five of a kind does not count as a Full house."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Press the big button at the bottom to <i>Roll</i> (it shows rolls left). The first roll rolls all dice."),
        root.t("• After a roll, tap dice to hold them (held dice are marked); tap again to release. Held dice are kept on your next roll. You can't hold after the third roll."),
        root.t("• After rolling, every open category shows the points it would give (green if above zero). Tap a category to score it; that ends your turn. Used categories show their score and are greyed out."),
        root.t("• Under the sheet: Upper total out of 63 and your running Total. When all 13 are filled, the button shows your final score and starts a new game."),
        "",
        root.t("<b>Tips.</b> Early on, go for the upper section: aim for three of each number to get the bonus. Keep pairs and triples. Dump a bad roll in Yacht or Ones rather than waste a good category.")
    ].join("\n")
}
