import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Make the whole 14 x 14 board one colour, using at most 25 moves."),
        "",
        root.t("<b>The start.</b> The top-left cell is your starting region, marked with a black outline. Every other cell is a random colour from six."),
        "",
        root.t("<b>A move.</b> Tap a colour. Your region (the connected cells that share the top-left cell's colour) changes to that colour. Any neighbouring cells already of that colour are absorbed into the region, so it can grow in bursts."),
        "",
        root.t("<b>Winning.</b> When every cell is the same colour, you win. Your move count is shown and your fewest moves is kept as your best."),
        "",
        root.t("<b>Losing.</b> If you reach 25 moves without filling the board, the puzzle is lost. Tap New puzzle to try again."),
        "",
        root.t("<b>Controls.</b> The colour strip shows your current colour with a white border. Tapping the current colour does nothing and costs no move. Hint outlines the colour that would grow your region the most. Hints are a suggestion, not the best overall plan. Your puzzle is saved between visits."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Think in whole regions, not single cells. Often the best move is the colour that touches the largest number of existing cells."),
        root.t("• Work from the corner outwards. Growing the region into big same-colour patches in one direction usually beats spreading thin."),
        root.t("• Keep a few moves in reserve. Each puzzle here can be finished in about 22 moves, so a wasted move matters.")
    ].join("\n")
}
