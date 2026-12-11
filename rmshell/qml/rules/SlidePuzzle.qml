import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Slide the numbered tiles into order, 1, 2, 3, ... reading left to right and top to bottom, with the empty space in the bottom-right corner."),
        "",
        root.t("<b>Setup.</b> The tiles start shuffled in a way that is always solvable. Pick a 3×3 (8 tiles), 4×4 (15 tiles) or 5×5 (24 tiles) board."),
        "",
        root.t("<b>Turn.</b> A tile next to the empty space can slide into it. Each slide creates a new gap. Solve the top row first, then the next, working down; for the last two rows, solve them column by column. Plan a few moves ahead so you don't undo your own work."),
        "",
        root.t("<b>Scoring / winning.</b> You win when all tiles are in order. The game counts your moves and time, and remembers your best move count for each board size."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap a tile that is in the same row or column as the empty space: the whole line of tiles between it and the space slides at once (each tile moved counts as one move)."),
        root.t("• Tiles already in their correct position are shown in white with a green number; others are grey."),
        root.t("• The timer starts at your first move. The header shows moves, seconds and your best."),
        root.t("• Choose the board size with 3×3 / 4×4 / 5×5 (this reshuffles), or press <i>Shuffle</i> to start over at the current size."),
        "",
        root.t("<b>Tips.</b> Do not rush to finish the last tile of the top row; place the last two tiles of a row together, with the second one tucked under, then slide them in. Always keep the corner you have solved intact.")
    ].join("\n")
}
