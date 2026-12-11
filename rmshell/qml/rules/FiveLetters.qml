import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Work out a secret five-letter English word in six guesses or fewer."),
        "",
        root.t("<b>Setup.</b> The computer picks a hidden common word. You can't see it. There are two modes: <b>Daily</b> (one word per calendar day, the same all day, one attempt) and <b>Endless</b> (a fresh random word whenever you like)."),
        "",
        root.t("<b>Turn.</b> Type any real five-letter word and press Enter. Each letter of your guess is coloured to tell you how close it is:"),
        root.t("• <b>Green</b> — the letter is in the word and in exactly this position."),
        root.t("• <b>Amber</b> — the letter is in the word, but in a different position."),
        root.t("• <b>Grey</b> — the letter is not in the word (or you've already used up all copies of it)."),
        root.t("Repeated letters are counted fairly: if the secret word has one E and you guess a word with two Es, only one of them is marked green or amber."),
        "",
        root.t("<b>Scoring / winning.</b> You win by guessing the word exactly. Fewer guesses is better. After six wrong guesses you lose and the word is revealed. Your daily streak counts consecutive days you solved the daily word, and a missed daily resets it to zero."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap the on-screen letters to fill the row; ← deletes the last letter."),
        root.t("• Enter submits. Words not in the built-in word list are rejected and don't cost a guess."),
        root.t("• The keyboard letters take the colour of the best clue you've found for them."),
        root.t("• Daily / Endless switch mode; your progress in each is saved. New word (Endless) starts another puzzle."),
        "",
        root.t("<b>Tips.</b> Open with a word full of common letters (like CRANE or SLATE) and different vowels. Use later guesses to test new letters rather than repeating known greys. Remember green letters stay fixed, so think about which letters could fill the gaps.")
    ].join("\n")
}
