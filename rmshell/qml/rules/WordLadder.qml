import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Turn the start word into the goal word, one step at a time."),
        "",
        root.t("<b>The rules.</b>"),
        root.t("• Each step changes exactly one letter. The letters stay in the same places."),
        root.t("• Every intermediate word must be a real word from the dictionary."),
        root.t("• You cannot reuse a word that is already on the ladder."),
        "",
        root.t("<b>Example (3 steps).</b> COLD → CORD → CARD → WARD. Each line differs from the one above by a single letter."),
        "",
        root.t("<b>Controls.</b>"),
        root.t("• Type a word on the keyboard, then press Send (the enter key). Words that break a rule are explained at the bottom of the screen."),
        root.t("• Undo removes your last word. The ladder never loses its start word."),
        root.t("• Hint adds the next word of a shortest route. It works, but the solve will not count as perfect."),
        root.t("• Length switches between 3, 4 and 5 letter puzzles. New makes a fresh puzzle of the same length."),
        root.t("• A puzzle is perfect when you reach the goal in the fewest possible steps, shown at the bottom after you solve it."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Work backwards from the goal as well as forwards. Ask which letters must change."),
        root.t("• Plurals and -S endings are often the quickest bridges between words."),
        root.t("• Look for a word that shares the most letters with the goal, then bridge the rest."),
        root.t("• Each red letter in the ladder shows what changed from the row above.")
    ].join("\n")
}
