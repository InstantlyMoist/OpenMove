import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Switch off every light on the 5×5 grid."),
        "",
        root.t("<b>Setup.</b> Some of the 25 squares start lit. Every puzzle is built so that it can definitely be solved."),
        "",
        root.t("<b>Turn.</b> Press any square. That square <i>and</i> its neighbours directly above, below, left and right all flip: lit squares go dark and dark squares light up. Squares on edges and corners have fewer neighbours, so they flip fewer lights. Diagonal neighbours are not affected."),
        "",
        root.t("<b>Scoring / winning.</b> You win when all the lights are out. Fewer presses is better. The puzzle is generated from a known number of presses, shown as <b>PAR</b>; you can often match it or come close. Pressing the same square twice cancels out, and the order of presses never matters, so you never need to press a square more than once."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap a square to press it. Lit squares are yellow with a heavy outline."),
        root.t("• The header shows your level, your moves so far and the par."),
        root.t("• <b>Restart</b> puts the same puzzle back to its start. <b>New</b> makes a fresh puzzle at this level."),
        root.t("• Each level is harder (more lights, more presses needed). Clearing a level unlocks <b>Level ›</b>; <b>‹ Level</b> goes back to replay earlier ones. Your progress is saved."),
        "",
        root.t("<b>Tips.</b> Work top to bottom: for each lit square in the row above, press the square directly beneath it to turn it off, and so push all the lights down to the bottom row. Then look at the pattern left in the bottom row; each pattern needs a particular press on the top row, so undo and retry with that first. Or just experiment, since presses are reversible.")
    ].join("\n")
}
