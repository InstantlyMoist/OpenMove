import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> The current top 30 stories from Hacker News, the link board for technology and startups run by Y Combinator."),
        "",
        root.t("<b>Stories.</b> Each row shows the rank, points (↑), comment count, the site and the age. Six stories per page."),
        "",
        root.t("<b>Read a story.</b> Tap a row to see its text (Ask HN and Show HN posts have some) and then up to 10 top comments, two per page."),
        "",
        root.t("<b>Refresh</b> reloads the list. The last list is saved, so it still works offline."),
        "",
        root.t("<b>Tips.</b> The site name shows where the link goes; this reader shows the discussion, not the linked page. A high comment count usually means a lively debate.")
    ].join("\n")
}
