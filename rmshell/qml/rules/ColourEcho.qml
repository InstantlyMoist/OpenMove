import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Remember and repeat a sequence of colours for as long as you can. Your best run is kept."),
        "",
        root.t("<b>Watch.</b> The tablet flashes a sequence of four coloured pads: red, blue, green and amber. Each step lights one pad. Watch carefully, because the sequence is not shown again once you start tapping."),
        "",
        root.t("<b>Repeat.</b> Tap the pads in exactly the same order. A correct tap lights the pad briefly. Repeat the whole sequence to finish the round."),
        "",
        root.t("<b>Next round.</b> After a complete, correct repeat, one new random colour is added to the end. The sequence grows by one every round."),
        "",
        root.t("<b>Game over.</b> Tapping the wrong pad ends the game. Your score is the number of colours in the longest sequence you repeated correctly."),
        "",
        root.t("<b>Controls.</b> Press Start to begin. Taps are ignored while the tablet is showing the sequence. The best score is saved between visits."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Do not try to memorise pad names. Think of the sequence as a rhythm or a shape on the screen, such as top-left, then bottom-right."),
        root.t("• Group the sequence into chunks of three or four and rehearse each chunk in your head before tapping."),
        root.t("• Say the colours to yourself as they flash. This helps most when the sequence gets long.")
    ].join("\n")
}
