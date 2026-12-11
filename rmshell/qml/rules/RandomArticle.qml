import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A random article from English Wikipedia, shown with its opening summary."),
        "",
        root.t("<b>Another</b> loads a new random article. <b>Save</b> keeps the current article on the tablet, and it then shows as Saved."),
        "",
        root.t("<b>Reading.</b> Long summaries are split into pages; use Prev and Next. The text comes from Wikipedia under the CC BY-SA licence."),
        "",
        root.t("<b>Saved list.</b> Lists your saved articles, four per page. Tap a title to read it, or Remove to delete it."),
        "",
        root.t("<b>Offline.</b> The last article you saw is kept. Saved articles always work offline."),
        "",
        root.t("<b>Tips.</b> Summaries are short, so a few pages is usually all there is. Save the ones you want to come back to.")
    ].join("\n")
}
