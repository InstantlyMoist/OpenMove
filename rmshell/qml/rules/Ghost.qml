import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Do not be the one who spells a word. Two players build a secret word fragment together, one letter at a time. Whoever is left holding the letters G, H, O, S and T loses the match."),
        "",
        root.t("<b>Taking turns.</b> You and the tablet take turns adding one letter to the fragment in the middle. The fragment starts empty."),
        "",
        root.t("<b>Losing a round.</b> You lose the round, and collect the next letter of GHOST, if you:"),
        root.t("• complete a word of four or more letters, for example adding T to CAS makes CAST"),
        root.t("• make a fragment that no word starts with, for example adding Q to CA"),
        "",
        root.t("<b>Words of three letters</b> are safe. Completing a word of three letters does not lose."),
        "",
        root.t("<b>Next round.</b> The player who lost the round starts the next one. The round winner collects nothing."),
        "",
        root.t("<b>Controls.</b>"),
        root.t("• Tap a letter below to add it to the fragment. The tablet answers at once with its own letter."),
        root.t("• Hint lists the letters that are safe to add right now. A safe letter never loses the round immediately."),
        root.t("• The line under the fragment explains how each round ended. The last four rounds are listed at the bottom."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Keep the fragment alive: stay inside the prefixes of many words."),
        root.t("• Try to leave the tablet with only losing letters. Look two moves ahead."),
        root.t("• Watch for a fragment that is a word of three letters. Many words grow out of it, but adding one more letter could finish a word."),
        root.t("• Bluff less than you think. The tablet always picks the safest letter it can find, so you must outplay its choices, not its bluffs.")
    ].join("\n")
}
