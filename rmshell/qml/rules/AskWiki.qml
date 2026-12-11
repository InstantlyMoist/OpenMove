import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A small Wikipedia reader. It needs an internet connection for searching and reading; the optional simple explanation is written by the offline AI on the tablet."),
        "",
        root.t("<b>How to use.</b>"),
        root.t("• Type a topic with the keyboard and tap <b>Search</b> (the keyboard's enter key). Tap a result to open it."),
        root.t("• Use <b>EN</b> or <b>NL</b> beside the search box to switch between English and Dutch Wikipedia. If a search is typed, it is repeated in the new language."),
        root.t("• The article summary is shown in pages. <b>‹ Prev</b> and <b>Next ›</b> turn the pages."),
        root.t("• <b>Explain simply</b> asks the AI to rewrite the summary in plain words for a child. This takes up to a minute. <b>Stop</b> cancels it; <b>‹ Original</b> returns to the real text."),
        root.t("• <b>Back to results</b> returns to your search list."),
        "",
        root.t("<b>Tips.</b> Try specific words (\"Eiffel Tower\" rather than \"tall thing in Paris\"). The AI explanation is short and can contain mistakes, so treat Wikipedia's own text as the reliable one.")
    ].join("\n")
}
