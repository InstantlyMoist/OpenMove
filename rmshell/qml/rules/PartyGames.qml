import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Pass the tablet.</b> One tablet, a whole group. Pick a game, then tap your own name to see your secret. Keep the screen away from the others."),
        "",
        root.t("<b>Hidden roles.</b> Each player is a Crew member, a Shadow or the Seer. Talk it over and work out who the Shadows are. The Seer can peek at one card once everyone has looked."),
        "",
        root.t("<b>Find the spy.</b> Everyone but the spy sees the same place. Take turns asking questions that show you know the place, without giving it away. The spy tries to work out where they are."),
        "",
        root.t("<b>Word grid.</b> Two teams, Red and Blue, take turns guessing from 25 words. The clue givers look at the key first. Touching your own colour keeps your turn. Touching a grey word or the other team's colour passes the turn. The black shadow word loses the game for the team that touches it."),
        "",
        root.t("<b>Truth or dare.</b> Pick truth or dare for the player on the left, and do the prompt. Prompts do not repeat until they have all been used.")
    ].join("\n")
}
