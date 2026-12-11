import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Find all the matching pairs of cards using as few moves as you can."),
        "",
        root.t("<b>Setup.</b> Twenty cards lie face down in a 4×5 grid. They hide 10 pairs of letters (A B C D E F G H J K), shuffled."),
        "",
        root.t("<b>Turn.</b> Flip one card, then a second. If the letters match, the pair stays face up. If not, both are turned back down after a moment, and you must remember what and where they were. Then flip another two."),
        "",
        root.t("<b>Scoring / winning.</b> You win when all pairs are found. Each attempt of two cards is one move; fewer moves is better. The minimum is 10."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap a face-down card to flip it, then tap a second one. A matched pair turns green and stays up."),
        root.t("• After a mismatch the two cards stay visible for about one second; taps during that time are ignored. Cards already face up cannot be tapped."),
        root.t("• The header counts your moves. <i>New game</i> reshuffles at any time; after winning, the button says <i>Play again</i>."),
        "",
        root.t("<b>Tips.</b> Early on, flip fresh cards rather than guessing at known ones, since every revealed card is information. Remember cards by position (row and column), not by letter alone. Move through the grid in a systematic order.")
    ].join("\n")
}
