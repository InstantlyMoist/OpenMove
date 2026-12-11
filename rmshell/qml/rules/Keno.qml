import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Win chips by picking numbers from 1 to 80 and seeing how many of them come up in a draw."),
        "",
        root.t("<b>How a game works.</b>"),
        root.t("1. Pick between 1 and 10 numbers by tapping the grid. These are your <i>spot</i> (5 picks means a 5-spot game)."),
        root.t("2. Set your bet with the chip buttons."),
        root.t("3. Press Draw. The machine picks 20 different numbers from the 80 at random."),
        root.t("4. Count your <b>hits</b>: the picks that match a drawn number. The pay table shows what your hit count returns."),
        "",
        root.t("<b>Payouts.</b> The table lists the total return for each chip you bet, and that includes your stake. For example, ×12 turns 25 chips into 300. Hits you did not reach pay nothing. The row that matches your hit count is highlighted after each draw."),
        "",
        root.t("<b>Controls.</b> Quick pick chooses five random numbers for you. Clear removes your picks. Changing a pick clears the last draw, so you can see fresh results for a new selection. Your picks stay when you draw again, so you can keep playing the same numbers."),
        "",
        root.t("<b>Odds.</b> Keno is a lottery-style game. The chance of hitting every number you pick is low, and the house keeps about 27 percent of what is wagered over time. Small spots (1 to 3 numbers) hit more often; large spots pay much more when they do hit."),
        "",
        root.t("<b>Tips.</b> Pick numbers that feel right to you, since no choice improves your odds. Keep bets small so a run of misses does not take your bank.")
    ].join("\n")
}
