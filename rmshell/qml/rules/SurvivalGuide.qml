import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>How to use.</b> Pick a topic from the list, then read it page by page with Prev and Next. ‹ Topics returns to the list."),
        "",
        root.t("<b>What is here.</b> Practical guidance on water, fire, shelter, food, signalling, navigation and weather signs, for the case where normal supplies or help are not available quickly."),
        "",
        root.t("<b>Priorities.</b> In most emergencies the order is: stop and think, keep warm and dry, get water, then food. Signal for help early."),
        "",
        root.t("<b>Important.</b> This is general guidance. Training beats reading: learn these skills before you need them, and call 112 in Europe when lives are at risk.")
    ].join("\n")
}
