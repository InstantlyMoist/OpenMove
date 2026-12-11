import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>How to use.</b> Type the text shown on the page, using the keyboard at the bottom. The timer starts with your first key."),
        "",
        root.t("<b>Modes.</b>"),
        root.t("• Passages: short paragraphs of everyday English."),
        root.t("• Random words: twelve random words from the dictionary, to drill your vocabulary and letter reach."),
        "",
        root.t("<b>Typing.</b>"),
        root.t("• The next letter you should type is underlined in blue. Letters you have typed correctly are black."),
        root.t("• A wrong letter turns red. Press ← to delete it and type the right one. You can only finish once every letter is correct."),
        root.t("• Capitals do not matter, and the keyboard's shift is not needed."),
        root.t("• Send does nothing while you type. After you finish, Send starts the next text."),
        "",
        root.t("<b>Results.</b>"),
        root.t("• WPM (words per minute): five typed characters count as one word, so this is the usual gross typing speed."),
        root.t("• Accuracy: the share of keystrokes that were correct the first time you pressed them. Fixing a mistake does not undo it."),
        root.t("• Your best WPM for each mode is saved on the tablet."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Speed comes from accuracy. Slow down for a line if you keep making the same mistake."),
        root.t("• Keep your eyes on the text, not your fingers."),
        root.t("• Keep your eyes on the text and let your thumbs find the keys without looking."),
        root.t("• Practise a few short sessions a day rather than one long one.")
    ].join("\n")
}
