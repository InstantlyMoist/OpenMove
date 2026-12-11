import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A graphing calculator. It plots up to three functions of x at the same time, in red, blue and green."),
        "",
        root.t("<b>Entering a function.</b> Tap one of the three rows (y1, y2, y3) to select it, then type with the keypad. The row shows what you have typed. A red ! on the row, and a red message under the rows, means the expression cannot be read yet."),
        "",
        root.t("<b>What you can type.</b>"),
        root.t("• Numbers, x, and the constants π (pi) and e"),
        root.t("• + − × ÷ and ^ for powers (x^2 is x squared; powers work right to left, so 2^3^2 = 512)"),
        root.t("• Brackets ( ). Multiplication can be left out: 2x, 3(x+1), x sin(x) all work"),
        root.t("• sin, cos, tan (angles in radians), sqrt, abs, ln (natural log), log (base 10), exp (e to the power)"),
        root.t("• Keys: ⌫ deletes the last character (or a whole function name), C clears the row, x², x³, 1/x and −x are shortcuts"),
        "",
        root.t("<b>Looking around.</b>"),
        root.t("• ← → ↑ ↓ move the view by a quarter of the screen"),
        root.t("• + zooms in, − zooms out"),
        root.t("• home goes back to the start view (x from −10 to 10)"),
        root.t("• hide / show next to a row turns a curve off without deleting it"),
        "",
        root.t("<b>Trace.</b> Tap anywhere on the graph. The marker jumps to the curve nearest your finger at that x and the exact x and y values appear under the rows. Tap different spots to read off values, find roots (where y = 0) and crossings."),
        "",
        root.t("<b>Notes.</b> Gaps in a curve are normal: sqrt of a negative number, 1/x at 0 or tan at its asymptotes are undefined there. Your functions and view are remembered."),
        "",
        root.t("<b>Tips.</b> To find where two curves cross, trace one and then the other near the same x and compare the y values, zooming in for more precision.")
    ].join("\n")
}
