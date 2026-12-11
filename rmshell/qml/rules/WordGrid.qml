import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Find as many words as possible in a 4×4 grid of letters before the three minutes run out. This is the game \"Boggle\"."),
        "",
        root.t("<b>Setup.</b> Sixteen letter cubes are shaken and laid out in a grid. One tile shows \"Qu\" (Q always comes as Qu)."),
        "",
        root.t("<b>Turn.</b> Make a word by chaining letters that touch each other: each next letter must be a neighbour of the last one, up, down, left, right or diagonally. You may not use the same tile twice in one word. Words must be at least 3 letters and in the dictionary. Each word counts only once."),
        "",
        root.t("<b>Scoring / winning.</b> Words score by length: 3–4 letters = 1 point, 5 = 2, 6 = 3, 7 = 5, 8 or more = 11. Beat your own best score; there is no opponent."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• You have 3:00. The header shows the clock and your points."),
        root.t("• Tap tiles one after another to trace a word. The word you are building shows at the top; the latest tile is blue. Tap a tile already in your path to cut the path back to just before it. Tapping a tile not touching the last one starts a new path from there."),
        root.t("• Press <i>Enter word</i> once you have at least 3 letters. The message line says \"Too short\", \"Already found\", \"Not in the word list\" or the points you earned. <i>Clear</i> drops your current path. Found words appear below in green."),
        root.t("• <i>End round</i> stops the clock early. At the end, the words you missed are listed in grey (up to 60, longest first) and your best score is saved."),
        root.t("• <i>New grid</i> starts another round."),
        "",
        root.t("<b>Tips.</b> Look for common endings like -ING, -ED, -ER and -S, and for short words first, since they are quick points. Long words are worth a lot, so keep scanning for them.")
    ].join("\n")
}
