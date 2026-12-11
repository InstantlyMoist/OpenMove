import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Fill the square grid with city blocks of heights 1 up to the grid size, so that every rule below holds."),
        "",
        root.t("<b>Rule 1. Latin city.</b> Each row and each column contains every height exactly once. A 4 × 4 city uses heights 1 to 4, and so on."),
        "",
        root.t("<b>Rule 2. Visibility clues.</b> Looking into a row or column from a clue, you can only see a skyscraper if it is taller than every one in front of it. A tall tower hides every shorter one behind it. The number next to a row or column is how many towers you can see from that side."),
        "",
        root.t("<b>Example.</b> The line 2, 1, 4, 3 seen from the left shows 2 and 4 (2 towers), so its clue is 2. The same line seen from the right shows 3 and 4, so its clue is 2 from that side too."),
        "",
        root.t("<b>Controls.</b> Tap a block to select it (blue outline), then tap a height under the grid. Use <b>clear</b> to empty a block, or tap it again to deselect."),
        "",
        root.t("<b>Mistakes.</b> Blocks in a full line that breaks a rule or clue are outlined in red. Turn the Mistakes button off to hide them. The message line names the first problem it finds."),
        "",
        root.t("<b>Tips.</b> A clue of 1 means the tallest tower is at that end, so it must be the full height. A clue equal to the grid size means the line must rise in order, 1, 2, 3, 4 with no gaps. Clue totals across an opposite pair often reveal the tallest tower's position.")
    ].join("\n")
}
