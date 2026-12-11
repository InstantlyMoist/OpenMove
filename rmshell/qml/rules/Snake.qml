import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Steer a growing snake around the field, eating as many food pellets as you can without crashing."),
        "",
        root.t("<b>Setup.</b> The snake starts three squares long, heading right, on a 17×21 field. A food pellet appears on a random free square."),
        "",
        root.t("<b>Turn.</b> The snake moves forward constantly. You only choose when to turn left, right, up or down. You cannot reverse straight back into yourself. Eating food makes the snake one square longer, and a new pellet appears."),
        "",
        root.t("<b>Scoring / winning.</b> One point per pellet. The game ends when the snake hits a wall or its own body (the square its tail is just leaving is safe). Your best score is saved."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Press <i>Start</i> to begin. <i>Restart</i> abandons the run and starts a new one."),
        root.t("• Steer by swiping on the field in the direction you want, or with the four arrow buttons. Quick successive inputs are queued (up to three), so you can make tight turns."),
        root.t("• The speed button cycles <i>Slow</i>, <i>Normal</i> and <i>Fast</i>; it takes effect immediately, even in mid-game."),
        root.t("• The header shows your score and best. After game over, the final score is displayed on the field."),
        "",
        root.t("<b>Tips.</b> Use the whole field, run along the edges to leave room, and avoid trapping yourself in a spiral. Start on Slow: the e-paper screen is slow to refresh, so give yourself time to see.")
    ].join("\n")
}
