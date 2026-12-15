import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Draw one single closed loop along the lines between the dots. The loop may not cross or touch itself, and it has no branches."),
        "",
        root.t("<b>Numbers.</b> A number tells how many of the four sides of its square the loop uses. A 0 means none of its sides are used, a 3 means three. Squares without a number can have any count."),
        "",
        root.t("<b>Drawing.</b> Tap an edge to cycle it: line, cross (a side the loop does not use), empty. Drag a finger or the pen along the dots to draw a whole run of lines at once. A drag that starts on a line rubs lines out instead."),
        "",
        root.t("<b>Pen.</b> A stroke along several dots draws all those edges. A scribble over an edge clears it, and a short stroke across an edge marks it with a cross. Turn the pen off in Settings and it works like a finger."),
        "",
        root.t("<b>Winning.</b> The puzzle is solved as soon as the lines form one loop and every number is right. Each puzzle has exactly one solution."),
        "",
        root.t("<b>Undo.</b> Takes back your last move, together with the crosses the automatic options added with it. <b>Hint</b> shows the next simple step, or an edge that is wrong. Using hints is counted."),
        "",
        root.t("<b>Size and difficulty.</b> Choose 5 × 5, 7 × 7 or 10 × 10 and Easy, Medium or Hard in Options (they count from the next game). Easy keeps most numbers and needs only simple steps. Medium has fewer numbers. Hard has the fewest and may need you to try a path and see where it leads."),
        "",
        root.t("<b>Auto-cross full numbers.</b> When a number has all its lines, its other sides are crossed for you, and every 0 is crossed from the start."),
        "",
        root.t("<b>Auto-cross dead ends.</b> Edges that would give a dot three lines, or leave a line ending nowhere, are crossed for you."),
        "",
        root.t("<b>Dim finished numbers.</b> A number turns grey once it has exactly its lines."),
        "",
        root.t("<b>Show mistakes.</b> Off by default. When on, a line that is not in the solution, or a cross over one that is, turns red, and a number with too many lines turns red."),
        "",
        root.t("<b>Tips.</b> Start with the 0s and 3s. A 3 next to a 0 must use the three sides away from it. At a dot where a line comes in and only one way is left, the line must go on. Think of the loop as a closed ring: it can never end in the middle of the grid.")
    ].join("\n")
}
