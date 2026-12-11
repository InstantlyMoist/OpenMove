import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>How to use.</b> A two-player clock for chess and other timed games. Put the tablet between you and your opponent: the top half, upside down, is for the player opposite, and the bottom half is for you."),
        "",
        root.t("<b>Pick a time.</b> The preset button in the middle cycles through 1 min, 3 | 2, 5 min, 5 | 3, 10 min and 15 | 10. \"A | B\" means A minutes each plus B seconds added to your clock after every move (the increment). Changing preset resets both clocks."),
        "",
        root.t("<b>Playing.</b> Nothing runs at first. After making your move, tap your own half of the screen: this stops your clock and starts your opponent's. The side whose clock is running is shown in black with white digits. Your opponent then moves and taps their own half, and so on. The increment is added to your clock when you tap."),
        "",
        root.t("<b>Other buttons.</b> <i>Pause / Resume</i> freezes both clocks (for example during a dispute). <i>Reset</i> restores both clocks to the chosen time. <i>‹ Apps</i> returns to the launcher."),
        "",
        root.t("<b>Flag fall.</b> If a clock reaches 0:00, that half shows \"Time\" in black and play stops: that player has lost on time. Press <i>Reset</i> for a new game."),
        "",
        root.t("<b>Tips.</b> Tapping the wrong half does nothing (you can only tap when it's your turn). For casual games, 10 min or 5 | 3 is comfortable.")
    ].join("\n")
}
