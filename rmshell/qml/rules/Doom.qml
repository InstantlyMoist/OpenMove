import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Run through each level of Doom, fight the demons, find the exit and stay alive. This is the classic 1993 first-person shooter."),
        "",
        root.t("<b>Setup.</b> The game starts automatically using the game data installed on the tablet (the data file name is shown under the buttons, with the frame rate). If there is no data, \"NO GAME DATA\" is shown."),
        "",
        root.t("<b>Playing.</b> You see through your marine's eyes. Move around, shoot enemies, collect health, armour and ammo, pick up coloured keycards (blue, yellow, red) or skull keys to open matching doors, and find the exit switch or door at the end of each level. Secrets are hidden rooms behind suspicious walls: press USE on odd-looking walls."),
        "",
        root.t("<b>Weapons.</b> 1 fist or chainsaw, 2 pistol, 3 shotgun, 4 chaingun, 5 rocket launcher, 6 plasma rifle, 7 the BFG 9000 (once you find them; ammo is limited). Don't fire rockets at point-blank range."),
        "",
        root.t("<b>How to play here.</b> The top of the screen shows the game; below are touch controls that can be pressed together (up to five fingers at once)."),
        root.t("• Direction pad: ↑ forward, ↓ back, ← turn left, → turn right. The four corner pads combine forward or back with a turn, so you can steer while running."),
        root.t("• <i>« Strafe</i> and <i>Strafe »</i> slide sideways without turning."),
        root.t("• <i>FIRE</i> (big black button) shoots. <i>USE / OPEN</i> opens doors, presses switches and picks things up."),
        root.t("• Number pads 1–7 choose a weapon."),
        root.t("• Top row: <i>‹ Apps</i> quits to the launcher. <i>Menu</i> opens the game menu (use ↑ and ↓ to move and <i>Enter</i> to choose; <i>Yes</i> confirms prompts that ask Y/N, such as quitting or loading). <i>Map</i> toggles the automap. <i>Run</i> toggles always-run (black when on). <i>Mode</i> cycles the display between B/W, Grey and HQ rendering: pick what looks best on e-paper."),
        "",
        root.t("<b>Tips.</b> Keep moving and strafe around enemy fire. Save often from the menu. Use doors as chokepoints. Collect armour whenever you can. E-paper refreshes slowly, so use B/W mode for the best frame rate.")
    ].join("\n")
}
