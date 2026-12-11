import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Decode a famous line. Every letter has been swapped for another letter in a fixed secret code, and you must work out which code letter stands for which real letter."),
        "",
        root.t("<b>The code.</b> The same code letter always means the same real letter, and no letter stands for itself. Spaces, capitals and punctuation are kept as they are, so word lengths and single-letter words give you clues."),
        "",
        root.t("<b>Controls.</b>"),
        root.t("• Tap a code letter at the top. It turns blue and every copy of it is selected."),
        root.t("• Tap a real letter in the grid below to fill it in. Tap Clear to empty the selected letter."),
        root.t("• Check marks wrong guesses in red and counts the right ones."),
        root.t("• Hint fills in the selected letter, or the first empty one, and ends the unaided count for this quote."),
        root.t("• Next quote starts a new quote. Quotes are not repeated until you have seen them all."),
        "",
        root.t("<b>Solving tips.</b>"),
        root.t("• Look for one-letter words: they are usually A or I."),
        root.t("• Common short words such as THE, AND, THAT, IS and OF show up often. Try them against the word shapes you see."),
        root.t("• Apostrophes and word endings like -ED, -ING or -LY are quick wins."),
        root.t("• A letter can never stand for itself, so you can rule out one possibility for each code letter."),
        root.t("• Fill in the letters you are sure of first: each one makes the rest easier."),
        "",
        root.t("<b>Scoring.</b> The top line counts quotes solved and how many were solved without a hint. Progress is saved, so you can pick up where you left off.")
    ].join("\n")
}
