.pragma library
// Free sample songs for the Music app. Not bundled: downloaded to the music folder only when you tap
// "Get free songs" (player.downloadSamples(SAMPLES)). Every one may be redistributed: public domain, CC0,
// or CC BY 4.0 with the attribution in `licence`. Sources and licences: docs/CREDITS.md.
var CC_BY = "Licensed under Creative Commons: By Attribution 4.0 License, http://creativecommons.org/licenses/by/4.0/"

var SAMPLES = [
    { url: "https://archive.org/download/OpenGoldbergVariations/Kimiko%20Ishizaka%20-%20J.S.%20Bach-%20-Open-%20Goldberg%20Variations%2C%20BWV%20988%20%28Piano%29%20-%2001%20Aria.mp3",
      file: "Bach_Goldberg_Aria.mp3", bytes: 5849600, title: "Goldberg Variations: Aria", artist: "J.S. Bach, Kimiko Ishizaka",
      licence: "CC0 1.0 (public domain dedication). The Open Goldberg Variations, archive.org/details/OpenGoldbergVariations" },
    { url: "https://archive.org/download/musopen-chopin/Fantasie%20Impromptu%20Op.%2066.mp3",
      file: "Chopin_Fantaisie_Impromptu.mp3", bytes: 6707200, title: "Fantaisie-Impromptu, Op. 66", artist: "Frédéric Chopin, Musopen",
      licence: "CC0 1.0 (public domain dedication). Musopen, archive.org/details/musopen-chopin" },
    { url: "https://archive.org/download/MapleLeafRag/MapleLeafRag.mp3",
      file: "Joplin_Maple_Leaf_Rag.mp3", bytes: 3449044, title: "Maple Leaf Rag", artist: "Scott Joplin, Zachary Brewster-Geisz",
      licence: "Public domain. archive.org/details/MapleLeafRag" },
    { url: "https://incompetech.com/music/royalty-free/mp3-royaltyfree/Backbay%20Lounge.mp3",
      file: "MacLeod_Backbay_Lounge.mp3", bytes: 8531962, title: "Backbay Lounge", artist: "Kevin MacLeod",
      licence: "\"Backbay Lounge\" Kevin MacLeod (incompetech.com). " + CC_BY },
    { url: "https://incompetech.com/music/royalty-free/mp3-royaltyfree/Hustle.mp3",
      file: "MacLeod_Hustle.mp3", bytes: 4824325, title: "Hustle", artist: "Kevin MacLeod",
      licence: "\"Hustle\" Kevin MacLeod (incompetech.com). " + CC_BY },
    { url: "https://incompetech.com/music/royalty-free/mp3-royaltyfree/Surf%20Shimmy.mp3",
      file: "MacLeod_Surf_Shimmy.mp3", bytes: 3934390, title: "Surf Shimmy", artist: "Kevin MacLeod",
      licence: "\"Surf Shimmy\" Kevin MacLeod (incompetech.com). " + CC_BY },
    { url: "https://incompetech.com/music/royalty-free/mp3-royaltyfree/Voxel%20Revolution.mp3",
      file: "MacLeod_Voxel_Revolution.mp3", bytes: 2600392, title: "Voxel Revolution", artist: "Kevin MacLeod",
      licence: "\"Voxel Revolution\" Kevin MacLeod (incompetech.com). " + CC_BY },
    { url: "https://incompetech.com/music/royalty-free/mp3-royaltyfree/Ether%20Vox.mp3",
      file: "MacLeod_Ether_Vox.mp3", bytes: 4123322, title: "Ether Vox", artist: "Kevin MacLeod",
      licence: "\"Ether Vox\" Kevin MacLeod (incompetech.com). " + CC_BY },
    { url: "https://incompetech.com/music/royalty-free/mp3-royaltyfree/Carefree.mp3",
      file: "MacLeod_Carefree.mp3", bytes: 6566713, title: "Carefree", artist: "Kevin MacLeod",
      licence: "\"Carefree\" Kevin MacLeod (incompetech.com). " + CC_BY }
]

// total download size in MB, for the button's caption
function totalMB() {
    var b = 0
    for (var i = 0; i < SAMPLES.length; i++) b += SAMPLES[i].bytes || 0
    return Math.round(b / 1048576)
}

if (typeof module !== "undefined") module.exports = { SAMPLES: SAMPLES, totalMB: totalMB }
