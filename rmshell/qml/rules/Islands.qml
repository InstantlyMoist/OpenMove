import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> The numbers are islands. Shade the rest of the board as sea so that every island has exactly as many squares as its number, and the sea is one single connected area."),
        "",
        root.t("<b>Rules.</b> Each island has exactly one number. Two islands never touch along a side (corners are fine). All the sea squares join up along their sides. The sea never fills a whole 2 × 2 block, which would be a pool."),
        "",
        root.t("<b>Drawing.</b> Tap a square to cycle it: sea, island dot, empty. Drag a finger across squares to paint them all with the state of the first one. The numbers are always island. A dot is only a note for yourself: squares you leave empty count as island when the puzzle is checked."),
        "",
        root.t("<b>Pen.</b> A filled-in scribble on a square shades it as sea, a dot marks it as island, and a line or cross clears it. Turn the pen off in Settings and it works like a finger."),
        "",
        root.t("<b>Winning.</b> The puzzle is solved as soon as the sea is correct. Each puzzle has exactly one solution."),
        "",
        root.t("<b>Undo.</b> Takes back your last stroke, together with the squares the automatic options filled in with it. <b>Hint</b> shows the next simple step, or a mark that is wrong. Using hints is counted."),
        "",
        root.t("<b>Size and difficulty.</b> Choose 5 × 5, 7 × 7 or 9 × 9 and Easy, Medium or Hard in Options (they count from the next game). Easy needs only simple steps: finished islands, squares between two islands, pools, an island's only way to grow, a sea that needs an exit, and squares no number can reach. Medium also needs the sea-count and sea-cut reasoning, and trying a value on a square that the simple steps show to break. Hard needs longer what-if chains: try a value, follow it with the bigger steps and see the puzzle break."),
        "",
        root.t("<b>Auto-dot squares that must be island.</b> On by default. Marks a dot where an island can only grow one way, where sea would close a pool, and on every square left once all the sea is placed."),
        "",
        root.t("<b>Auto-wall finished islands.</b> On by default. When an island has all its squares, the squares around it are shaded as sea."),
        "",
        root.t("<b>Show mistakes.</b> Off by default. When on, a mark that disagrees with the solution gets a red border."),
        "",
        root.t("<b>Highlight 2 × 2 pools.</b> On by default. Sea squares that form a 2 × 2 block turn red."),
        "",
        root.t("<b>Show island sizes.</b> On by default. A small count on each number shows how many squares its island has so far (numbers plus dots joined to it). The number's square turns green when the island is the right size and the count turns red when it is too big."),
        "",
        root.t("<b>Tips.</b> A 1 is walled in at once. A square next to two different numbers is sea. A square too far from every number is sea. Never leave a sea area with no way out.")
    ].join("\n")
}
