import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Be the last player still holding dice. Each player starts with five hidden dice; you play against three bots: Rook, Mira and Dax."),
        "",
        root.t("<b>Bidding.</b> The first bid is made by you or the bot who starts. A bid claims there are <i>at least</i> a certain number of dice showing a face, counting every player's dice on the table. For example: 4 fours means at least four dice showing a 4 across all players."),
        "",
        root.t("<b>Raising.</b> Each new bid must be higher than the last: either a larger quantity, or the same quantity with a higher face. Ones are not wild here."),
        "",
        root.t("<b>Challenge.</b> Instead of raising, the next player may call <b>Liar!</b> on the last bid. All dice are revealed and counted."),
        root.t("• If the real count meets the bid, the bid was true and the challenger loses one die."),
        root.t("• If it falls short, the bidder was bluffing and loses one die."),
        "",
        root.t("A player who loses their last die is out. The loser of a challenge starts the next round."),
        "",
        root.t("<b>Your controls.</b> Tap a face, use + and − for the quantity, then Bid. The builder starts on the smallest legal bid. Liar! appears once a bid is on the table. Your own dice are shown at the bottom; the bid face is outlined when revealed."),
        "",
        root.t("<b>Tips.</b> Every face shows up about one time in six, so across the whole table you can expect roughly (total dice ÷ 6) of any face. Count your own dice first: a bid that your own dice already support, plus that expected share from the others, is strong. Bluffing is part of the game, but a huge bid with no support of your own is usually worth challenging.")
    ].join("\n")
}
