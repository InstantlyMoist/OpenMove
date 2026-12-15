import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Hnefatafl is a Viking game of unequal sides. The defenders (white, with the king in the middle) want to bring the king to safety. The attackers (black) want to capture the king. Attackers move first."),
        "",
        root.t("<b>Boards.</b> Brandubh is 7x7 with 8 attackers, 4 defenders and the king. Tablut is 9x9 with 16 attackers and 8 defenders. Copenhagen Hnefatafl is 11x11 with 24 attackers and 12 defenders. The king starts on the throne, the shaded square in the middle."),
        "",
        root.t("<b>A turn.</b> Tap a piece, then a square. Every piece moves like a rook in chess: any number of empty squares in a straight line, never jumping. Only the king may stop on the throne or on a corner square (in Tablut with edge escape the corners are ordinary squares). Other pieces may pass over the empty throne but not land on it."),
        "",
        root.t("<b>Capturing.</b> Take an enemy piece by moving so that it lies between your moved piece and another piece of yours, in a straight line. You must be the one who moves in: walking between two enemies is safe. The empty throne counts as an enemy for both sides, and so do the corner squares, except in Tablut with edge escape, where the corners are ordinary squares anyone may stand on. An attacker beside a corner or the empty throne is taken by a single defender. The king helps the defenders to capture when it is armed (the default)."),
        "",
        root.t("<b>The king.</b> The king is captured only by attackers. Away from the throne it takes two attackers on opposite sides (the Brandubh rule) or all four sides (Tablut and Copenhagen), as the option King captured by says. On the throne, or on a square next to it, the attackers always need all four sides, and the empty throne counts as one of them. The board edge never helps the attackers against the four-side rule."),
        "",
        root.t("<b>Winning.</b> The defenders win the moment the king escapes. In Brandubh and Copenhagen that means reaching a corner. In Tablut the king escapes to any square on the edge by default; Options can make it a corner only. The attackers win when the king is captured. A side with no legal move on its turn loses. If the same position comes up three times the game is a draw, except in Copenhagen: there repeating loses for the defenders. Also only in Copenhagen, the attackers win when they close an unbroken ring around all the defenders and the king (attackers touching at a corner count as joined), so that none of them can reach the edge."),
        "",
        root.t("<b>Left out.</b> Two Copenhagen rules are not played: shieldwall captures (taking a row of pieces along the edge at once) and the defenders winning with an edge fort."),
        "",
        root.t("<b>Controls.</b> Tap a piece to select it; green dots mark where it can go. Tap a dot to move. A red ring marks a piece the other side could capture next turn. Hint suggests a move: a dark ring for the piece, a blue ring for the square. The tablet thinks in short bursts, so the screen stays usable; opening Options stops it. New game starts again."),
        "",
        root.t("<b>Options.</b> Board, Play as (attackers, defenders or random), Opponent (the tablet, or two players taking turns) and the tablet's level (Easy, Normal, Hard; the higher levels think longer). The rule options are King is armed, King captured by (the board's usual rule, 2 sides or 4 sides) and, for Tablut, whether the king escapes to any edge square or only a corner. Board, side, opponent and rules apply from the next game. The aids are Show move dots, Ring pieces in danger and Confirm moves before they are played (shows Confirm and Cancel buttons). The tablet's speed is the pause before it starts thinking."),
        "",
        root.t("<b>Tips.</b> As defenders, look for a king move that threatens two exits at once: the attackers can block only one. As attackers, first guard the squares beside the corners, then close the ring slowly. Keep your pieces in pairs so they are harder to sandwich.")
    ].join("\n")
}
