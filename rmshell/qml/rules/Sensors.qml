import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Level.</b> Lay the tablet on its back on a surface. The black bubble drifts toward the high side and turns green when the surface is level within half a degree."),
        "",
        root.t("<b>Angle finder.</b> Stand the tablet on one of its edges, or hold an edge against a wall, shelf or picture frame. The big number is the angle from upright. <b>Hold</b> freezes the reading."),
        "",
        root.t("<b>Set zero here.</b> If a surface you trust reads slightly off, place the tablet on it and tap Set zero here. Reset zero clears it."),
        "",
        root.t("<b>Ruler.</b> Centimetres on the left, inches on the right; zero is the top tick. Check it once against a real ruler and use − and + to calibrate."),
        "",
        root.t("<b>Device.</b> Room and battery temperature, battery health (capacity compared with new, charge cycles), and pen battery. The room reading comes from the motion chip, so it runs warm while charging.")
    ].join("\n")
}
