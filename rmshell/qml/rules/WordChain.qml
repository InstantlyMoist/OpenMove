import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Keep a chain of words going longer than the tablet can."),
        "",
        root.t("<b>The rule.</b> Each word must start with the last letter of the word before it. For example: APPLE → EAGLE → ELBOW → WHALE. A word cannot be used twice in the same game."),
        "",
        root.t("<b>Word length.</b> Words have 3 to 8 letters and must be in the dictionary. Plurals, verb forms and proper names are not accepted unless they are in the list."),
        "",
        root.t("<b>Turns.</b> Type a word with the keyboard and press Send. The tablet answers with a word starting with your last letter. The big letter at the top shows the letter your next word must start with."),
        "",
        root.t("<b>Winning.</b>"),
        root.t("• If you cannot think of a word, tap Give up. The tablet wins."),
        root.t("• If the tablet has no word left for your last letter, you win."),
        root.t("• If you play a word that breaks a rule, the game tells you why and nothing is lost. Try another word."),
        "",
        root.t("<b>Tablet level.</b> Easy: the tablet picks any word it can. Hard: it chooses words ending in letters that few words start with, to leave you stuck. Change the level with the button at the top; it applies from the next game."),
        "",
        root.t("<b>Scoring.</b> The header shows your best chain length (words in one game) plus your wins and losses."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Ending your word on a common letter such as E, S or R gives the tablet plenty of replies, so it is hard for it to get stuck."),
        root.t("• Ending on a rare letter such as X, Q or Z leaves the tablet very few words to reply with, which helps you.")
    ].join("\n")
}
