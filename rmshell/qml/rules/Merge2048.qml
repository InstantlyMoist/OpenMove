import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Slide numbered tiles around a 4×4 board and merge matching ones until you create a tile with the number 2048. You can keep playing afterwards to chase a higher score."),
        "",
        root.t("<b>Setup.</b> The game starts with two tiles on the board, each a 2 (usually) or a 4."),
        "",
        root.t("<b>Turn.</b> Pick a direction: up, down, left or right. Every tile slides as far as it can in that direction until it hits the edge or another tile. If two tiles with the <i>same</i> number collide, they merge into one tile with double the value (2+2 = 4, 4+4 = 8, and so on). A tile can only merge once per move, and with three equal tiles in a row the two nearest the wall merge first. After any move that changed the board, a new 2 or 4 appears in a random empty square. A move that changes nothing is not allowed and spawns nothing."),
        "",
        root.t("<b>Scoring / winning.</b> Each merge adds the value of the new tile to your score (merging two 8s scores 16). You win when a 2048 tile appears. The game is over when the board is full and no two neighbouring tiles match."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Swipe on the board in any direction, or press the four big arrow buttons under it."),
        root.t("• The centre button starts a new game."),
        root.t("• Your board, score and best score are saved automatically, so you can leave and come back."),
        "",
        root.t("<b>Tips.</b> Keep your biggest tile in a corner and never move it out. Mostly alternate between two directions (say left and down) and use the others only when forced. Keep one row full of big tiles in descending order so merges chain along it.")
    ].join("\n")
}
