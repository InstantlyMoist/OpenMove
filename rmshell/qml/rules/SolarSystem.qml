import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> An offline guide to the Sun, the eight planets, the five recognised dwarf planets and the major moons."),
        "",
        root.t("<b>Orbit map.</b> The rings show each planet's average distance from the Sun on a log scale, so the inner planets are not crowded. Tap a planet dot to open its details. The blue ring is Earth."),
        "",
        root.t("<b>Sun and planets, Dwarfs, Moons.</b> Browse each group eight at a time with ‹ Prev and Next ›. A detail page gives the distance, diameter (and how many Earths fit across it), orbit length, moon count, temperature and a fact. The bar at the bottom compares size on a log scale."),
        "",
        root.t("<b>Size comparison.</b> Bars show diameters of the Sun, planets and the Moon, on a log scale."),
        "",
        root.t("<b>Quiz.</b> Ten questions: which planet is in a given position from the Sun, which body a moon orbits, and which of four bodies is the widest. Tap an answer, then Next. Your best score is saved."),
        "",
        root.t("<b>Tips.</b> Remember the order with a mnemonic: My Very Educated Mother Just Served Us Nachos. Earth is the largest rocky planet, and Jupiter is the largest planet of all.")
    ].join("\n")
}
