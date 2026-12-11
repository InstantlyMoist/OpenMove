import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>How to use.</b> Tap a topic to read its steps, page by page. ‹ Topics returns to the grid."),
        "",
        root.t("<b>Not a substitute for professional care.</b> This guide cannot replace a first aid course or a doctor. In an emergency call 112 (EU) or your local emergency number first, then follow the steps."),
        "",
        root.t("<b>Learn it properly.</b> Practise CPR and choking response on a course. Refresh regularly."),
        "",
        root.t("<b>Golden rules.</b> Check the scene is safe, call for help, then treat the most serious problem first: breathing, bleeding, then everything else.")
    ].join("\n")
}
