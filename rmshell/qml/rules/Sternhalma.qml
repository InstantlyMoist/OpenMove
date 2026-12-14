import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Chinese Checkers (Sternhalma) is played on a star with 121 holes. Be the first to bring all ten of your marbles across the board into the opposite corner, the triangle facing the one you started in."),
        "",
        root.t("<b>The board.</b> The star has six corner triangles of ten holes around a middle hexagon. Each player starts with ten marbles filling one corner. With 2 players you start in opposite corners; with 3 players every second corner; with 4 players two pairs of opposite corners; with 6 players every corner. You play the bottom corner, and your goal is the top one, outlined on the board."),
        "",
        root.t("<b>A turn.</b> You move one marble, in one of two ways. <i>Step:</i> move it to a neighbouring empty hole. <i>Jump:</i> hop over a neighbouring marble (yours or anyone's) into the empty hole right behind it. After a jump the same marble may jump again, over another marble, as often as it can, in any direction: a chain of jumps. You may stop whenever you like. Nothing is ever captured, and a marble does not have to jump."),
        "",
        root.t("<b>Winning.</b> The first player to fill the goal wins. If a marble of another player is still sitting in one of your goal holes, you could never fill it, so with the rule <i>Holes held by others count as yours</i> (on by default) you win as soon as every hole of your goal is full and at least one marble in it is yours. With the rule off, all ten of your marbles must be in the goal."),
        "",
        root.t("<b>Other triangles.</b> By default a marble may pass through and stop in any triangle. <i>Pass through other triangles</i> (on by default): when off, a chain of jumps may not land in a triangle that is not your start or goal on the way. <i>Stop in other triangles</i> (on by default): when off, a move may not end in such a triangle, unless the marble is already in it."),
        "",
        root.t("<b>No move.</b> A player who has no legal move passes."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap one of your marbles: it gets a blue ring and the holes it can reach get green rings. Tap a ringed hole to move there. Tap another of your marbles to change your choice, or tap the marble again to put it down."),
        root.t("• The marble goes by the shortest way. If that is a chain of jumps, the path is drawn in amber for the last move, in blue for a hint or a move waiting for Confirm."),
        root.t("• Your finger does not have to be exact: a tap near a reachable hole counts as on it."),
        root.t("• The names along the top show whose turn it is (boxed) and how many marbles each player has in their goal."),
        root.t("• <b>Hint</b> shows a good move: a red ring on the marble and a blue ring on where it should go. Hints are counted if you win. <b>New game</b> starts again. Your wins, losses and draws against the computer are kept in the corner."),
        "",
        root.t("<b>Options.</b>"),
        root.t("• <b>Players</b> (2 by default), <b>Opponents</b> (the computer by default, or pass and play with everyone on this tablet; the board stays as it is), and the three rules above apply from the next game."),
        root.t("• <b>Computer level</b> (Normal by default): Easy plays quick, careless moves; Normal plans two moves ahead; Hard looks three moves ahead and at what the next player can do."),
        root.t("• <b>Computer speed</b> (Short pause by default): the pause before the computer moves."),
        root.t("• <b>Show where a marble can go</b> (on): the green rings. Off: you still can only make legal moves."),
        root.t("• <b>Show the last move</b> (on): the amber path of the last move."),
        root.t("• <b>Play my only move for me</b> (on): when you have just one legal move, it is played after a short pause."),
        root.t("• <b>Confirm moves</b> (off): a move is only played after you tap Confirm."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Chains of jumps need marbles in a row with a gap between them: build a ladder across the middle and ride it."),
        root.t("• Don't leave a marble behind: the last one decides how fast you finish."),
        root.t("• Marbles of the other players make ladders for you too. Try not to build one for them.")
    ].join("\n")
}
