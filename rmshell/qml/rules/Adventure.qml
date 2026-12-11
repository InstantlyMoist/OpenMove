import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> You are an apprentice lamplighter in Brasswick, a clockwork city. The Moon Lantern has been stolen. Climb down through ten levels of tunnels, find it, and bring it home alive."),
        "",
        root.t("<b>How it works.</b> A text adventure with a twist: the offline AI only tells the story, while the real rules are kept by the app. Each turn the AI describes the scene in a short paragraph and offers three numbered choices. Whatever you choose, the app rolls what actually happens, and the AI narrates exactly that."),
        "",
        root.t("<b>Health.</b> You start with 10 health (the green blocks). Some turns something hurts you for 1 to 3 damage. At 0 health you collapse and the adventure is over."),
        "",
        root.t("<b>Depth.</b> Every turn takes you one level deeper (the blue blocks). On reaching level 10 you find the Moon Lantern and win."),
        "",
        root.t("<b>Pack.</b> Some turns you find an item. You can carry six."),
        root.t("• <b>Healing herb</b>: tap it to restore 4 health."),
        root.t("• <b>Brass compass</b>: tap it to skip one level deeper at once."),
        root.t("• <b>Lucky charm</b>: works by itself. It absorbs the next hit and then breaks."),
        root.t("• <b>Silver key</b> and <b>Oil flask</b>: keepsakes that only add colour to the story."),
        "",
        root.t("<b>How to play here.</b> Tap a numbered choice. The AI takes a while to write, so wait for the choices to appear. <b>Stop</b> cancels a slow turn and gives you default choices. <b>New adventure</b> starts again, <b>Quit to title</b> leaves and lets you Continue later. Your progress is saved."),
        "",
        root.t("<b>Tips.</b> Use a herb before you are in real danger, not after, and keep a charm in reserve. The AI sometimes garbles its choices; the app then supplies simple ones, which work just as well.")
    ].join("\n")
}
