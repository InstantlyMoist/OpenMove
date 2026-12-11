import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>How to use.</b> Tap a knot to see its use, a schematic diagram and its steps. Use Prev and Next to move through the twelve knots, or ‹ Knots to return to the list."),
        "",
        root.t("<b>Diagrams.</b> The red line is the working end, the one you tie with. The grey line is the standing part, the rest of the rope. The diagrams are simplified, so follow the steps for the real tie."),
        "",
        root.t("<b>Practice tip.</b> Tie each knot repeatedly with a length of cord until you can do it without looking. Check that it holds under load, and that you can untie it when you need to."),
        "",
        root.t("<b>Safety.</b> Never rely on a knot for climbing, rescue or lifting people without proper training and equipment.")
    ].join("\n")
}
