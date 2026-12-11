import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Shade some squares of the grid so that the puzzle is solved by these three rules."),
        "",
        root.t("<b>1. No repeats.</b> In every row and every column, each number may appear only once among the squares that are <i>not</i> shaded. Shaded squares may repeat numbers freely."),
        "",
        root.t("<b>2. No touching.</b> Two shaded squares may never share an edge. Squares that touch only at a corner are fine."),
        "",
        root.t("<b>3. One island.</b> All unshaded squares must connect to each other through shared edges, forming one single group with no gaps."),
        "",
        root.t("<b>Controls.</b> Each tap cycles a square through three states: <b>black</b> (shaded), <b>circled</b> (blue ring: you know it stays white) and blank. Circles are only notes and do not change the rules."),
        "",
        root.t("<b>Mistakes.</b> Squares that break a rule are outlined in red. Turn this off with the Mistakes button if you want to solve without help. The message line names the first problem it finds."),
        "",
        root.t("<b>Tips.</b> Start with a number that appears twice in the same row or column: one of them must be shaded. Shading two squares that touch is never allowed, so a shaded square forces its neighbours to stay white. Look at the corners and edges, where a shaded square can cut the white group off from the rest."),
        "",
        root.t("<b>Scores.</b> Each size keeps your best time and a count of solved puzzles.")
    ].join("\n")
}
