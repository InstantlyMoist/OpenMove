import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Every number from 1 up appears twice on the grid. Join each pair with a path along the squares. Paths may not cross, touch a number that is not theirs, or branch. Each puzzle has exactly one solution."),
        "",
        root.t("<b>Filling the grid.</b> Normally every square must be covered by a path, so no square stays empty. You can turn this off in Options, and then joining all the pairs is enough."),
        "",
        root.t("<b>Drawing.</b> Press on a number and drag, with a finger or the pen, through the neighbouring squares to its twin. Drag back over your own path to shorten it. If your drag cut another path and you back off, that path comes back as it was, as long as you have not lifted the finger. Drag from the end of a path, or from any square of it, to carry on from there. Dragging over another path cuts that path at that square. A number of another pair stops you."),
        "",
        root.t("<b>Removing.</b> Tap a path to remove it. <b>Undo</b> takes back your last move."),
        "",
        root.t("<b>Colours.</b> Each pair has its own colour and number, and a path tints the squares it covers, so pairs can be told apart on colour or on black and white. From the ninth pair on, the numbers sit in a ring instead of a filled circle, and from the seventeenth on in a rounded square."),
        "",
        root.t("<b>Winning.</b> The puzzle is solved as soon as every pair is joined and, with the fill option on, no square is empty. The timer stops and your best time for the size and level is kept."),
        "",
        root.t("<b>Hint.</b> Draws the whole path of one pair for you, the one that disturbs your other paths the least, and frames it in blue for a few seconds. Paths it crosses are cut. Using hints is counted."),
        "",
        root.t("<b>Size and difficulty.</b> Choose 5 × 5, 7 × 7 or 9 × 9 and Easy, Medium or Hard in Options (they count from the next game). The defaults are 7 × 7 and Easy. Easy has many short paths, Hard has fewer and longer ones, which leave more ways to go wrong, and no pair on Hard has its two numbers side by side."),
        "",
        root.t("<b>Fill every square.</b> On by default. It applies at once. The puzzle is made with this rule, so with it off there can be other ways to join the pairs and any of them wins."),
        "",
        root.t("<b>Show pairs joined.</b> On by default. Shows how many pairs are joined under the grid."),
        "",
        root.t("<b>Show mistakes.</b> Off by default. When on, a square where a path is not where the solution has it gets a red frame. With the fill option off, a different way of joining the pairs is also framed."),
        "",
        root.t("<b>Auto-complete lone routes.</b> Off by default. After each move, a pair that has only one route left through empty squares is joined for you. This is part of that move, so Undo takes it back too."),
        "",
        root.t("<b>Pen.</b> The pen draws like a finger. While it is down, its ink shows on the grid at once; when you lift it, the path is drawn there instead."),
        "",
        root.t("<b>Tips.</b> Start with numbers in corners and along the edges: a path next to an edge often has to follow it. A square that has only two free neighbours must be a bend. When paths of two pairs run side by side, check that no square is left over between them.")
    ].join("\n")
}
