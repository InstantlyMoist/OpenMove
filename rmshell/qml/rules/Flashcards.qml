import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Learn facts for good using spaced repetition. You see each card just before you would forget it, so you study less and remember more."),
        "",
        root.t("<b>The Leitner boxes.</b> Every card lives in one of five boxes. New cards start outside the boxes. When you get a card right it moves up one box and comes back later; when you miss it, it drops back to box 1 and returns today. The waiting time grows with the box:"),
        root.t("• Box 1: again the same day or next day"),
        root.t("• Box 2: after 2 days"),
        root.t("• Box 3: after 4 days"),
        root.t("• Box 4: after 8 days"),
        root.t("• Box 5: after 16 days"),
        root.t("A card in box 5 is well learned."),
        "",
        root.t("<b>Decks.</b> English – Dutch (about 150 everyday words), World capitals (100 countries) and My cards, which you fill yourself."),
        "",
        root.t("<b>A session.</b> Tap Study on a deck. You get the cards that are due plus up to 10 new ones. Read the front, try to answer in your head, then tap Show answer. Be honest: tap Got it if you knew it, Missed if not. Missed cards come round once more in the same session."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Study N starts a session with N cards ready. All done means nothing is due; come back tomorrow."),
        root.t("• The button with arrows flips the direction (for example Dutch to English, or capital to country)."),
        root.t("• Add makes your own cards: type the front, tap the Back box, type the answer, tap Save card, and repeat. Swap exchanges front and back. The key at the bottom right of the keyboard moves to the next box or saves."),
        root.t("• Manage lists your cards; tap Delete twice to remove one."),
        root.t("• Progress is saved automatically."),
        "",
        root.t("<b>Tips.</b> A few minutes every day beats one long session. Do not peek at the answer too early: struggling to recall is what makes the memory stick.")
    ].join("\n")
}
