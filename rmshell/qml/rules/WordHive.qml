import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Find as many words as you can using seven letters arranged in a honeycomb, and climb the ranks up to Genius."),
        "",
        root.t("<b>Setup.</b> You are given seven letters: one in the middle (shown in amber) and six around it. At least one word uses all seven letters — that is a <b>pangram</b>."),
        "",
        root.t("<b>Rules for a word.</b>"),
        root.t("• It must be at least four letters long."),
        root.t("• It must contain the centre letter."),
        root.t("• It may only use the seven given letters, but you can use any letter as many times as you like."),
        root.t("• It must be in the built-in word list (no capitalised names or abbreviations)."),
        "",
        root.t("<b>Scoring.</b>"),
        root.t("• A four-letter word scores 1 point."),
        root.t("• A longer word scores one point per letter (a five-letter word is 5 points)."),
        root.t("• A pangram scores its length plus a 7-point bonus."),
        "",
        root.t("<b>Ranks.</b> Your rank depends on what share of the total possible points you have earned: Newbie, Novice, Good, Solid, Nice, Great, Amazing, and finally Genius (the starred dot). The dots at the top right show your progress."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap hexagons to build your word, Delete removes the last letter, Enter submits it."),
        root.t("• The ↻ button reshuffles the outer letters, which often helps you see new words."),
        root.t("• Found words are listed below (pangrams in green, underlined); ‹ and › page through them."),
        root.t("• Give up reveals every word (the ones you missed in grey); New hive starts a fresh puzzle. Progress is saved."),
        "",
        root.t("<b>Tips.</b> Look for common endings like -ED, -ER and -LY, and for small words that grow into longer ones. The letter S is never used, so plurals won't work. Try the shuffle when you stall, and hunt for the pangram first because it is worth the most.")
    ].join("\n")
}
