import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Short pen rounds, each scored from 0 to 100. A perfect drawing scores about 100, a sloppy one clearly less. Draw with the pen: fingers don't draw. Tap <b>Done</b> when you are happy with your drawing, or <b>Clear</b> to start it again. You can draw a target in several strokes."),
        "",
        root.t("<b>The five kinds of round.</b>"),
        root.t("• <b>Trace.</b> A wobbly dotted path runs from the green dot to the ring. Trace it. The score comes from how close your line stays to the path and how much of the path you covered."),
        root.t("• <b>Mirror.</b> A squiggle is shown on one side of the dashed line. Draw its mirror image on the other side, as if the line were a mirror. Where you draw matters here."),
        root.t("• <b>Perfect Shape.</b> You are asked for a circle, square, triangle or star. A circle is judged by a least-squares circle fitted to your line (how round it is). The other shapes are matched against the ideal shape at any size, position and turn. Closing the shape (ending where you started) counts, and so do straight sides and sharp corners."),
        root.t("• <b>Steady Hand.</b> Draw a straight line from the green dot to the ring. A curve above the field shows how hard to press along the line: hard at both ends, light in the middle. The score is how straight the line is, how much of it you drew, and how well your pen pressure follows the curve (the shape counts, not how strong your pen press is). If the pen's pressure is not available, the curve is not shown and the line is scored on how straight it is and how even your speed is."),
        root.t("• <b>Memory Copy.</b> A shape shows for 3 seconds, then it is hidden. Draw it from memory. It may be at any size and place, but keep it the same way up."),
        "",
        root.t("<b>Every round is new.</b> The targets are made at random for each round, so you never get the same one twice."),
        "",
        root.t("<b>Solo.</b> You play the chosen number of rounds. Your best score for each kind of round and your best game average are kept on the start screen. A new best is shown at the end."),
        "",
        root.t("<b>Two to four players.</b> Pass the pen around. In each round every player draws the same target, one after the other; the screen asks who is next. When everyone has drawn, all drawings are shown over the target in each player's colour (black, red, green, amber) with the scores. At the end the totals decide the winner, or a tie."),
        "",
        root.t("<b>After each round</b> you see your drawing over the target (the target is dotted in blue where it was hidden) and your score."),
        "",
        root.t("<b>Options.</b>"),
        root.t("• <b>Players:</b> solo, or 2 to 4 passing the pen."),
        root.t("• <b>Rounds:</b> 3, 5, 8 or 10 per game."),
        root.t("• <b>Difficulty:</b> Easy has simpler targets and forgives more; Hard has more complex targets and is stricter. A perfect drawing scores about 100 on every level."),
        root.t("• <b>Modes in the mix:</b> choose which kinds of round are played. Every kind is dealt once before any repeats."),
        root.t("• <b>Auto-advance:</b> moves on to the next round 6 seconds after the result. Off: tap Next round."),
        root.t("• <b>Show the path while tracing:</b> on by default. Off: the path shows for 3 seconds and you trace it from memory."),
        root.t("• <b>Show my score while drawing:</b> off by default. On: your score so far is shown after each stroke."),
        root.t("• <b>Left-handed layout:</b> in Mirror the squiggle is on the right and you draw on the left."),
        root.t("Modes, rounds, players and difficulty apply from the next game; the other options apply at once. A game in progress is saved when you leave."),
        "",
        root.t("<b>Tips.</b> Draw smoothly and don't lift the pen more than you need. In Mirror, look at where the squiggle crosses the dashed line first. For shapes, take your time over the corners.")
    ].join("\n")
}
