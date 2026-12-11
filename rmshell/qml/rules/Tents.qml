import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Pitch one tent for every tree on the map, following the rules below."),
        "",
        root.t("<b>Rule 1. Pairing.</b> There are as many tents as trees. Every tent must sit directly beside its own tree, side by side up, down, left or right (never diagonal), and every tree is paired with a different tent. Think of it as matching each tree to one tent next to it."),
        "",
        root.t("<b>Rule 2. No touching.</b> Two tents may never touch, not even at a corner."),
        "",
        root.t("<b>Rule 3. Clues.</b> The numbers along the top and left edges tell you how many tents are in that column or row."),
        "",
        root.t("<b>Controls.</b> Each tap cycles an empty square through three states: <b>tent</b> (▲), <b>grass</b> (a grey dot, a note that the square is empty) and blank. Trees (♣) cannot be changed."),
        "",
        root.t("<b>Mistakes.</b> Clues turn red when a row or column has too many tents, and grey when it is exactly right. Tents that touch are outlined in red. Turn the Mistakes button off to hide these hints. The message line names the first problem it finds."),
        "",
        root.t("<b>Tips.</b> Count the trees in each row and column first. A tree on an edge or in a corner has fewer free squares to choose from, so start there. Once a row's clue is met, every other square in that row can be marked grass. Remember that tents cannot touch, so a tent eliminates all eight squares around it for other tents.")
    ].join("\n")
}
