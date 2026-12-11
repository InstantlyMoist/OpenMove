import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> You and Bram (across the table) play as a team against Ada and Cees. The first team to 500 points wins."),
        "",
        root.t("<b>Bidding.</b> Each player in turn says how many tricks their own side will take (1 to 13), or <b>Nil</b> for none. Bidding starts with the player to the left of the dealer. Your team's bid is the total of your two bids."),
        "",
        root.t("<b>Nil.</b> A player who bids Nil must take no tricks at all. Success is worth +100 and failure −100. A nil player's partner still plays normally."),
        "",
        root.t("<b>Playing a trick.</b> Players must follow the suit that was led if they can. If they cannot, they may play any card. The highest card of the led suit wins, unless someone plays a spade: then the highest spade wins."),
        "",
        root.t("<b>Breaking spades.</b> Spades cannot be led until a spade has been played (spades are broken), unless a player has nothing but spades."),
        "",
        root.t("<b>Scoring.</b> If your side takes at least its bid, you score 10 points per bid trick plus 1 per extra trick. Extra tricks are called <b>bags</b>. Taking fewer tricks than bid costs 10 points for each trick bid. Every 10 bags cost 100 points, and the count goes back down by 10."),
        "",
        root.t("<b>How to play here.</b> Tap a card to play it; dimmed cards are not allowed. The top of the screen shows each team's score, bags and bid and tricks so far. Tap a card once you know what you want. After each hand tap <b>Next hand</b>. A game ends when a team reaches 500. Scores are kept between visits.")
    ].join("\n")
}
