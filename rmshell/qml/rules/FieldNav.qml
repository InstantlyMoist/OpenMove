import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>How to use.</b> Learn lists four topics with pages to read. Tools holds three calculators."),
        "",
        root.t("<b>Pacing.</b> Tap +1 pace each time one foot touches the ground. The estimated distance uses your pace length. Calibrate by walking exactly 100 m and tapping Calibrate; the pace length is saved."),
        "",
        root.t("<b>Bearing.</b> Set a magnetic bearing with the buttons. It shows the back bearing and the true bearing once you set your local declination (east positive, west negative)."),
        "",
        root.t("<b>Map scale.</b> Choose the map scale, then add the length you measured on the map in centimetres. The ground distance is calculated."),
        "",
        root.t("<b>Tips.</b> Keep a compass away from metal. Check declination on your map margin. Combine two methods for finding north when you can.")
    ].join("\n")
}
