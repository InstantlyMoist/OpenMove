import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> An air quality and pollen forecast for your home location (set in Settings), for the next 24 hours, from the Open-Meteo service."),
        "",
        root.t("<b>Metrics.</b> Pick AQI, PM2.5, PM10, Birch or Grass with the buttons at the top."),
        "",
        root.t("<b>AQI.</b> The European Air Quality Index. Lower is better: Good, Fair, Moderate, Poor, Very poor or Extremely poor. Bars take the band colour, and the background shading marks the bands."),
        "",
        root.t("<b>PM2.5 and PM10</b> are fine and coarse airborne particles, in µg/m³. Lower is better."),
        "",
        root.t("<b>Pollen</b> is counted in grains per cubic metre of air. Higher means more pollen. Pollen data covers Europe and can be missing."),
        "",
        root.t("<b>Chart.</b> The outlined first bar is the current hour. Hour labels use local time."),
        "",
        root.t("<b>Tips.</b> Plan outdoor exercise for the hours with Good or Fair air. The last forecast is kept for offline use.")
    ].join("\n")
}
