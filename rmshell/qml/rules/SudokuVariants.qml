import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Fill the 9 × 9 grid so that every row, every column and every region holds the numbers 1 to 9 once. Each puzzle has exactly one solution, and the variant adds one more rule."),
        "",
        root.t("<b>Jigsaw.</b> The regions are nine irregular shapes of nine squares, outlined with thick lines, instead of the 3 × 3 boxes."),
        "",
        root.t("<b>Kropki.</b> A white dot between two squares means their numbers are consecutive (like 3 and 4). A black dot means one number is double the other (like 3 and 6). The pair 1 and 2 always gets a white dot. With all dots shown, two neighbours without a dot are neither consecutive nor double."),
        "",
        root.t("<b>Arrow.</b> The number in a circle equals the sum of the numbers along its arrow. Numbers on an arrow may repeat unless they share a row, a column or a region."),
        "",
        root.t("<b>Diagonal.</b> The two long diagonals, shaded yellow, each hold 1 to 9 once as well."),
        "",
        root.t("<b>Even-Odd.</b> Grey squares hold an even number (2, 4, 6 or 8). The other squares can hold any number."),
        "",
        root.t("<b>Playing.</b> Tap a square, then a number below the grid; Del clears it. With the pen, write the number in the square, or scribble over it to clear it. Bold black numbers are given and can't be changed."),
        "",
        root.t("<b>Notes.</b> Turn Notes on to write small candidate numbers in a square instead of a number. Tap a number again to remove it. Del on an empty square clears its notes."),
        "",
        root.t("<b>Undo</b> takes back your last move. <b>Hint</b> marks one square and says why: it points out a wrong number, or a number that is the only one that fits. Using hints is counted. The puzzle is solved when the grid is full and right; your best time for each variant and difficulty is kept."),
        "",
        root.t("<b>Variant and difficulty.</b> Choose them in Options; they count from the next game. Jigsaw is the default variant and Medium the default difficulty. Easy leaves the most numbers and needs only simple steps (a square with one possibility left, or a number with one place left). Medium leaves fewer and needs one what-if: try a number in a square and see that it breaks a rule. Hard leaves as few as possible, and still needs no more than one what-if at a time."),
        "",
        root.t("<b>Kropki: all dots.</b> On by default, from the next game. When off, only some of the dots are shown, and a missing dot tells you nothing."),
        "",
        root.t("<b>Auto-clean notes.</b> On by default. Placing a number removes it from the notes of every square that sees it (same row, column, region, diagonal)."),
        "",
        root.t("<b>Highlight same numbers.</b> On by default. Squares with the same number as the selected square are shaded."),
        "",
        root.t("<b>Broken rules.</b> A number you wrote turns red at once when it breaks a rule you can see: a repeat in a row, column, region or diagonal, a wrong dot, an arrow adding up to more than its circle (or all filled in and not equal), or an odd number in a grey square."),
        "",
        root.t("<b>Show mistakes.</b> Off by default. Numbers you wrote that differ from the solution turn red."),
        "",
        root.t("<b>Auto-fill notes.</b> Off by default, from the next game. Every empty square starts with the numbers that could still fit, from its row, column, region, diagonal and grey squares."),
        "",
        root.t("<b>Pen.</b> The pen follows the pen setting in Settings; turn it off and the pen works like a finger.")
    ].join("\n")
}
