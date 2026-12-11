import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A private daily journal: one entry per day, a writing prompt to get you started, and a calendar of everything you have written."),
        "",
        root.t("<b>The calendar.</b> Days with an entry are green and show their word count in the corner. Today is marked in red. The selected day has a thick black border. Use ‹ and › to change month, and Today to jump back."),
        "",
        root.t("<b>The prompt.</b> The yellow box shows a writing prompt for the selected day. Each date always gets the same prompt. Use it, or ignore it and write whatever you like."),
        "",
        root.t("<b>Writing.</b>"),
        root.t("• Tap a day, then Write entry (or Edit entry). You can write for today or any past day, but not for the future."),
        root.t("• Type with the keyboard. The key at the bottom right starts a new paragraph."),
        root.t("• A live word count is shown while you write."),
        root.t("• Save keeps the entry. Discard throws away changes made in this sitting. The ↓ key on the keyboard also saves and returns."),
        root.t("• Saving an empty entry deletes that day's entry."),
        "",
        root.t("<b>Reading and browsing.</b> Tap Read on a green day. Long entries are split into pages (‹ Page, Page ›). ‹ Older and Newer › jump between the days that have entries. Edit opens the entry for changes."),
        "",
        root.t("<b>Streak.</b> The number at the top right counts how many days in a row you have written, up to today (or yesterday, if you have not written yet today)."),
        "",
        root.t("<b>Tips.</b> Even three sentences count. Writing at the same time each day makes it a habit.")
    ].join("\n")
}
