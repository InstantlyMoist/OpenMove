import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Play a game with other tablets on the same Wi-Fi."),
        "",
        root.t("<b>Start.</b> One tablet taps <i>Host a table</i> and waits. The others tap <i>Join a table nearby</i> and pick it. If the list is empty, tap <i>Join by address</i> and type the address the host shows."),
        "",
        root.t("<b>Play.</b> When everyone is in the lobby, the host taps <i>Start the game</i>. Each tablet only shows what its player may see."),
        "",
        root.t("<b>Leaving.</b> If a player leaves, the game goes on without them (or ends, if it can't). The host can end the table with ‹ Leave.")
    ].join("\n")
}
