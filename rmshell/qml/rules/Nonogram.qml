import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Reveal a hidden picture by shading squares on a grid. The numbers beside each row and above each column tell you how the shaded squares are arranged."),
        "",
        root.t("<b>Reading the clues.</b> Each number is the length of a block of consecutive shaded squares in that row or column, listed in order. \"3 1\" means a block of three shaded squares, then at least one empty square, then a single shaded square. A single \"0\" means the line is entirely empty. A clue \"10\" in a 10-wide row means the whole row is shaded."),
        "",
        root.t("<b>Turn.</b> Work out which squares must be shaded and which must be empty, using the row and column clues together. Large numbers overlap with themselves: in a row of 10, a block of 7 must cover the middle 4 squares no matter where it sits. Mark squares you know are empty with a cross so you don't forget."),
        "",
        root.t("<b>Scoring / winning.</b> No points. You win when every row and every column matches its clues."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• There are 12 hand-made 10×10 pictures (Heart, Windmill, Tulip, House, Cat, Boat, Mushroom, Cup, Key, Fish, Tree, Bike). <i>‹ Prev</i> and <i>Next ›</i> move between them; <i>Random</i> makes a random 12×12 puzzle with no picture (it is harder)."),
        root.t("• Tap a square to shade it, or drag across several to paint a whole stretch. Tapping a shaded square again clears it; dragging paints the same thing as your first square."),
        root.t("• <i>Mode</i> toggles between <i>fill</i> and <i>×</i>. In × mode, taps put crosses on squares you know are empty (crosses are just notes)."),
        root.t("• A clue turns green as soon as its row or column currently matches. Thick lines every five squares help you count."),
        root.t("• When all clues match, the picture is named and the puzzle is remembered as done."),
        "",
        root.t("<b>Tips.</b> Start with the biggest numbers and any line whose clues fill it exactly. Finish a line by crossing out the rest. Remember a line can be satisfied in the clues sense without being the picture's real line, so keep checking the columns.")
    ].join("\n")
}
