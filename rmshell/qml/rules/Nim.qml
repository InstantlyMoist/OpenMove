import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> In normal play, take the last object and win. In Misère play, make the other player take the last object."),
        "",
        root.t("<b>Setup.</b> The objects are arranged in heaps, here shown as rows of stones. The game starts with 3 or 4 heaps of different sizes. Who starts is decided at random."),
        "",
        root.t("<b>Your move.</b> Choose one heap and remove one or more objects from it. You may take any number from one heap, but you must take at least one, and you may not take from two heaps at once."),
        "",
        root.t("<b>Ending.</b> Normal play: whoever takes the last object wins. Misère play: whoever takes the last object loses, so you want the other player to be forced to take it."),
        "",
        root.t("<b>Controls.</b> Tap a stone to mark it and every stone to its right in that heap, shown in red. Tap the same stone again, or press the red Take button, to remove them. Normal and Misère switch the game type and start a new game. Level cycles Easy, Medium and Hard; Hard plays perfectly. Hint shows a winning move if one exists."),
        "",
        root.t("<b>Why it works.</b> In normal play, write each heap size in binary and combine them with exclusive-or (the nim-sum). If the nim-sum is zero, the player to move is losing against perfect play. Your aim is to leave a nim-sum of zero every turn. In Misère play, the strategy is the same until every heap has one object or less; then the aim flips and you leave an odd number of single-object heaps for the opponent."),
        "",
        root.t("<b>Tips.</b> Count the heaps with a nim-sum in mind before you move. Keep the position balanced, and when you are losing, prefer moves that keep the game complicated for the tablet on Medium and Easy.")
    ].join("\n")
}
