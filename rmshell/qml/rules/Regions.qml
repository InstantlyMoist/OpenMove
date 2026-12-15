import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Put a number from 1 to 9 in every cell. Cells with the same number that touch along an edge form a group, and every group must have exactly as many cells as its number: a 3 sits in a group of three cells, a 1 stands alone. Two groups with the same number never touch."),
        "",
        root.t("<b>Numbers.</b> Some cells are given (bold black). The ones you write are blue. Each puzzle has exactly one solution."),
        "",
        root.t("<b>Playing.</b> Tap a cell, then a number key, or Clear to empty it. With the pen, write the number in the cell: a scribble or a strike-through clears it, and a tap selects the cell. Thick lines are drawn between different numbers for you. A group that has all its cells gets a green tint and a heavier outline."),
        "",
        root.t("<b>Winning.</b> The puzzle is solved as soon as every cell is filled and every group has the right size. The time and your best time for each size and difficulty are kept."),
        "",
        root.t("<b>Undo</b> takes back your last number, together with the cells that Auto-fill added with it. <b>Hint</b> shows a cell that is wrong, or a forced step, or tells you one cell. Using hints is counted."),
        "",
        root.t("<b>Size and difficulty.</b> Choose 6 × 6, 8 × 8 or 10 × 10 and Easy, Medium or Hard in Options (they count from the next game). Easy has groups of up to 5 cells and about half of the cells given. Medium has groups of up to 7 and fewer given numbers, Hard has groups of up to 9 and the fewest."),
        "",
        root.t("<b>Auto-fill forced cells.</b> On by default. When a group is too small and has only one empty cell to grow into, or the empty cells it can reach are just enough, those cells are filled for you after each move and when you close the options."),
        "",
        root.t("<b>Show group sizes.</b> On by default. Each unfinished group shows in its first cell how many cells it has so far, out of how many it needs."),
        "",
        root.t("<b>Highlight too-big groups.</b> On by default. A group with more cells than its number turns pink, and its count turns red."),
        "",
        root.t("<b>Show mistakes.</b> Off by default. When on, a number that differs from the solution turns red."),
        "",
        root.t("<b>Tips.</b> A 1 has only different numbers around it. A group that is too small and has one way out must go that way. Two cells with the same number that have one empty cell between them often join through it. The pen follows the Pen setting in Settings.")
    ].join("\n")
}
