import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Be the first to get rid of all your cards. Three players: you, Ada and Bram."),
        "",
        root.t("<b>Setup.</b> Each player gets 7 cards. One card is turned up to start the discard pile (never an 8). The rest form the draw pile."),
        "",
        root.t("<b>Turn.</b> Play one card from your hand onto the discard pile if it matches the top card's <b>suit</b> or <b>rank</b>. For example on the 7 of Hearts you may play any heart or any 7."),
        "",
        root.t("<b>Eights are wild.</b> An 8 can be played on anything. When you play one you choose the suit that must be matched next."),
        "",
        root.t("<b>Drawing.</b> If you have no playable card you must draw cards from the draw pile until you get one you can play. If the draw pile runs out the discard pile (except the top card) is reshuffled. If there is truly nothing left to draw, you pass."),
        "",
        root.t("<b>Winning.</b> The first player to empty their hand wins the round. Here wins are just counted (shown at the top)."),
        "",
        root.t("<b>How to play here.</b> Your hand is at the bottom; playable cards are bright and others dimmed. Tap a playable card to play it. If it is an 8, four suit buttons appear: tap the suit you want. If you cannot play, tap the draw pile (it says TAP TO DRAW) once for each card you need. The big symbol on the table shows the suit currently in force. The top of the screen shows wins for You, Ada and Bram. Tap \"Deal again\" to play another round. There are no skip/draw-two cards, only 8s are special."),
        "",
        root.t("<b>Tips.</b> Keep a spare 8 for emergencies. Change the suit to the one you hold most of. Dump your high duplicates early.")
    ].join("\n")
}
