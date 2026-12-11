import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Work out a secret code of four coloured pegs, in the right order, within 10 guesses. This is the classic game \"Mastermind\"."),
        "",
        root.t("<b>Setup.</b> The computer secretly picks four colours from six (R red, B blue, G green, Y yellow, K black, P purple). By default a colour may appear more than once; you can switch that off."),
        "",
        root.t("<b>Turn.</b> Make a guess of four colours. After each guess you get feedback pegs: a solid <b>black</b> peg for each peg that is the right colour in the right place; a <b>hollow ring</b> for each peg that is the right colour in the wrong place. The feedback does not say which of your pegs is which. Each secret peg counts at most once. Use the clues to narrow the possibilities."),
        "",
        root.t("<b>Scoring / winning.</b> You win by getting four black pegs. You have 10 guesses; if you use them all the code is revealed and you lose. The fewer guesses, the better."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap a colour at the bottom to place it in the next slot of the current row (up to four). Tap a peg in the current row to remove it (later pegs shift left). <i>Clear</i> empties the row."),
        root.t("• Press <i>Check</i> (it lights up when the row has four pegs) to submit. Feedback appears at the right of each row, black first and then rings."),
        root.t("• <i>Dupes: on/off</i> toggles whether the secret can contain repeated colours; changing it starts a new game. With dupes off, all four secret colours are different."),
        root.t("• When the game ends, the code is shown and the button becomes <i>New code</i>."),
        "",
        root.t("<b>Tips.</b> Start with two colours twice, such as R R B B. Use the feedback total to learn how many of each colour the code has. With dupes off the game is easier because you know all colours are distinct.")
    ].join("\n")
}
