import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Unscramble six everyday words. The letters of each word have been shuffled, and you rebuild the word from them."),
        "",
        root.t("<b>Round.</b> Each round has six words. Solve them one after another to score up to 60 points."),
        "",
        root.t("<b>Scoring.</b>"),
        root.t("• Solve a word without a hint: 10 points."),
        root.t("• Solve a word after a hint: 5 points."),
        root.t("• Skip a word: 0 points, and the answer is shown."),
        "",
        root.t("<b>Controls.</b>"),
        root.t("• Tap the scrambled letters in the middle row, one at a time, to spell the word in the top row."),
        root.t("• Tap a letter in the top row to take it back out."),
        root.t("• Clear empties the top row."),
        root.t("• Hint tells you the first letter and the length of the word."),
        root.t("• Shuffle mixes the letters of the current word again without losing points."),
        root.t("• When the top row is full, the game checks the answer automatically. A correct word moves you on. A wrong one stays on screen so you can take letters back out."),
        root.t("• The dots above show each word: green is solved, amber is solved with a hint, grey is skipped."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Say the letters out loud. Common endings like -ING, -ER, -LE and -ED often stand out first."),
        root.t("• Look for double letters and vowels; most words have a vowel every second or third letter."),
        root.t("• Rare letters like Q, X, Z, J and K are the easiest clues: find the one spot where each one fits."),
        root.t("• Shuffle when you feel stuck. A new order can make the word jump out.")
    ].join("\n")
}
