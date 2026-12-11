import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Connect all the islands (the numbered circles) into one network by drawing bridges between them. Also known as Hashiwokakero."),
        "",
        root.t("<b>Setup.</b> You get a square grid with some circles on it. Each circle shows a number: exactly that many bridges must touch that island."),
        "",
        root.t("<b>Rules.</b>"),
        root.t("• Bridges run in straight lines, horizontally or vertically, from one island to another island."),
        root.t("• A bridge may not cross another bridge, and may not pass over an island."),
        root.t("• Between any two islands there can be no bridge, one bridge or two parallel bridges, never three."),
        root.t("• The number on every island must equal the number of bridge ends touching it (a double bridge counts as 2)."),
        root.t("• At the end all islands must be linked into a single connected group: you must be able to get from any island to any other by crossing bridges."),
        "",
        root.t("<b>Winning.</b> The puzzle is solved when every number is satisfied and everything is connected. Each puzzle has one solution (or very nearly), so logic is enough."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap an island: it gets a blue ring. Tap a second island in line with it, with nothing in between: a bridge appears. Tap the same pair again for a double bridge, and a third time to remove it."),
        root.t("• Islands turn green when their number is exactly met, and red when they have too many bridges."),
        root.t("• If the line is blocked by a crossing bridge you will get a message and nothing is drawn."),
        root.t("• <b>Undo</b> takes back the last change, <b>Hint</b> adds one correct bridge (or removes a wrong one), <b>Clear</b> removes all bridges, <b>New</b> makes another puzzle."),
        root.t("• Pick 7×7 (easy), 9×9 or 10×10. Your puzzle and progress are saved automatically."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• An island whose number is as big as possible must use double bridges: a 4 in a corner needs two double bridges, an 8 in the middle has a double bridge in all four directions."),
        root.t("• A 1 sitting next to a 1 cannot link to it (that pair would be cut off from everyone else)."),
        root.t("• A 3 in a corner has only two directions, so it must be one double and one single bridge. A 4 on an edge (three directions) must have at least one double."),
        root.t("• Count the neighbours an island can reach: if its number equals twice that count, all bridges are double."),
        root.t("• Work out the forced bridges first, then see what the finished islands block.")
    ].join("\n")
}
