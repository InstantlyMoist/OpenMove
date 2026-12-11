import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Win chips by guessing where the ball will land on a European roulette wheel. The wheel has 37 pockets: the numbers 1 to 36 plus a single green 0."),
        "",
        root.t("<b>Placing bets.</b> Pick a chip value at the bottom, then tap any area of the table to put one chip there. Tap the same area again to stack more. Chips are taken from your bank as soon as you place them."),
        "",
        root.t("<b>Inside bets</b> (on or near numbers):"),
        root.t("• Straight: one number, pays 35 to 1"),
        root.t("• Column (2 to 1): the 12 numbers of one vertical column"),
        root.t("• Dozen (2 to 1): 1st 12 is 1–12, 2nd 12 is 13–24, 3rd 12 is 25–36"),
        "",
        root.t("<b>Outside bets</b> (pay 1 to 1):"),
        root.t("• 1–18 or 19–36"),
        root.t("• Even or Odd (zero loses)"),
        root.t("• Red or Black (zero loses)"),
        "",
        root.t("<b>Winning.</b> When the wheel stops, every bet that covers the number is paid. A winning bet returns your stake plus its payout. Losing bets are gone. Zero is green and only the straight-up 0 wins; all outside bets lose."),
        "",
        root.t("<b>Controls.</b> Spin resolves the round. Undo takes back your last chip. Clear returns every chip on the table. Repeat places last round's bets again if you can afford them. The row of numbers under the result shows recent spins; the wheel line lists the pockets physically next to the result."),
        "",
        root.t("<b>Odds.</b> Each bet has a 1 in 37 chance per number covered, so the house keeps about 2.7 percent of every chip wagered in the long run. Outside bets win about 48.6 percent of the time, inside bets less often but pay more. No system of bets changes the expected loss."),
        "",
        root.t("<b>Tips.</b> Play small and steady: the wheel has no memory, so a streak of reds does not make black more likely. Set yourself a budget and stop when it is gone.")
    ].join("\n")
}
