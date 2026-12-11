import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A live map of the sky over your home location (set in Settings), computed from the current time. It shows about 260 of the brightest stars, the main constellation lines, the Sun, the Moon and the five planets you can see without a telescope: Mercury, Venus, Mars, Jupiter and Saturn."),
        "",
        root.t("<b>Reading the chart.</b> The big circle is the whole sky above the horizon, as if you lay on your back looking up. The centre is straight overhead (the zenith) and the edge is the horizon. North is at the top, but <i>East is on the LEFT and West on the RIGHT</i>, because you are looking up, not down at a map. Hold the tablet over your head with the N at the north and it matches the sky. Bigger dots are brighter stars. The two thin rings mark 30 and 60 degrees above the horizon."),
        "",
        root.t("<b>Planets, Sun and Moon.</b> Planets are coloured rings with their name (Venus amber, Mars red, Jupiter blue, Saturn brown, Mercury grey). The Moon is drawn with its current phase. Positions are approximate (about a degree for planets), which is plenty to find them by eye. A planet that is below the horizon is listed as such under the chart."),
        "",
        root.t("<b>How to use it.</b>"),
        root.t("• Tap any star, planet, Moon or Sun: the card under the chart shows its name, constellation, brightness (lower magnitude = brighter) and where to look (altitude above the horizon, and compass direction)."),
        root.t("• ‹ 1 h / 1 h › move the time by an hour, ‹‹ 1 d / 1 d ›› by a day. Watch the sky turn through the night, or look ahead to a clear evening. Now returns to the present."),
        root.t("• Lines switches the constellation lines on or off."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Find Polaris (the North Star) near the centre-top: its height above the horizon equals your latitude."),
        root.t("• In winter look for Orion, with the three belt stars in a row and red Betelgeuse above them. Follow the belt down-left to reach Sirius, the brightest star."),
        root.t("• A bright 'star' that does not twinkle and is not in the catalogue is usually a planet. Stars are drawn even in daytime, so check the Sun's altitude: you need it well below the horizon for a dark sky.")
    ].join("\n")
}
