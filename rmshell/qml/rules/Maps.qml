import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Maps</b> works offline once a region is on the tablet."),
        "",
        root.t("<b>Get a region.</b> Tap Download maps, pick one and wait. Big regions take a while: use Wi-Fi."),
        "",
        root.t("<b>Look around.</b> Drag the map to move it. + and − change the zoom. Centre goes back to the region."),
        "",
        root.t("<b>Find a place.</b> Tap Search, type a town or street and tap Enter. Tap a result to show it."),
        "",
        root.t("<b>Keep a spot.</b> Tap Save spot to bookmark the middle of the map. Saved places are listed on the Maps home screen."),
        "",
        root.t("Map data © OpenStreetMap contributors.")
    ].join("\n")
}
