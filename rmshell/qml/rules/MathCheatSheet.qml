import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A pocket reference with the formulas you meet most often in school and early university maths: algebra, geometry, trigonometry, calculus, statistics and the unit circle."),
        "",
        root.t("<b>How to use.</b> Tap a topic to open its sheet. Each row has a small blue label and the formula beneath it. Sheets with a picture show the shape the formulas describe. Use ‹ Prev and Next › to move between sheets, or Sheets to return to the list."),
        "",
        root.t("<b>Notation.</b> θ is an angle, π is about 3.14159, and ln is the natural log (base e). The symbol Σ means 'add up', and ∫ means integral. Primes (′) mark derivatives."),
        "",
        root.t("<b>Tips.</b> Learn SOH-CAH-TOA for right triangles and the unit circle values for 0°, 30°, 45°, 60° and 90°; most trig questions reduce to these. In calculus, the power rule and the chain rule cover most of the derivatives you will meet at first.")
    ].join("\n")
}
