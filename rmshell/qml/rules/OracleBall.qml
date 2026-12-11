import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Ask the oracle a yes-or-no question and see what it says. There is no winning or losing; it is for fun, or for a decision you have already half-made."),
        "",
        root.t("<b>How to ask.</b> Think of your question silently, then tap the ball or press Shake the ball. The ball shakes for a moment and then shows one of twenty classic answers on its triangle."),
        "",
        root.t("<b>The twenty answers</b> fall into three groups, and the triangle is tinted to match:"),
        root.t("• <b>Green (10):</b> affirmative, such as It is certain, Most likely, Yes."),
        root.t("• <b>Amber (5):</b> non-committal, such as Ask again later, Cannot predict now."),
        root.t("• <b>Red (5):</b> negative, such as Don't count on it, My reply is no, Very doubtful."),
        "",
        root.t("<b>Recent answers.</b> The last three answers are listed under the ball, newest first. The number of questions you have asked is shown in the header and saved between visits."),
        "",
        root.t("<b>Fair play.</b> The same answer never comes up twice in a row."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Ask a question that can be answered yes or no, such as Should I take the job? Open questions get a shrug."),
        root.t("• Ask again if the answer does not help, but notice when you keep changing the question until you get a yes."),
        root.t("• Use it as a coin toss with a bit of wit: decide in advance what each answer will mean for you.")
    ].join("\n")
}
