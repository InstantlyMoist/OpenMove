import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> Draw with people on other reMarkable tablets on the same Wi-Fi. One tablet hosts a table, the others join it from Join a game."),
        "",
        root.t("<b>Host.</b> Tap Host a game, pick a game, and tap Start once everyone has joined."),
        "",
        root.t("<b>Join.</b> Tap Join a game and tap a table in the list. Wait until the host starts."),
        "",
        root.t("<b>Shared whiteboard.</b> Everyone draws on one page. Undo and Clear mine only remove your own strokes."),
        "",
        root.t("<b>Guess the doodle.</b> Each player draws a secret word in turn. The others tap Type a guess. Faster correct guesses score more, and the drawer earns points for each correct guess. A round lasts one minute."),
        "",
        root.t("<b>Telephone drawing.</b> Write a sentence. The next tablet draws it, the next writes what the drawing shows, and so on. At the end, read each chain one entry at a time."),
        "",
        root.t("<b>Handwritten notes.</b> Write a short note with the pen, choose who gets it, and tap Send note. Notes you receive wait in your inbox."),
        "",
        root.t("<b>Tips.</b> Everyone needs this app. The host can leave at any time, which closes the table for everyone.")
    ].join("\n")
}
