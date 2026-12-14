import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Cut the whole grid into rectangles. Every rectangle must hold exactly one number, and that number is the rectangle's area (its number of cells)."),
        "",
        root.t("<b>Drawing.</b> Drag from one corner cell of a rectangle to the opposite corner, with a finger or the pen. A rectangle drawn over others replaces them. Tap a drawn rectangle to remove it; tap an empty cell to draw a single cell."),
        "",
        root.t("<b>Check mark.</b> A rectangle with the right area and exactly one number gets a check, and is tinted if Colour finished rectangles is on. The game is won when the rectangles cover every cell and all have their check."),
        "",
        root.t("<b>Undo.</b> Takes back your last move. The timer runs until you win; your best time is kept for each size and difficulty."),
        "",
        root.t("<b>Options.</b> Size (6 × 6, 8 × 8 or 10 × 10) and Difficulty take effect from the next game. Easy puzzles can be solved by working out one forced rectangle after another; Hard ones need a guess or a longer chain of reasoning, and have bigger rectangles."),
        root.t("<b>Auto-fill the 1s</b> draws every 1 as a single cell for you."),
        root.t("<b>Auto-complete a rectangle</b> draws a number's rectangle when only one shape can still fit it. It is a big help, so it is off by default."),
        root.t("<b>Show mistakes</b> outlines in red any rectangle that is not part of the solution (off by default)."),
        root.t("<b>Colour finished rectangles</b> tints each finished rectangle."),
        "",
        root.t("<b>Tips.</b> A number in a corner or next to a wall has few shapes to choose from. A 1 is always just its own cell. Look at a cell that only one number can reach: that number's rectangle must cover it.")
    ].join("\n")
}
