import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Slide the red car out of the car park through the exit on the right-hand side of the board."),
        "",
        root.t("<b>The board.</b> A 6 × 6 grid. Every other car is either two or three squares long and sits either across the board (horizontal) or up and down it (vertical). Cars never turn and never leave the board."),
        "",
        root.t("<b>The rule.</b> A car slides along its own direction only, and only into empty squares. It cannot jump over another car. A horizontal car moves left or right; a vertical car moves up or down."),
        "",
        root.t("<b>Playing.</b> Tap a car to select it (it gets a thick blue outline), then tap a square in the same lane, one or more squares away. The car slides as far as it can toward that square. You can also drag a car along its lane with your finger. Each slide counts as one move, however far the car goes (one drag is one move)."),
        "",
        root.t("<b>Hint.</b> Shows the first move of a shortest solution: the car to move gets a green outline, and you are told which way and how far it goes, plus how many moves are left."),
        "",
        root.t("<b>Undo</b> takes back one move. <b>Restart</b> returns to the level's starting position."),
        "",
        root.t("<b>Levels.</b> There are 40, from 6 moves up to 23. Every level was built by exploring every position reachable from a random car park and picking the one farthest from a solution, so none can be solved in a couple of moves. Each shows the best possible number of moves; your fewest is kept."),
        "",
        root.t("<b>Tips.</b> Work out which cars block the red car's lane, then which of them can move out of that lane at all. Cars in the way often need to move twice: first out of the lane, then back once the lane is clear. Think about where the blockers can go before you move anything, and avoid filling the exit row with cars that can only move into your way.")
    ].join("\n")
}
