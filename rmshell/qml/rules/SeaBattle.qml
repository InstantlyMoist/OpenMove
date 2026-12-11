import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Sink all of the opponent's ships before they sink yours."),
        "",
        root.t("<b>Setup.</b> Each side has a 10x10 grid and a hidden fleet of five ships: a carrier (5 squares), a battleship (4), a cruiser (3), a submarine (3) and a destroyer (2). Ships lie in straight horizontal or vertical lines and no two ships touch, even diagonally. The tablet's ships are placed randomly, and so are yours."),
        "",
        root.t("<b>Turn.</b> Name a square on the enemy grid (you cannot see their ships). The opponent says \"hit\" or \"miss\". In this version a <b>hit gives you another shot</b>; a miss passes the turn. When every square of a ship is hit it is sunk and the app tells you which ship."),
        "",
        root.t("<b>Winning.</b> The first to sink the entire enemy fleet wins."),
        "",
        root.t("<b>How to play here.</b> Tap a square in the large blue \"Enemy waters\" grid. A white dot is a miss; a red cross is a hit. The messages show \"Hit! Fire again\", \"Miss\" or \"Sunk their ...\". The tablet then fires at your fleet, shown in the small grid below (dark squares are your ships, red are hits). The right column shows how many enemy ships are still afloat. When the game ends the remaining enemy ships are revealed. \"New battle\" restarts with new random fleets. You cannot place your own ships."),
        "",
        root.t("<b>Tips.</b> Fire in a checkerboard pattern at first (ships are at least 2 long). After a hit, try the four neighbouring squares to find the direction, then follow the line until the ship sinks. Ships do not touch, so squares around a sunk ship are water.")
    ].join("\n")
}
