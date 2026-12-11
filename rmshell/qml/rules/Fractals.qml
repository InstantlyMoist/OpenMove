import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>How to use.</b> This is an explorer for two famous fractals, shapes with endless detail that never run out however far you zoom."),
        "",
        root.t("<b>What you are looking at.</b> Every pixel is a number on the complex plane. For each one the app repeats a tiny formula, z becomes z squared plus c, and counts how many repeats it takes before the value flies off to infinity. Pixels that never escape are painted black. The colour of the others shows how quickly they escaped."),
        root.t("• <b>Mandelbrot set.</b> c is the pixel itself and z starts at zero."),
        root.t("• <b>Julia set.</b> c is one fixed number and z starts at the pixel. Every different c gives a different Julia shape."),
        "",
        root.t("<b>Controls.</b>"),
        root.t("• <b>Tap</b> anywhere on the picture to zoom in 3x, centred on the spot you touched."),
        root.t("• <b>Zoom out</b> widens the view. <b>Reset</b> returns to the starting view."),
        root.t("• <b>Julia / Mandel</b> switches between the two sets."),
        root.t("• <b>Julia here</b> (in Mandelbrot mode) uses the centre of your current view as the Julia constant c. In Julia mode the same button becomes <b>Next c</b> and cycles through famous constants."),
        root.t("• <b>Iter - / +</b> halves or doubles the maximum repeat count (32 to 512). More iterations show finer detail near the edge of the set but draw more slowly."),
        root.t("• The palette button cycles Grey, Fire, Ocean and Forest colour schemes."),
        "",
        root.t("<b>Drawing.</b> The picture is drawn at low resolution and then enlarged, row by row from the top, so you can see it fill in. Your view is remembered."),
        "",
        root.t("<b>Tips.</b> Zoom into the thin edge of the Mandelbrot set, near the points where the black blob meets the colours: that is where the spirals and tiny copies of the whole set live. Raise the iteration count when deep zooms look blocky.")
    ].join("\n")
}
