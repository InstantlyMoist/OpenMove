.pragma library
// Shared logic for the NES and Game Gear apps (rmnes / rmgg emulators). Pure: no Qt, no root.
// Button codes are the ones the emulator programs read from their key FIFO:
//   0 right, 1 left, 2 up, 3 down, 4 A (NES) or button 1 (Game Gear), 5 B or button 2, 6 Select, 7 Start.
// Game Gear has no Select button: code 6 is never sent.

var NES = "nes", GG = "gg"

// The touch pads on the 954 px wide page, the same D-pad layout as the Game Boy app.
var DPAD = [
    { x: 40,  y: 140, w: 150, h: 150, keys: [2, 1] },
    { x: 190, y: 140, w: 150, h: 150, keys: [2], label: "▲" },
    { x: 340, y: 140, w: 150, h: 150, keys: [2, 0] },
    { x: 40,  y: 290, w: 150, h: 150, keys: [1], label: "◀" },
    { x: 340, y: 290, w: 150, h: 150, keys: [0], label: "▶" },
    { x: 40,  y: 440, w: 150, h: 150, keys: [3, 1] },
    { x: 190, y: 440, w: 150, h: 150, keys: [3], label: "▼" },
    { x: 340, y: 440, w: 150, h: 150, keys: [3, 0] }
]

// the two round buttons and the Start/Select keys, per system
function padsFor(kind) {
    var pads = DPAD.slice()
    if (kind === GG) {
        pads.push({ x: 720, y: 170, w: 200, h: 200, keys: [4], label: "1", round: true })
        pads.push({ x: 520, y: 310, w: 200, h: 200, keys: [5], label: "2", round: true })
        pads.push({ x: 377, y: 660, w: 200, h: 90,  keys: [7], label: "START", small: true })
    } else {
        pads.push({ x: 720, y: 170, w: 200, h: 200, keys: [4], label: "A", round: true })
        pads.push({ x: 520, y: 310, w: 200, h: 200, keys: [5], label: "B", round: true })
        pads.push({ x: 250, y: 660, w: 200, h: 90,  keys: [6], label: "SELECT", small: true })
        pads.push({ x: 504, y: 660, w: 200, h: 90,  keys: [7], label: "START", small: true })
    }
    return pads
}

// The codes held down by the touch points ({x, y, pressed} objects, as MultiPointTouchArea gives them).
function heldFrom(points, pads) {
    var now = {}
    for (var i = 0; i < points.length; i++) {
        var p = points[i]
        if (!p || !p.pressed) continue
        for (var j = 0; j < pads.length; j++) {
            var b = pads[j]
            if (p.x >= b.x && p.x < b.x + b.w && p.y >= b.y && p.y < b.y + b.h) {
                for (var k = 0; k < b.keys.length; k++) now[b.keys[k]] = true
                break
            }
        }
    }
    return now
}

// Keyboard and controller names to button codes (presses only, so the caller releases them after a moment).
function keyMapFor(kind) {
    var m = { right: 0, left: 1, up: 2, down: 3, enter: 7, tab: 6, backspace: 5, pagedown: 4, pageup: 5 }
    if (kind === GG) delete m.tab          // no Select on the Game Gear
    return m
}
// Keys typed as text: space and x press the first button, z the second, like the Game Boy app.
function textKeyCode(ch) {
    var c = String(ch).toLowerCase()
    if (c === " " || c === "x" || c === "a") return 4
    if (c === "z" || c === "b") return 5
    return undefined
}

// One page of a list: page is 0-based, the result says what to show.
function pageOf(count, page, size) {
    var pages = Math.max(1, Math.ceil(count / size))
    var p = Math.min(Math.max(0, page), pages - 1)
    return { page: p, pages: pages, start: p * size, end: Math.min(count, (p + 1) * size) }
}

// "robotfindskitten.nes" -> "robotfindskitten", "Super_Thing.gg" -> "Super Thing"
function romTitle(file) {
    return String(file).replace(/\.[A-Za-z0-9]+$/, "").replace(/_/g, " ")
}

function systemName(kind) { return kind === GG ? "Game Gear" : "NES" }
function systemLong(kind) { return kind === GG ? "Sega Game Gear" : "Nintendo Entertainment System" }
// t: "B/W"
// t: "Grey"
// t: "Colour"
function modeName(m) { return ["B/W", "Grey", "Colour"][m] || "Grey" }

// Free games: homebrew whose authors share them freely, downloaded only when the player asks.
// Every entry comes from the author's own release page (checked with curl -sIL) and is redistributable under its licence.
var FREE_GAMES = {
    nes: [
        { file: "robotfindskitten.nes", title: "Robot Finds Kitten", by: "Damian Yerrick", licence: "zlib",
          url: "https://github.com/pinobatch/rfk-nes/releases/download/v0.10/robotfindskitten.nes" },
        { file: "croom.nes", title: "Concentration Room", by: "Damian Yerrick", licence: "GPL-3.0",
          url: "https://github.com/pinobatch/croom-nes/releases/download/v0.02a/croom.nes" },
        { file: "thwaite.nes", title: "Thwaite", by: "Damian Yerrick", licence: "GPL-3.0",
          url: "https://github.com/pinobatch/thwaite-nes/releases/download/v0.04/thwaite.nes" },
        { file: "allpads.nes", title: "All Pads test", by: "Damian Yerrick", licence: "zlib",
          url: "https://github.com/pinobatch/allpads-nes/releases/download/v0.09/allpads.nes" }
    ],
    gg: []
}
function freeGames(kind) { return FREE_GAMES[kind] || [] }

if (typeof module !== "undefined") module.exports = {
    NES: NES, GG: GG, padsFor: padsFor, heldFrom: heldFrom, keyMapFor: keyMapFor, textKeyCode: textKeyCode,
    pageOf: pageOf, romTitle: romTitle, systemName: systemName, systemLong: systemLong, modeName: modeName,
    freeGames: freeGames
}
