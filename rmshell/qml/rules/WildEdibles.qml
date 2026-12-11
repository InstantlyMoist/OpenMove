import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>How to use.</b> Tap a plant to see how to identify it, its look-alikes, its uses and cautions. ‹ Plants returns to the list. The never eat page lists dangerous plants and fungi."),
        "",
        root.t("<b>Golden rule.</b> Only eat a plant when you are certain of its identity from several features. If in doubt, leave it. Never eat by appearance alone."),
        "",
        root.t("<b>Look-alikes kill.</b> Many edible plants have deadly relatives. Lily of the valley and autumn crocus look like wild garlic, and hemlock looks like wild carrot. Check smell, leaf arrangement and growing place every time."),
        "",
        root.t("<b>Preparation.</b> Cook when the plant says to: nettles, elder berries and many roots. Start with small amounts to see how you react."),
        "",
        root.t("<b>Not complete.</b> This list is a small starting point. Learn with a local expert and a field guide.")
    ].join("\n")
}
