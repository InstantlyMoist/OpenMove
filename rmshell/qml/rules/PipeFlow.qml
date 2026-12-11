import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Turn the pipe tiles so that water can flow from the green source in the middle to every tile on the board."),
        "",
        root.t("<b>The tiles.</b> Each tile is a piece of pipe with one, two, three or four open ends. Its shape never changes; only its rotation does. A blue pipe is connected to the source; a black pipe is not yet."),
        "",
        root.t("<b>Connecting.</b> Two neighbouring tiles connect only when both have an open end facing each other. A pipe that points at an empty wall or at the board edge goes nowhere."),
        "",
        root.t("<b>Playing.</b> Tap a tile to turn it 90 degrees clockwise. Turns are counted, and your fewest turns for each board size is kept. Undo takes back one turn and Restart returns to the scrambled layout you started from."),
        "",
        root.t("<b>Sizes.</b> 5 × 5, 6 × 6 and 7 × 7. Tap the board-size button to change; a new puzzle is generated for it."),
        "",
        root.t("<b>Solved.</b> Every tile is blue and connected through the pipes. Pipes form a tree, so every tile has exactly one route back to the source, and the solution is always reachable."),
        "",
        root.t("<b>Tips.</b> Start at the source and work outwards, one ring of tiles at a time. A tile with a single open end is a dead end: it only has to face the one neighbour that feeds it, so it is easy to place once that neighbour is blue. Straight pipes fit across a row or a column, and a T-piece is usually where three branches meet. Use the blue colour as your guide: a tile that stays black after a turn is not yet fed.")
    ].join("\n")
}
