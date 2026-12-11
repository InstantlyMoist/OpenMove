import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Read a short bedtime story that the tablet's offline AI writes for you, and steer where it goes. There is no winning or losing."),
        "",
        root.t("<b>Setup.</b> Choose a hero (who it is about), a place (where it happens) and a mood (cosy, magical, funny, brave or dreamy) by tapping the pills. The chosen ones turn black."),
        "",
        root.t("<b>How a story works.</b> The AI writes the opening page of about 60 words. When it is done it suggests two ideas for what happens next. You pick one, and the AI writes the next page based on your choice. A story has five pages. Your pick on page four leads to the final page, which always brings a happy ending."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap <b>Tell me a story</b> to begin. Writing is slow (a few words per second), so each page takes up to a minute. You can watch it appear."),
        root.t("• Tap <b>Stop</b> to interrupt the AI. If a page was already written, you get default ideas for what happens next."),
        root.t("• <b>‹ Prev</b> and <b>Next ›</b> turn the pages you have already read."),
        root.t("• Tap one of the two yellow buttons under <b>What happens next?</b> to continue."),
        root.t("• Every story is saved automatically (the last ten). On the menu, tap a saved story to read it again; an unfinished one can be continued."),
        "",
        root.t("<b>Tips.</b> The AI is small and sometimes odd. If a page is nonsense, simply carry on with a different idea, or start again with another hero or place.")
    ].join("\n")
}
