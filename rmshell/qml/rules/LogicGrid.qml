import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Every item belongs with exactly one item of each other category: each friend has one pet, one drink and so on. Use the clues to work out who goes with what."),
        "",
        root.t("<b>The first category</b> is in order: houses from left to right, tables, stalls or seats in a row, or years from early to late. Clues like \"directly left of\" or \"comes right before\" use that order."),
        "",
        root.t("<b>The grid.</b> There is a block for every pair of categories. Each cell asks: do these two items go together? Tap a cell to cross it out (they do not), tap again to tick it (they do), tap again to clear it. Every item goes with exactly one item of the other category, so a tick means the rest of its row and column are crosses, and a row or column with only one open cell left must have its tick there. Ticks also link blocks: if A goes with B and B goes with C, then A goes with C."),
        "",
        root.t("<b>Pen.</b> Draw a cross to cross a cell out, and a dot or a scribble to tick it. The same mark again clears it. Turn the pen off in Settings and it works like a finger."),
        "",
        root.t("<b>Clues.</b> The Clues button shows the list of clues and the names in each category. Tap a clue (or draw a line through it with the pen) to strike it out once you have used it; tap again to bring it back. Long lists have pages."),
        "",
        root.t("<b>Kinds of clue.</b> \"A and B go together\", \"A and B do not go together\", \"A goes with either B or C\", \"Of A and B, one goes with C and the other with D\", \"Neither A nor B goes with C\", \"A is directly left of B\", \"A is somewhere left of B\", \"A is next to B\"."),
        "",
        root.t("<b>Winning.</b> The puzzle is solved when every tick is in the right place. You do not have to cross out all the other cells. Each puzzle has exactly one solution."),
        "",
        root.t("<b>Undo</b> takes back your last move, together with the crosses and ticks the automatic options added with it. <b>Hint</b> shows the next step: a clue and the cell it settles (or a cell your marks already settle), or a mark that is wrong. Using hints is counted."),
        "",
        root.t("<b>Level.</b> Easy has 3 categories of 4 items and simple clues. Medium has 4 categories of 4 and all kinds of clue. Hard has 4 categories of 5 and more clues to sift through, so you may need to try an idea and see where it leads. The level starts on Easy. Level and theme count from the next game."),
        "",
        root.t("<b>Theme.</b> Random by default, or one of Neighbours, Holiday, Café, Fair and Club. A theme only changes the names."),
        "",
        root.t("<b>Auto-cross row and column.</b> On by default. When you tick a cell, the other cells in its row and column of that block are crossed for you."),
        "",
        root.t("<b>Auto-tick the last cell.</b> Off by default. When a row or column has only one open cell left, it is ticked for you."),
        "",
        root.t("<b>Show mistakes.</b> Off by default. When on, a tick or cross that disagrees with the solution turns red."),
        "",
        root.t("<b>Tips.</b> Start with the clues that name two items directly. Look for cells where two clues overlap. In the grid, a tick between A and B and a tick between B and C settles A and C too.")
    ].join("\n")
}
