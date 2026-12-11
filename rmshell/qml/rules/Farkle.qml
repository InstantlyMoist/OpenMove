import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Be the first to bank 10,000 points."),
        "",
        root.t("<b>Your turn.</b> Roll all six dice. After every roll you must set aside at least one scoring die. Then either roll the remaining dice again to build up points, or <b>bank</b> your turn total onto your score."),
        "",
        root.t("<b>Farkle.</b> If a roll contains no scoring dice at all, you lose everything you built up this turn and play passes."),
        "",
        root.t("<b>Hot dice.</b> If all six dice have scored, you may roll all six again and keep adding to the same turn."),
        "",
        root.t("<b>Scoring</b> (only dice from a single roll combine):"),
        root.t("• Single 1 = 100, single 5 = 50"),
        root.t("• Three of a kind = 100 × the number (three 1s = 1,000)"),
        root.t("• Each extra die of that kind doubles it: four 2s = 400, five 2s = 800"),
        root.t("• Straight 1–2–3–4–5–6 = 1,500"),
        root.t("• Three pairs = 750"),
        "",
        root.t("<b>Tactics.</b> With only one or two dice left, the chance of a farkle is high — banking 300+ is often wise. Behind by a lot? Push your luck.")
    ].join("\n")
}
