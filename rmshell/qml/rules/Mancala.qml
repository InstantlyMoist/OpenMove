import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Mancala is a family of ancient seed-sowing games. Here you can play three of them against the tablet: Kalah (the default), Oware and Toguz Kumalak. Pick one under Options; it applies from the next game. You always move first and you own the bottom row; seeds always run <b>anticlockwise</b>: along your row to the right, then along the tablet's row from right to left."),
        "",
        root.t("<b>Kalah.</b> 6 houses per side with 4 seeds each, and a store on each side (yours is on the right, the tablet's on the left). Collect more seeds in your store than the tablet."),
        root.t("• Sowing: lift all seeds out of one of your houses and drop them one at a time into the following houses, including your own store but not the opponent's store. With 13 or more seeds the house you started from gets a seed too."),
        root.t("• Extra turn: if your last seed lands in your own store, you move again."),
        root.t("• Capture: if your last seed lands in an empty house on your side and the house opposite has seeds, you put those seeds and your last seed in your store."),
        root.t("• End: when all six houses of one side are empty, the other player puts the seeds on their own side into their store. More than 24 wins; 24-24 is a draw."),
        "",
        root.t("<b>Oware</b> (abapa, West Africa). 6 houses per side with 4 seeds each, no stores: captured seeds go to a tally. You tap one of your houses (numbered 1 to 6 from the left)."),
        root.t("• Sowing: lift all seeds out of a house and drop one in each following house. With 12 or more seeds the house you started from is skipped on every lap."),
        root.t("• Capture: if your last seed makes a house on the <i>opponent's</i> side hold exactly 2 or 3 seeds, you take them. Then the house before it is checked the same way, and so on backwards, as long as it is still on the opponent's side and holds 2 or 3."),
        root.t("• Grand slam: a move that would capture all of the opponent's seeds captures nothing."),
        root.t("• Feeding: if the opponent has no seeds, you must make a move that gives them some. If no move can, the game ends and you keep the seeds on your side."),
        root.t("• End: the first player with more than 24 seeds wins at once. The game also ends when a player cannot move (each side's seeds go to its owner), or after 100 moves in a row without a capture (both players' moves count), or when the same position comes up a third time (in both cases each side's seeds go to its owner). 24-24 is a draw."),
        "",
        root.t("<b>Toguz Kumalak</b> (Kazakhstan). 9 houses per side with 9 stones each, and a tally for each player."),
        root.t("• Sowing: lift all stones out of a house and drop the first one back into the same house, then one in each following house. A single stone just moves to the next house."),
        root.t("• Capture: if your last stone lands on the opponent's side and makes the house hold an <i>even</i> number, you take all of them."),
        root.t("• Tuzdyk: if your last stone makes a house on the opponent's side hold exactly 3, that house becomes your tuzdyk (marked ★) and its 3 stones are yours. From then on every stone that lands in it goes to your tally. Each player may have only one tuzdyk, it cannot be the opponent's 9th house, and it cannot have the same number as the opponent's tuzdyk."),
        root.t("• End: more than 81 of the 162 stones wins at once. If a player has no stones to move, the game ends and each player takes the stones on their own side. 81-81 is a draw."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• On your turn, tap one of your houses (blue outline). Empty houses can't be chosen. Dots show a few seeds, the number shows how many there are."),
        root.t("• With <b>Preview the sowing</b> on (the default), the first tap on a house shows what it would do: +n on every house that gets seeds and a note about captures; tap the same house again to play it. Tap another house to change your mind. With it off, one tap plays."),
        root.t("• With <b>Auto-play the only move</b> on (the default), a move that is your only choice is played for you after a moment."),
        root.t("• The tablet answers after a pause that you can set to Instant, Short pause (the default) or Slow. The house where the last seed landed is shaded amber, and the line at the top says what happened."),
        root.t("• Tablet strength: Easy, Normal (the default) or Hard, under Options; it applies from the tablet's next move."),
        root.t("• <b>Hint</b> shows a good move for you and why. <b>New game</b> restarts. Wins, losses and draws are remembered for each game."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Kalah: the house with N seeds that is N houses from your store gives a free move; chain them, nearest the store first."),
        root.t("• Oware: keep seeds in your own houses for later; houses with 1 or 2 seeds on your side are targets."),
        root.t("• Toguz Kumalak: an early tuzdyk is worth a lot, because it pays you for the rest of the game.")
    ].join("\n")
}
