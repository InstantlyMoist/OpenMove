import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Guess the secret word letter by letter before the drawing of the hanged man is complete."),
        "",
        root.t("<b>Setup.</b> The computer picks a random word of 4 to 11 letters. Each letter is shown as an empty dash."),
        "",
        root.t("<b>Turn.</b> Guess a letter. If the word contains it, every occurrence is revealed. If not, that is one wrong guess and another part is added to the drawing: head, body, two arms, two legs, and finally the face. You may make 7 wrong guesses; the seventh one loses."),
        "",
        root.t("<b>Scoring / winning.</b> Win by completing the word before the drawing is finished. Wins and losses are tallied in the header for this session."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap a letter on the keyboard. Used letters dim; correct guesses are filled in black."),
        root.t("• The line under the word shows how many guesses are left."),
        root.t("• \"Saved!\" means you won; \"Hanged\" means you lost (the word is revealed in red). The <i>New word</i> button picks another word at any time (it lights up when the round is over). The W/L tally resets when you leave the app."),
        "",
        root.t("<b>Tips.</b> Start with vowels, E and A especially, then common consonants like R, S, T, N, L. Use word lengths and revealed letters to think of patterns such as -ING or -ER endings.")
    ].join("\n")
}
