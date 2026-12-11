import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A pocket atlas of all 195 countries: the 193 UN member states plus Vatican City and Palestine."),
        "",
        root.t("<b>Browse A–Z.</b> Pick a letter, then tap a country to open its details."),
        "",
        root.t("<b>Browse by continent.</b> Pick one of the six regions. The number shows how many countries it holds."),
        "",
        root.t("<b>Details.</b> Each country lists its capital, continent, population (approximate), area, languages, currency and calling code. Use ‹ Prev and Next › to move through the current list."),
        "",
        root.t("<b>Quiz.</b> Ten random questions mix four kinds: capital of a country, country from its capital, the country that uses a calling code, and the continent. Tap an answer; the correct one turns green. Press Next to continue. Your best score is saved."),
        "",
        root.t("<b>Tips.</b> Learn the continents first, then the capitals that are easy to mix up (Canberra, not Sydney; Ottawa, not Toronto; Abuja, not Lagos)."),
        "",
        root.t("<b>Note.</b> Populations are rounded estimates and change every year. Some countries split their capital between branches of government (Bolivia, South Africa); the app shows one of them.")
    ].join("\n")
}
