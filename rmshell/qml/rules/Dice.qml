import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>How to use.</b> A simple randomiser for games and decisions."),
        "",
        root.t("<b>Modes.</b> Tap a tab at the top:"),
        root.t("• <b>Dice</b> - rolls ordinary six-sided dice. Use the \"-\" and \"+\" buttons to choose 1 to 6 dice (the default is two). The total of all dice is shown below."),
        root.t("• <b>Coin</b> - flips a fair coin: Heads or Tails."),
        root.t("• <b>1-100</b> - picks a whole number from 1 to 100."),
        root.t("• <b>Yes / No</b> - gives Yes, No or sometimes Maybe (Maybe is rarer than the others)."),
        "",
        root.t("<b>Rolling.</b> Tap the big Roll button for a new result. Switching mode clears the previous result. Results are completely random each time."),
        "",
        root.t("<b>Tips.</b> Use Dice for board games, Coin to settle a tie, 1-100 for raffles or percentage rolls, and Yes / No for quick decisions.")
    ].join("\n")
}
