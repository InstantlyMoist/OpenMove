import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A live view of the planet: the strongest recent earthquakes and the current position of the International Space Station (ISS), drawn on a simple world map. Your home location (set in Settings) is marked with a black diamond labelled YOU."),
        "",
        root.t("<b>Data.</b> Earthquakes come from the US Geological Survey: every quake of magnitude 2.5 or more in the last 24 hours. The ISS position comes from the open-notify service and refreshes every minute. If you are offline the app shows the last data it saved, and the top bar says <i>cached</i> instead of <i>live</i>."),
        "",
        root.t("<b>Reading the map.</b>"),
        root.t("• The map is flat, with longitude across (west to east) and latitude up and down. Faint lines are every 30 degrees. The outline is deliberately coarse."),
        root.t("• Circles are earthquakes. Bigger means stronger. Blue is magnitude 2.5 to 4, amber is 4 to 5, red is 5 and above. Each step of one magnitude is about 32 times more energy."),
        root.t("• The blue ring with side bars is the ISS. It circles the Earth every 92 minutes at about 27,600 km/h, so its position changes quickly."),
        "",
        root.t("<b>How to use it.</b>"),
        root.t("• The blue card shows which region the ISS is over, how far it is from you and in which compass direction."),
        root.t("• Below, quakes are listed five per page. Choose Biggest, Latest or Nearest to sort them. Each row shows magnitude, place, distance and direction from you, depth and how long ago it happened."),
        root.t("• Tap a row to ring that quake on the map; tap again to clear. Prev and Next turn the pages. Refresh fetches new data right now."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Most large quakes are around the Pacific 'Ring of Fire'."),
        root.t("• Deep quakes (hundreds of km) are felt over a wider area but are usually less damaging than shallow ones of the same size."),
        root.t("• Quakes of magnitude 6 and above in the list are worth a look in the news.")
    ].join("\n")
}
