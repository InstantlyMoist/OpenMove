import QtQuick
Item {
    property string text: [
        root.t("<b>Goal.</b> Play all your tiles before the others do. Rounds are scored until someone reaches the target score."),
        "",
        root.t("<b>The tiles.</b> A double-six set has 28 tiles (0-0 to 6-6). Every player gets 7; the rest form the boneyard. The double-nine set (55 tiles) is used with 3 or 4 players: 12 tiles each with 3 players, 10 with 4."),
        "",
        root.t("<b>Opening.</b> In the first round the holder of the highest double plays it (if nobody has a double, the heaviest tile starts). In later rounds the winner of the previous round starts with any tile."),
        "",
        root.t("<b>A turn.</b> Play a tile with a number that matches one open end of the line. Tiles with the same number on both halves (doubles) are shown upright. If you cannot play, you pass (Block), or you draw from the boneyard until you can play (Draw and All Fives); when the boneyard is empty you pass."),
        "",
        root.t("<b>Ending a round.</b> A round ends when a player has no tiles left, or when it is blocked: nobody can play and every player passed in a row. A blocked round goes to the player with the fewest pips left; a tie scores nothing."),
        "",
        root.t("<b>Scoring.</b> The winner scores the pips left in the other hands, minus their own pips (none when they went out)."),
        "",
        root.t("<b>Variants.</b>"),
        root.t("• Block: no drawing. If you cannot play you must pass."),
        root.t("• Draw: you must draw from the boneyard until you can play."),
        root.t("• All Fives (Muggins): draws like Draw. After each tile, if the open ends add up to a multiple of 5, you score that sum. A double at an end counts both halves. At the end of a round the winner's points are rounded to the nearest 5. The first double played is the spinner: once tiles lie on both of its sides, tiles can also go on its top and bottom, giving four open ends. An arm counts for the score only once a tile lies on it."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Tap a tile in your hand. If it fits only one end it is played at once; otherwise blue boxes appear at the ends it fits. Tap one to play there. Tiles that fit nowhere are grey."),
        root.t("• The line is shown in rows from the left end to the right end. The spinner's arms are upright tiles above and below it."),
        root.t("• The boxes above show each player's tiles and score; a thick border marks whose turn it is."),
        root.t("• Hint shows a good tile and end. In All Fives the blue boxes show how many points each end would score."),
        root.t("• Options: pick the variant, number of players (you and 1 to 3 computers), tile set, target score, the computer's level and speed, and switch on automatic play of the only tile that fits, automatic drawing and automatic passing."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Get rid of heavy tiles and doubles early: they cost the most when you are stuck."),
        root.t("• Keep a mix of numbers in your hand so you can always play."),
        root.t("• Watch which numbers the others pass on, and close the line on a number they lack.")
    ].join("\n")
}
