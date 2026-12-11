import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Answer as many multiple-choice general-knowledge questions correctly as you can in a round of ten."),
        "",
        root.t("<b>Setup.</b> Choose a category (Mixed, Science, Geography, History or Culture) and where the questions come from: <b>Online</b> fetches ten fresh questions from the Open Trivia Database, <b>Offline bank</b> uses the built-in collection of original questions. If you pick Online but the tablet has no connection, the built-in bank is used instead."),
        "",
        root.t("<b>Turn.</b> Each question has four possible answers, and exactly one is right. Tap the one you think is correct. The right answer turns green; if you were wrong, your pick turns red. Then tap Next question to continue."),
        "",
        root.t("<b>Scoring / winning.</b> You get one point per correct answer, so a round is out of 10. Your <b>streak</b> counts correct answers in a row and resets on a wrong answer. Your best round, best streak and overall record are saved. There's no losing, only beating your own best."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• Pick a category and source on the first screen, then tap Start round."),
        root.t("• Tap an answer once; you can't change it afterwards."),
        root.t("• Next question moves on; Quit round abandons the current round."),
        root.t("• At the end you can play another round straight away."),
        "",
        root.t("<b>Tips.</b> Read the whole question before answering. Eliminate answers you know are wrong first. Online questions vary in difficulty, and the Offline bank is a good warm-up.")
    ].join("\n")
}
