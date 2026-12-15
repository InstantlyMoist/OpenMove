import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Two games.</b> Whist is the classic game for four players in two teams. Oh Hell (nomination whist) is for three to five players, each for themselves. Choose one in Options; it starts with the next game."),
        "",
        root.t("<b>Whist: goal.</b> You and Bram (across the table) play Ada and Cees. The first side to reach 5 points wins (short whist), or 10 points (long whist)."),
        "",
        root.t("<b>Whist: the deal.</b> The whole deck is dealt, thirteen cards each, and the dealer's last card is turned up: its suit is trump. The dealer changes every hand. The player left of the dealer leads the first trick."),
        "",
        root.t("<b>A trick.</b> Follow the suit that was led if you can; if you can't, play any card. The highest trump wins the trick, otherwise the highest card of the suit led (ace high). The winner leads next. Tap a card to play it."),
        "",
        root.t("<b>Whist: scoring.</b> After the thirteen tricks a side scores one point for every trick it took over six. If you took eight tricks you score 2, and the other side scores nothing. The score sheet shows every hand."),
        "",
        root.t("<b>Honours.</b> When this option is on, the four top trumps (A K Q J) count too: a side that was dealt all four scores 4, a side that was dealt three scores 2, two each score nothing. The tricks are counted first; if they already win the game, honours are not counted. A side that is one point short of winning when the hand starts cannot score honours."),
        "",
        root.t("<b>Oh Hell: the rounds.</b> The first round deals 7 cards each (10 in Options), then 6, 5 and so on down to 1 card. Then it goes back up to the biggest hand, or stops at 1 card if you choose Down only. The dealer changes every round and the player left of the dealer leads the first trick."),
        "",
        root.t("<b>Oh Hell: trump.</b> After the deal the top card of the rest of the deck is turned up: its suit is trump for that round. With <b>No trump in the last round</b> on, no card is turned in the last round. Tricks are played as above."),
        "",
        root.t("<b>Oh Hell: bidding.</b> Before play, starting left of the dealer and ending with the dealer, everyone says how many tricks they will take, from none to the whole hand. The hook rule (on by default): the dealer may not make the bids add up to the number of tricks in the hand, so somebody always misses."),
        "",
        root.t("<b>Oh Hell: scoring.</b> A player who takes exactly the bid scores 10 plus the bid. Everyone else scores nothing, or with <b>Minus the miss</b> loses one point for each trick they were over or under. After the last round the highest total wins; equal totals tie."),
        "",
        root.t("<b>Computer players.</b> Easy plays carelessly and bids roughly. Normal bids by the strength of its hand and follows sensible rules of thumb. Hard counts the cards that have been played, remembers who showed they have no cards left in a suit, and tries each of its cards on many random deals of the hidden cards. In whist the computer works with its partner; in Oh Hell it tries to make its own bid, winning tricks it needs and ducking the others."),
        "",
        root.t("<b>Options.</b> Game: whist or Oh Hell. Whist: short (5) or long (10) whist, honours. Oh Hell: 3, 4 or 5 players, biggest hand 7 or 10 cards, rounds down and up or down only, the hook rule, no trump in the last round, scoring. The rules apply from the next game. Defaults: whist, game to 5, honours off; Oh Hell with 4 players, 7 cards, down and up, hook rule on, no trump in the last round off, exact scoring. Always: computer level (Normal) and speed (short pause), play a single legal card for you, sort your hand with trump first, show the last trick, dim the cards you can't play."),
        "",
        root.t("<b>Buttons.</b> Hint suggests a bid or a card and says why. Score shows the score sheet. The game in progress is saved when you leave.")
    ].join("\n")
}
