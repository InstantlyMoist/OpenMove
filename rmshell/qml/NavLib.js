.pragma library
// Field navigation calculations. Bearings are degrees clockwise from north, 0 to 359.

function norm(d) { return ((d % 360) + 360) % 360; }

// The bearing you walk back along: add or subtract 180.
function backBearing(b) { return norm(b + 180); }

// Magnetic bearing to true bearing. Declination is positive when magnetic north lies east of true north.
function magToTrue(mag, decl) { return norm(mag + decl); }
function trueToMag(tru, decl) { return norm(tru - decl); }

var POINTS = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"];
function compassPoint(b) { return POINTS[Math.round(norm(b) / 22.5) % 16]; }

// Ground distance in metres for a distance measured on a map with the given scale denominator (1:N).
function groundMetres(mapCm, scaleDenom) { return mapCm * scaleDenom / 100; }

// Distance walked with a pace count and a pace length in metres.
function paceDistance(paces, paceLenM) { return paces * paceLenM; }

// Pace length from a calibration walk of a known distance.
function paceFromCalibration(distanceM, paces) { return paces > 0 ? distanceM / paces : 0; }
