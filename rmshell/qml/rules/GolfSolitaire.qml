import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Clear all 35 cards from the seven columns by moving them onto a single waste pile. The fewer cards left at the end of a hole, the better, like golf: lowest score wins."),
        "",
        root.t("<b>Setup.</b> A standard 52-card deck. Seven columns of five cards are dealt face up (35 cards). One card is turned over to start the waste pile. The remaining 16 cards form the stock."),
        "",
        root.t("<b>Turn.</b> Only the <b>bottom card</b> of each column is available. You may move an available card onto the waste pile if it is exactly <b>one rank higher or lower</b> than the top waste card, regardless of suit. Moves can chain into runs: for example on a 7 you can play 8, 9, 10, or 6, 5, or even 8, 7, 8, 9."),
        root.t("Ranks go A-2-3-...-10-J-Q-K. The sequence does <b>not</b> wrap: only a 2 goes on an ace, only a Q goes on a king, and nothing goes on a king except a queen, nothing below an ace."),
        root.t("If no card fits, turn over the top card of the stock onto the waste pile. It becomes the new card to match."),
        "",
        root.t("<b>End of a hole.</b> The hole ends when all columns are empty, or when the stock is empty and no column card fits the waste card."),
        "",
        root.t("<b>Scoring.</b> Your score for a hole is the number of cards still in the columns (0 is perfect). A round is nine holes; your round total is the sum. A lower round total is better."),
        "",
        root.t("<b>How to play here.</b> Tap the bottom card of a column to play it (a green outline shows which cards fit right now). Tap the face-down stock to draw. <b>Undo</b> takes back your last move or draw while the hole is still going. When a hole ends, tap <b>Next hole</b>; after nine holes the round total is compared with your best round, which is saved. <b>New round</b> abandons the current round and starts again."),
        "",
        root.t("<b>Tips.</b> Before you play, look for the longest run. Often you can choose between two cards: prefer the one that frees up a column with cards hidden behind it. Stock cards are precious, so use every column play you can before drawing. Ranks like 2 and Q are often dead ends since only one rank fits next to an ace or king.")
    ].join("\n")
}
