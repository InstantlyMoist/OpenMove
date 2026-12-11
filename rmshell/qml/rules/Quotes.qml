import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A bank of 156 well-known quotes, each with its author and year. Everything works offline."),
        "",
        root.t("<b>Today</b> shows one quote for the day. It changes at midnight."),
        "",
        root.t("<b>All</b> browses every quote in order. Use Prev and Next."),
        "",
        root.t("<b>Save</b> adds the quote to your Saved list. Tap Save again to remove it. The Saved tab shows how many you kept."),
        "",
        root.t("<b>Authors</b> lists every author alphabetically with the number of quotes each has. Tap a name to see only that author's quotes."),
        "",
        root.t("<b>Tips.</b> The year is when the words were written or first published. Years marked c. (circa) are approximate.")
    ].join("\n")
}
