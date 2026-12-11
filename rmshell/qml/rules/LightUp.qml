import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Place light bulbs on the white squares so that every white square is lit, following the rules below. Also called Akari."),
        "",
        root.t("<b>Lighting.</b> A bulb lights its own square and shines in all four directions: up, down, left and right. The light continues along the row or column and stops at a black wall."),
        "",
        root.t("<b>Rule 1. Everything lit.</b> Every white square must be lit by at least one bulb."),
        "",
        root.t("<b>Rule 2. Bulbs do not shine on each other.</b> No bulb may be in the light of another bulb. Two bulbs may never be in the same row or column unless a wall stands between them."),
        "",
        root.t("<b>Rule 3. Numbers.</b> A black wall with a number on it must touch exactly that many bulbs on its four sides. Plain black walls have no requirement. A number of 0 means no bulb may touch that wall."),
        "",
        root.t("<b>Controls.</b> Each tap cycles a white square through three states: <b>bulb</b> (amber disc), <b>dot</b> (grey, a note that no bulb goes here) and empty. Walls cannot be changed."),
        "",
        root.t("<b>Mistakes.</b> Bulbs that shine on another bulb are outlined in red, and numbered walls with too many bulbs turn red. Numbers that are exactly right turn green. Turn the Mistakes button off to hide these hints. The message line names the first problem it finds."),
        "",
        root.t("<b>Tips.</b> Start with the numbers. A 0 forbids its neighbours from holding bulbs, and a 4 in a corner or against the edge forces bulbs in the free squares around it. A white square with only one possible place for a bulb must hold one. Once a bulb is placed, mark its row and column dark with dots so you can see what is still unlit.")
    ].join("\n")
}
