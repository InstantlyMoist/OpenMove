import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Go is a game of territory. Place stones so that, at the end, your stones plus the empty points only you surround cover more of the board than your opponent's. This app uses a small 9×9 board."),
        "",
        root.t("<b>Setup.</b> The board starts empty. Black always moves first. Stones go on the line intersections (the crossing points), not in the squares."),
        "",
        root.t("<b>Turn.</b> On your turn you either place one stone on an empty point or pass. Stones never move once placed."),
        "",
        root.t("<b>Liberties and capture.</b> A liberty is an empty point directly next to a stone (up, down, left, right; not diagonal). Stones of one colour that touch in a line share their liberties and form a group. When you take away a group's last liberty by surrounding it, the whole group is captured and removed from the board."),
        "",
        root.t("<b>Suicide.</b> You may not play a stone that leaves its own group with no liberties, unless that move captures enemy stones (which then gives you liberties)."),
        "",
        root.t("<b>Ko.</b> You may not make a move that immediately recreates the previous position, which can happen when two players could capture one stone back and forth forever. If your opponent just captured a single stone in a ko, you must play somewhere else first. The app marks the forbidden point with a red square."),
        "",
        root.t("<b>Eyes.</b> A group that owns two separate empty points inside it (two eyes) can never be captured, because the opponent cannot fill both. Making two eyes is how groups live."),
        "",
        root.t("<b>End of the game.</b> When both players pass in a row, the game ends. Dead stones, meaning groups that clearly could not avoid capture, are removed."),
        "",
        root.t("<b>Scoring (area scoring).</b> Each player counts their living stones plus the empty regions that touch only their colour. Points touching both colours count for nobody. Because Black moves first, White gets a bonus called komi of 6.5 points, so there are no ties. Higher total wins."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• You pick your colour with the New: Black / New: White buttons (this starts a fresh game). Black moves first."),
        root.t("• Tap an intersection to place a stone. A red dot marks the last move. Illegal moves show a message."),
        root.t("• Pass ends your turn without playing. If the tablet passes and you also pass, the game ends."),
        root.t("• Territory shows a faint estimate of who owns what right now."),
        root.t("• Undo takes back your last move and the reply."),
        root.t("• Resign concedes the game."),
        root.t("• At the end the app removes dead stones automatically (shown faded with a red ×) and marks territory with small squares. If it guessed wrong, tap a group to flip it between dead and alive; the score updates. Your wins and losses are kept."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Start near the corners and sides, then the middle; on 9×9 the centre point is also strong."),
        root.t("• Keep your groups connected and watch for groups with only one liberty (atari), which can be captured next move."),
        root.t("• Do not fill in your own eyes. Do not pass while you can still safely gain points; the tablet will keep playing if it is behind.")
    ].join("\n")
}
