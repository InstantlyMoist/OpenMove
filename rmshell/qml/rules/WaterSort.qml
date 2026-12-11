import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Sort the coloured layers so that every tube holds a single colour, or stays empty."),
        "",
        root.t("<b>The tubes.</b> Each tube holds four layers. The bottom layer is the first one in; the top layer is the one you can reach. Every colour has exactly four layers spread over the tubes, and there are always two spare tubes that start empty."),
        "",
        root.t("<b>Pouring.</b> Tap a tube to lift its top colour (it rises on screen), then tap another tube to pour. A pour moves the whole run of matching layers from the top of the first tube, as far as the second tube has room."),
        "",
        root.t("<b>Legal pours.</b> You may pour onto a tube whose top layer is the same colour, or into an empty tube. You cannot pour onto a different colour, into a full tube, or pour a tube of one colour into an empty tube (it would change nothing)."),
        "",
        root.t("<b>Winning.</b> When every tube is either empty or full of one colour, the level is sorted. Moves are counted and your fewest moves for each level is kept."),
        "",
        root.t("<b>Buttons.</b> Undo steps back one move. Restart returns to the level's starting layout. Hint shows the next pour of a known solution (the glowing tubes, from and to). Level changes difficulty: Easy has three colours, Medium four, Hard five. New shuffle deals a fresh layout."),
        "",
        root.t("<b>Tips.</b> Look for a colour that is already on top of an empty tube and free up the layers beneath it. Keep one tube empty for as long as you can; it is the most useful space on the board. Avoid burying the last layer of a colour under something you will have to move again.")
    ].join("\n")
}
