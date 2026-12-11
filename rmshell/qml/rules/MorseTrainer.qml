import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Learn the International Morse code and recognise letters and digits quickly by their dot and dash patterns."),
        "",
        root.t("<b>Modes.</b> Encode turns typed text into Morse. Decode builds a Morse sequence with the dot, dash, letter gap and word gap buttons and shows the text. Signal blinks your message on the front light. Train is the quiz."),
        "",
        root.t("<b>Quiz.</b> A pattern appears. Tap the letter it stands for from four choices. A correct answer adds to your streak; a wrong answer resets it. Your best streak is saved. Choose Letters A–Z or Digits 0–9."),
        "",
        root.t("<b>Patterns.</b> A dot is short and a dash is three times as long. Letters are separated by a short pause and words by a longer one."),
        "",
        root.t("<b>Signal.</b> Type a short message, then tap Send. The front light flashes: a dot is a short flash and a dash a long one. Stop ends it early. The light returns to its previous level afterwards."),
        "",
        root.t("<b>Tips.</b> Learn the groups: E T I A N M first, then the rest. Say each pattern out loud as di-dah.")
    ].join("\n")
}
