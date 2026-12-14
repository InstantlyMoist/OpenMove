import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> You and Bram (across the table) are <b>wij</b> (we); Ada and Cees are <b>zij</b> (they). Play a set number of deals (16 or 8). The team with the most points at the end wins."),
        "",
        root.t("<b>Cards.</b> 32 cards: seven to ace of each suit. Each player gets eight. The dealer changes every deal and the player left of the dealer leads the first trick."),
        "",
        root.t("<b>Trump.</b> One suit is trump. The team of the player who chooses the trump is the <b>playing team</b>. In the trump suit the order is jack (20 points), nine (14), ace (11), ten (10), king (4), queen (3), eight, seven. In other suits: ace (11), ten (10), king (4), queen (3), jack (2), nine, eight, seven. The last trick is worth 10. In all there are 162 points."),
        "",
        root.t("<b>Choosing the trump.</b> The card turned up is the dealer's last card. With <b>Verplicht</b> (compulsory) the player left of the dealer must choose the trump: any suit. With <b>Vrij</b> (free) each player in turn may play the suit of the turned card, or pass. If all four pass, the first player must choose any suit."),
        "",
        root.t("<b>A trick.</b> Follow the suit that was led. If you can't, you must play a trump. If a trump is already on the table (or was led), you must play a higher trump when you can. You are never forced to play a lower trump when you could play another suit. The highest trump wins, else the highest card of the led suit. The winner leads next."),
        "",
        root.t("<b>Rotterdam and Amsterdam.</b> In Rotterdam you must always trump and overtrump, even when your partner is winning. In Amsterdam, when you can't follow suit you need not trump or overtrump while your partner is winning the trick (and you may not undertrump his trump unless you have nothing else). When trump is led you must always go higher if you can, even over your partner. Rules are fixed for a deal."),
        "",
        root.t("<b>Roem.</b> Extra points for the team that wins a trick holding certain cards. Three cards in sequence of one suit (A K Q J 10 9 8 7): 20. Four in sequence: 50. King and queen of trump (<b>stuk</b>): 20, also on top of a sequence. Four of a kind (10, J, Q, K or A): 100; four jacks: 200. Roem is counted per trick. With automatic counting it is added for you; otherwise tap Claim roem after you win a trick, or it is lost."),
        "",
        root.t("<b>Scoring a deal.</b> Each team adds its card points and roem. The playing team must score more than the other team. If it doesn't, it is <b>nat</b> (wet): it scores nothing and the other team gets all the points and roem. If a team wins all eight tricks, that is a <b>pit</b> and it gets 100 extra."),
        "",
        root.t("<b>The score sheet.</b> The Score button shows every deal: the trump, who played, the score of wij and zij, and the card points and roem. The game ends after the last deal."),
        "",
        root.t("<b>Options.</b> Rules: Rotterdam or Amsterdam. Choosing the trump: Verplicht or Vrij. Game length: 16 or 8 deals. Computer level: easy, normal or hard (hard thinks a little longer). Computer speed: instant, short pause or slow. Helpers: play a single legal card for you, sort your hand with trump first, count roem automatically, show the last trick, dim the cards you can't play."),
        "",
        root.t("<b>How to play here.</b> Tap a card to play it. Buttons at the bottom let you choose the trump, claim roem and start the next deal. Hint shows a good move. The game in progress is saved when you leave.")
    ].join("\n")
}
