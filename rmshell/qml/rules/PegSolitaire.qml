import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Remove pegs by jumping over them until only one peg is left, ideally in the centre hole."),
        "",
        root.t("<b>Setup.</b> The board is a plus-shaped cross with 33 holes. Every hole holds a peg except the centre, which is empty."),
        "",
        root.t("<b>Turn.</b> Choose a peg and jump it in a straight line (up, down, left or right, never diagonally) over a directly neighbouring peg into the empty hole just beyond it. The peg you jumped over is removed. You may only jump into an empty hole, and only over exactly one peg. There are no turns: keep going until no jumps remain."),
        "",
        root.t("<b>Scoring / winning.</b> The fewer pegs left, the better. One peg left is a win; one peg in the centre hole is a perfect game. If no jumps remain and there are several pegs, the game is over."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap a peg to select it (it turns red). Only pegs that can currently jump can be selected. Empty holes it can reach are highlighted with an orange ring."),
        root.t("• Tap a highlighted hole to jump. If the same peg can jump again, it stays selected so you can chain jumps; tap another peg to switch."),
        root.t("• <i>Undo</i> takes back moves one at a time, as many as you like. <i>Restart</i> resets the board."),
        root.t("• The header shows pegs left. When stuck, the message says so with your final count."),
        "",
        root.t("<b>Tips.</b> Don't strip the pegs from one side early; keep your pegs together in groups so they can jump each other. Try to clear the corners of the cross first. The classic solution takes 31 jumps. Undo is free, so experiment.")
    ].join("\n")
}
