import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Place stars (★) on the board so that the stars satisfy every rule below."),
        "",
        root.t("<b>The board</b> is a square grid split into coloured regions. Each region is one connected patch, and the thick black lines mark where one region ends and the next begins."),
        "",
        root.t("<b>Rule 1. One per line.</b> Each row, each column and each coloured region contains exactly one star."),
        "",
        root.t("<b>Rule 2. No touching.</b> Stars may not touch, not even diagonally. Two stars next to each other, or corner to corner, are never allowed."),
        "",
        root.t("<b>Controls.</b> Each tap cycles a square through three states: <b>star</b> (★), <b>cross</b> (×, a note that the square is empty) and blank. Crosses do not change the rules; use them to rule squares out."),
        "",
        root.t("<b>Mistakes.</b> Stars that break a rule turn red. Turn the Mistakes button off to hide these hints. The message line names the first problem it finds."),
        "",
        root.t("<b>Tips.</b> Look for a row, column or region that has only a few free squares left. Once a star is placed, its whole row, its whole column, its whole region and the eight squares around it can no longer hold stars, so cross them out. Also look for a region whose squares all lie in one row or column: that row or column is then used up by that region's star.")
    ].join("\n")
}
