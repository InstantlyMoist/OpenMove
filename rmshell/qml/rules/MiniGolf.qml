import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Sink the ball in the cup (the black hole with the red flag) in as few strokes as you can. Each hole has a par, the number of strokes an expert needs. Over 9 or 18 holes the lowest total wins."),
        "",
        root.t("<b>Your shot.</b> Put your pen or finger on the ball and pull back, like a slingshot. The ball flies the opposite way; the further you pull, the harder it goes (the percentage shows the power, full power at about 220 px). Let go to shoot. Pull less than a thumb's width and nothing happens, so you can change your mind."),
        "",
        root.t("<b>The result.</b> The ball is not animated: you see it at rest where it stopped, and the dotted trail shows the way it rolled."),
        "",
        root.t("<b>The course.</b>"),
        root.t("• Walls (black lines, grey blocks) and round bumpers make the ball bounce, losing a little speed. An angled wall sends it off at the matching angle."),
        root.t("• Sand (dotted) slows the ball a lot."),
        root.t("• Water (blue waves) costs one extra stroke, and the ball goes back to where you hit it from."),
        root.t("• A slope (arrows) pushes the ball in the direction of the arrows."),
        root.t("• The cup keeps a ball that rolls in slowly. A fast ball skips over it."),
        "",
        root.t("<b>Several players.</b> With 2 to 4 players everyone plays a hole in turn before the next hole starts: tap <i>Next player</i> and hand over the tablet. The boxes under the course show everyone's total and score against par."),
        "",
        root.t("<b>Scoring.</b> You score the strokes you took on the hole. If you have not sunk the ball after the most strokes allowed, it is picked up and the hole scores that number. <i>Card</i> shows the scorecard (green: under par, yellow: over par). Your best round is kept, unless you used hints in it."),
        "",
        root.t("<b>Hint.</b> The Hint button (once per hole) draws a blue dotted line for a good shot from where the ball lies, and tells you how hard to pull. A round in which you used a hint is not kept as your best."),
        "",
        root.t("<b>Options.</b>"),
        root.t("• <i>Holes</i>: the front 9, the back 9 or all 18. <i>Players</i>: 1 to 4. Both start with the next game."),
        root.t("• <i>Show the aim line</i> draws a short dotted preview of the shot while you pull back: it stops after about 250 px or at the first bounce, so you still have to judge the rest yourself."),
        root.t("• <i>Show the ball trail</i> keeps the dots of your shots on the hole."),
        root.t("• <i>Most strokes per hole</i>: 6, 8 or 10, then the ball is picked up."),
        root.t("• <i>Next hole by itself</i>: when everyone has finished a hole the game goes on to the next one after a moment; off, you tap Next hole.")
    ].join("\n")
}
