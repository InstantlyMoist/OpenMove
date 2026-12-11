import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> 100 famous inventions, from paper and the printing press to the World Wide Web, each with its inventor, year and a short story."),
        "",
        root.t("<b>Browse.</b> The list runs oldest first, six inventions per page. Tap the Category button to cycle through Home, Transport, Communication, Health, Science, Food, Entertainment and Computing, or All. Use ‹ Prev and Next › to turn the pages."),
        "",
        root.t("<b>Details.</b> Tap an invention to read who made it, when, and how it came about. Use ‹ Prev and Next › to move through the current list, or List to go back."),
        "",
        root.t("<b>Quiz.</b> Ten questions alternate between who invented something and what year it appeared. Tap an answer; the correct one turns green. Press Next to continue. Your best score is saved."),
        "",
        root.t("<b>Note.</b> Many inventions were developed by several people over many years. Here the most commonly credited inventor or the key developer is shown, and the story says where credit is shared."),
        "",
        root.t("<b>Tip.</b> Years are the date of the key patent, demonstration or first use, so a few may differ from other sources.")
    ].join("\n")
}
