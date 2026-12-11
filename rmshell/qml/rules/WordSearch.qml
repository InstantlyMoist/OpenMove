import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Find all the hidden words in a grid of letters."),
        "",
        root.t("<b>Setup.</b> A 12×12 grid contains 12 words on a theme (Animals, Fruit, Space, Kitchen, Weather, Music, Sports or Holland). The word list is shown below the grid. The remaining squares are filled with random letters."),
        "",
        root.t("<b>Turn.</b> Words run in a straight line: across, down or diagonally. The first few words only run forwards (left to right, top to bottom, or diagonally down or up to the right), but others may run backwards or diagonally in any direction. Scan for the first letter, then check the neighbours for the second."),
        "",
        root.t("<b>Scoring / winning.</b> No points. You win when every word is found."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap the first letter of a word (the square turns orange) and then tap its last letter. If the line between them is one of the hidden words, it gets coloured and the word is struck off the list."),
        root.t("• If the two taps do not form a hidden word, the line flashes grey briefly. If they are not in a straight line at all, the selection is just dropped."),
        root.t("• Header shows the theme and words found out of the total."),
        root.t("• <i>Theme</i> switches to the next theme and starts a new puzzle; <i>New puzzle</i> makes another puzzle in the current theme."),
        "",
        root.t("<b>Tips.</b> Look for unusual letters such as Q, Z, X, J and K, which start or end few words. Read the list for long words and find those first. Check backwards and diagonal directions.")
    ].join("\n")
}
