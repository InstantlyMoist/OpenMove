.pragma library
// Open-Meteo air quality helpers. Coordinates are rounded to 2 decimals on purpose.
function url(lat, lon) { return "https://air-quality-api.open-meteo.com/v1/air-quality?latitude=" + Number(lat).toFixed(2) + "&longitude=" + Number(lon).toFixed(2) + "&hourly=pm10,pm2_5,european_aqi,birch_pollen,grass_pollen&forecast_days=2" }
var METRICS = [
    { key: "european_aqi", label: "AQI", unit: "European AQI", aqi: true },
    { key: "pm2_5", label: "PM2.5", unit: "µg/m³ fine particles", aqi: false },
    { key: "pm10", label: "PM10", unit: "µg/m³ coarse particles", aqi: false },
    { key: "birch_pollen", label: "Birch", unit: "grains/m³ pollen", aqi: false },
    { key: "grass_pollen", label: "Grass", unit: "grains/m³ pollen", aqi: false }
];
// European Air Quality Index bands (upper limit exclusive).
var BANDS = [
    { max: 20, name: "Good", color: "#178a3c" },
    { max: 40, name: "Fair", color: "#7cb342" },
    { max: 60, name: "Moderate", color: "#e09a00" },
    { max: 80, name: "Poor", color: "#e0601a" },
    { max: 100, name: "Very poor", color: "#d4141c" },
    { max: 1e9, name: "Extremely poor", color: "#5b1a7a" }
];
function band(v) {
    if (v === null || v === undefined || isNaN(v)) return null;
    for (var i = 0; i < BANDS.length; i++) if (v < BANDS[i].max) return BANDS[i];
    return BANDS[BANDS.length - 1];
}
// Open-Meteo without a timezone parameter returns UTC times like "2026-12-06T13:00".
function utcMs(t) { return new Date(t + ":00Z").getTime() }
// Index of the hour that contains nowMs (or -1 if the forecast has already passed).
function startIndex(times, nowMs) {
    if (!times || !times.length) return -1;
    var h = Math.floor(nowMs / 3600000) * 3600000;
    for (var i = 0; i < times.length; i++) if (utcMs(times[i]) >= h) return i;
    return -1;
}
// Round for display: integers for big numbers, one decimal below 10.
function fmt(v) {
    if (v === null || v === undefined || isNaN(v)) return "–";
    return v >= 10 ? String(Math.round(v)) : (Math.round(v * 10) / 10).toString();
}
