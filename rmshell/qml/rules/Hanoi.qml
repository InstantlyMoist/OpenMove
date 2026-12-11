import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Move the whole stack of discs from the first peg (A) to the last peg (C)."),
        "",
        root.t("<b>Setup.</b> Three pegs, A, B and C. All the discs start on peg A, stacked from the largest at the bottom to the smallest on top. You choose how many discs, from 3 to 8; more discs is much harder."),
        "",
        root.t("<b>Turn.</b> Move exactly one disc at a time. You may only take the top disc of a stack, and you may never place a disc on top of a smaller disc. You can put a disc on an empty peg or onto a larger disc."),
        "",
        root.t("<b>Scoring / winning.</b> You win when all the discs are stacked on peg C. The fewest moves possible with n discs is 2^n − 1: 7 for three discs, 15 for four, 31 for five, 63 for six, 127 for seven and 255 for eight. Your count is compared to this minimum, and your best result for each size is saved."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap the peg you want to take a disc <i>from</i> (its top disc gets a blue outline), then tap the peg you want to move it <i>to</i>."),
        root.t("• Tap the same peg again to cancel. An illegal move simply cancels your selection."),
        root.t("• The number buttons choose the number of discs and restart. <b>Restart</b> resets the current size."),
        "",
        root.t("<b>Tips.</b> To move a tower of n discs, first move the top n−1 discs to the spare peg, then move the biggest disc to the target, then move the n−1 discs on top of it. With an odd number of discs, the smallest disc moves A to C to B to A, and so on; with an even number, A to B to C to A. Alternate: move the smallest disc, then make the only other legal move, and repeat.")
    ].join("\n")
}
