import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> You and Bram (across the table) play against Ada and Cees. The first team to 10 points wins."),
        "",
        root.t("<b>Cards.</b> Only 24 cards are used: nine, ten, jack, queen, king and ace of each suit. Ace is high."),
        "",
        root.t("<b>Deal.</b> Each player gets five cards. The next card is turned up. The dealer changes every hand."),
        "",
        root.t("<b>Round 1: order it up.</b> Starting left of the dealer, each player may order up the turned card, which makes its suit trump. The dealer then takes the card into their hand and throws one card away. Or a player passes."),
        "",
        root.t("<b>Round 2: name a suit.</b> If everyone passed, each player in turn may name any other suit as trump, or pass. The dealer must name a suit if everyone else passes."),
        "",
        root.t("<b>Bowers.</b> Trump is the highest suit. The <b>right bower</b> is the jack of trump, the highest card. The <b>left bower</b> is the other jack of the same colour (spades and clubs, or hearts and diamonds); it counts as trump. Then come the ace, king, queen, ten and nine of trump."),
        "",
        root.t("<b>Going alone.</b> The maker may go alone: their partner sits out and the rest of the hand is played by three players."),
        "",
        root.t("<b>Playing.</b> You must follow the suit that was led if you can (the left bower counts as trump). Otherwise you may play any card. The highest card wins: a trump beats any other card, and the highest card of the led suit wins if no trump was played. The winner leads next."),
        "",
        root.t("<b>Scoring.</b> The makers' team needs at least 3 of the 5 tricks. 3 or 4 tricks score 1 point; all 5 tricks score 2 points, or 4 if the maker went alone. If the makers take fewer than 3 tricks, that is a <b>euchre</b>: the other team scores 2 points."),
        "",
        root.t("<b>How to play here.</b> The buttons at the bottom show your choices. Tap a card to play it, or to throw it away when you are the dealer. Dimmed cards are not allowed. The scores are kept between visits.")
    ].join("\n")
}
