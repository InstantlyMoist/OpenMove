import QtQuick
// Settings › Keyboard & input
Column {
    id: si
    width: 858; spacing: 24
    SetChoice { label: "KEYBOARD LAYOUT"; path: "input.layout"; dflt: "qwerty"
                options: [["qwerty", "QWERTY"], ["azerty", "AZERTY"], ["qwertz", "QWERTZ"]]
                note: "Used by every app with the on-screen keyboard." }
    SetToggle { label: "NUMBER ROW"; path: "input.numberRow"; dflt: false
                note: "Adds a row of digits above the letters, so you need not switch to 123." }
    SetChoice { label: "KEY SIZE"; path: "input.keyHeight"; dflt: "normal"
                options: [["normal", "Normal"], ["large", "Large"]]
                note: "Large keys are 12 px taller. The keyboard then covers a little more of the page." }
    SetToggle { label: "HANDWRITING"; path: "input.handwriting"; dflt: false
                note: "Adds a pen key to the keyboard: write one letter or digit at a time, recognised on the tablet. Swipe right for a space, left to delete." }
    Btn { width: 858; height: 80; size: 26; label: "Teach my handwriting"
          onClicked: root.go("app:HandwritingTrainer") }
    Text { width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(20); color: "#555"
           text: "Write each digit a few times with the pen so the tablet learns your style. Used by the pen pad and the pen games. It also learns when you correct a digit in Sudoku." }
    Rectangle { width: 858; height: 2; color: "black" }
    Caps { text: "PREVIEW"; color: "#777"; font.pixelSize: root.fs(18) }
    Rectangle { width: 858; height: 80; radius: 12; border.width: 3; border.color: "black"; color: "white"
        Text { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 820; elide: Text.ElideLeft
               text: pk.text + "|"; font.family: root.serif; font.pixelSize: root.fs(40) } }
    Keyboard { id: pk; onEnter: text = ""; onHide: text = "" }
}
