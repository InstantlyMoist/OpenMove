import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Durak is the Russian card game where there is no winner, only a loser: the <i>durak</i> (the fool) is the last player still holding cards. Get rid of all your cards."),
        "",
        root.t("<b>Cards.</b> A 36-card deck, 6 up to the ace (ace is high). Everybody gets 6 cards. The bottom card of the stock is turned face up: its suit is the <b>trump</b> suit. It stays under the stock and is drawn last. Trump cards are marked with an amber stripe."),
        "",
        root.t("<b>Who starts.</b> The player holding the lowest trump attacks first. After that the attacker is the player who just defended, or, if the defender took the cards, the next player after the defender."),
        "",
        root.t("<b>Beating a card.</b> The defender beats an attack card with a higher card of the same suit, or with any trump. A trump can only be beaten by a higher trump."),
        "",
        root.t("<b>A round.</b> The attacker leads one card and the player on their left defends. After each card is beaten the attacker and every other player may add cards whose rank is already on the table, on either an attack card or a beating card. At most 6 attack cards are played in a round, and never more unbeaten cards than the defender holds in hand."),
        "",
        root.t("<b>The defender.</b> If you beat every card, the cards are out of the game and you attack next. If you cannot or will not beat a card you <b>take</b> all the cards on the table; the attackers may first add more matching cards (up to the same limits). The defender then misses the next attack."),
        "",
        root.t("<b>After a round.</b> Everybody draws up to 6 cards from the stock: first the attacker, then the other attackers, the defender last. When the stock is gone, a player who has no cards left is out and is safe. The last player with cards is the durak. If the last cards go together, nobody is the durak: a draw."),
        "",
        root.t("<b>Perevodnoy (passing on).</b> In this variant the defender may, before beating any card, play a card of the same rank as the attack cards and pass the attack to the next player, who then has to defend against all the cards. The next player needs at least as many cards in hand as there are attack cards. The one who passed it on is now an attacker."),
        "",
        root.t("<b>Playing here.</b> The computer players are the boxes at the top; a thick frame shows whose move it is. To attack or add, tap a card. To defend, tap the card you want to beat with; if it can beat only one attack card it is played at once, otherwise tap the attack card it should beat (the possible ones get a green frame). Press <b>Take the cards</b> to give up, <b>Pass it on</b> to pass on the attack with the selected card, and <b>Done</b> when you do not want to add any more cards."),
        "",
        root.t("<b>Options.</b>"),
        root.t("• <i>Computer players</i> (1–3) and the <i>variant</i> (throw-in or perevodnoy) apply from the next game."),
        root.t("• <i>Computer level</i>: Easy plays almost at random. Normal beats with the cheapest card and keeps its trumps. Hard also remembers the cards it has seen, guesses the hidden hands and tries out its moves on them before it chooses."),
        root.t("• <i>Computer speed</i>: Instant, or a short or long pause so you can follow each move."),
        root.t("• <i>Sort my hand</i>: by suit and rank, with the trumps last. When it is off, new cards go at the end."),
        root.t("• <i>End my attack when I have nothing to add</i>: skips the Done press when none of your cards fits."),
        root.t("• <i>Take the cards when I can't beat them</i> (off by default): takes automatically when none of your cards can beat or pass on the attack."),
        root.t("• <i>Highlight the cards I can play</i>: a green frame around the cards you may use."),
        "",
        root.t("<b>Hint.</b> The Hint button suggests a move and says why. The game in progress and your record (games won, lost and drawn) are saved."),
        "",
        root.t("<b>Tips.</b> Beat with your cheapest card and save trumps for the end. Lead low cards and cards whose rank you hold in pairs, so you can add them later. Taking a few small cards is often better than spending a high trump.")
    ].join("\n")
}
