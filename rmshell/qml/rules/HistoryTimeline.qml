import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> 314 key events in world history, from the first human ancestors to 2025, in date order."),
        "",
        root.t("<b>Eras.</b> Pick one of seven eras to browse its events. Each page shows six events. Use ‹ Prev and Next › to move through the era, or Eras to go back."),
        "",
        root.t("<b>Dates.</b> BCE dates count back from the year 1. Some dates are traditional or approximate, and the entries say so."),
        "",
        root.t("<b>Which came first?</b> Two events appear side by side. Tap the one that happened earlier. The year is revealed after you choose; green marks the right answer. Ten questions make a round."),
        "",
        root.t("<b>Your record.</b> The app saves your best round score and how many answers you have got right overall."),
        "",
        root.t("<b>Tips.</b> Learn the anchor dates first: 476 (Rome falls), 1066 (Hastings), 1492 (Columbus), 1789 (French Revolution), 1914 (First World War), 1945 (end of the Second World War). Other events are easier to place once you know where those sit.")
    ].join("\n")
}
