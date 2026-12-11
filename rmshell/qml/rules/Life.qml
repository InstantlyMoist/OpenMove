import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Life is not a game you win. It is a \"zero-player\" simulation invented by mathematician John Conway in 1970. You set up a pattern of living cells, then watch it evolve by itself under simple rules. Some patterns die, some freeze, some blink, and some travel."),
        "",
        root.t("<b>Setup.</b> The board is a grid of square cells (40 across, 60 down). Each cell is either alive (black) or dead (white). Every cell has eight neighbours: the cells touching it on its sides and corners."),
        "",
        root.t("<b>The rules.</b> All cells change at the same moment, once per generation:"),
        root.t("• A living cell with fewer than 2 living neighbours dies (loneliness)."),
        root.t("• A living cell with 2 or 3 living neighbours survives."),
        root.t("• A living cell with more than 3 living neighbours dies (overcrowding)."),
        root.t("• A dead cell with exactly 3 living neighbours becomes alive (birth)."),
        "",
        root.t("<b>The edges.</b> Here the board has dead walls: cells beyond the edge count as dead."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap a cell to toggle it. Drag across the board to draw or erase a whole line of cells."),
        root.t("• <b>Step</b> advances one generation. <b>Run</b> advances one generation per second until you tap <b>Pause</b>."),
        root.t("• <b>Clear</b> empties the board, <b>Random</b> scatters live cells."),
        root.t("• Presets: <b>Glider</b> (a 5-cell shape that crawls diagonally), <b>Pulsar</b> (a big oscillator that repeats every 3 generations), <b>Gosper gun</b> (a pattern that fires a new glider every 30 generations, forever)."),
        root.t("• The top right shows the generation number and how many cells are alive."),
        "",
        root.t("<b>Tips.</b> Try a 2x2 block (it never changes), three cells in a row (it flips between horizontal and vertical), and small random clusters. Almost every tiny starting shape ends in a few simple patterns.")
    ].join("\n")
}
