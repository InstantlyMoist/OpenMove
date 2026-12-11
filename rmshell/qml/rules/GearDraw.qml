import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> Gear Draw makes spirograph-style curves called hypotrochoids. A small circle rolls around inside a big fixed circle, and a pen stuck part-way along the small circle draws the path."),
        "",
        root.t("<b>The three settings.</b>"),
        root.t("• <b>Outer R</b> is the radius of the fixed circle."),
        root.t("• <b>Inner r</b> is the radius of the rolling circle. It must be smaller than R."),
        root.t("• <b>Pen d</b> is how far the pen sits from the centre of the rolling circle. A pen near the rim makes wide loops; a pen near the centre makes a gentle wobble."),
        "",
        root.t("<b>Loops.</b> The curve closes after a number of loops shown under the drawing. Fractions reduce: R 96 with r 60 closes after 5 loops, not 60."),
        "",
        root.t("<b>Colour.</b> Tap a swatch to change the ink."),
        "",
        root.t("<b>Save and browse.</b> Save keeps the current design (up to 12). Prev and Next step through your saved designs and load their settings. Random makes a surprise design."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Try r values that share no common factor with R. The curve then fills in many loops and looks dense."),
        root.t("• Make r a simple fraction of R, like one third or one quarter, for tidy star patterns with few loops."),
        root.t("• Change only one setting at a time. Small steps show how each one reshapes the curve."),
        root.t("• Draw the same settings in two colours by saving, changing the ink, and saving again.")
    ].join("\n")
}
