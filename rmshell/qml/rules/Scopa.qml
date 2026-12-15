import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Scopa is the Italian card game of capturing cards from the table; Escoba is its Spanish cousin. Win the deals to be first to the target score (11 in Scopa, 15 in Escoba, by default). If both sides pass the target in the same deal, the higher total wins; if they are level, another deal is played."),
        "",
        root.t("<b>Cards.</b> 40 cards in four suits: cups, coins, clubs and swords (Coppe, Denari, Bastoni, Spade; in Escoba Copas, Oros, Bastos, Espadas). Each suit has 1 to 7, then Fante, Cavallo and Re (Sota, Caballo and Rey), worth 8, 9 and 10. With French suits the suits are hearts, diamonds (the coins), clubs and spades, and the court cards are J, Q and K."),
        "",
        root.t("<b>Setup.</b> Each player gets three cards and four are laid face up on the table. When all hands are empty, three more are dealt to each player, until the stock is gone. In Scopa, if three or four of the table cards are kings (Re), the cards are dealt again. In Escoba, if the four table cards add up to 15 the dealer scores an escoba, and two escobas if they add up to 30, and takes those four cards into their pile (they count for cards, oros and sevens). The dealer changes every deal. With four players you and Bram play against Ada and Cees, and the cards you capture count for the team."),
        "",
        root.t("<b>Your turn.</b> Tap a card of your hand. In <b>Scopa</b> it captures a table card of the same rank. If the table has such a card you must take it, on its own. If it has none, you may take a set of table cards that add up to the rank, such as a 3 and a 4 for a 7. In <b>Escoba</b> you may take any set of table cards that add up to 15 together with your card, and you are never forced to capture: you may lay a card down even when it could take cards. In Scopa a card that can't capture stays on the table."),
        "",
        root.t("<b>Choosing the cards.</b> When your card has only one capture it is taken for you (you can turn that off in Options). When it has several (in Escoba always, because you may also lay the card down), the cards you may take are ringed in green and the captures are listed as buttons: tap one, or tap the table cards yourself; in Escoba Lay down puts your card on the table. Tap a table card again to unselect it. Cancel puts your card back in your hand."),
        "",
        root.t("<b>Scopa and escoba.</b> If your capture clears the table, you score a point at once. It doesn't count on the last play of the deal. When the last cards have been played, the cards still on the table go to the player who captured last."),
        "",
        root.t("<b>Scoring a deal.</b> In Scopa a side scores a point for each of these: the most cards (more than 20 of 40), the most coins (diamonds), the settebello (the 7 of coins), the primiera, and one for every scopa. The primiera adds the best card of each suit with 7 worth 21, 6 worth 18, ace 16, 5 worth 15, 4 worth 14, 3 worth 13, 2 worth 12 and any court card 10; a side that has no card of a suit cannot win the primiera (if neither side has all four suits, nobody scores it). In Escoba a side scores a point for the most cards, the most oros (coins), the 7 of oros, the most sevens (if the sevens are level, the most sixes), and one for every escoba. A tie scores nothing."),
        "",
        root.t("<b>The computer.</b> Easy often plays at random and otherwise takes the most cards. Normal values the cards it takes and avoids leaving a table that one card can clear. Hard also remembers every card that has been played and weighs what you could take in reply."),
        "",
        root.t("<b>Options.</b> Game: Scopa or Escoba. Players: you against the Tablet, or four in teams. Score to win: 11, 16 or 21 for Scopa; 15 or 21 for Escoba. Suits: regional or French. Computer level and speed. Helpers: take automatically when there is only one capture (on), play my last card for me (on), show the captures I can make (on), count points while playing (on). Game, players and score apply from the next game."),
        "",
        root.t("<b>How to play here.</b> Tap a card of your hand, then, when asked, the table cards to take. The numbers above your hand show what each side has captured so far. Hint shows a good move and says why. The game in progress is saved when you leave.")
    ].join("\n")
}
