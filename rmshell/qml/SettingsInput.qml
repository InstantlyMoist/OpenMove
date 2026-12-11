import QtQuick
// Settings › Keyboard & input
Column {
    id: si
    width: 858; spacing: 24
    SetChoice { label: root.t("KEYBOARD LAYOUT"); path: "input.layout"; dflt: "qwerty"
                options: [["qwerty", "QWERTY"], ["azerty", "AZERTY"], ["qwertz", "QWERTZ"]]
                note: root.t("Used by every app with the on-screen keyboard.") }
    SetToggle { label: root.t("NUMBER ROW"); path: "input.numberRow"; dflt: false
                note: root.t("Adds a row of digits above the letters, so you need not switch to 123.") }
    SetChoice { label: root.t("KEY SIZE"); path: "input.keyHeight"; dflt: "normal"
                options: [["normal", root.t("Normal")], ["large", root.t("Large")]]
                note: root.t("Large keys are 12 px taller. The keyboard then covers a little more of the page.") }
    SetToggle { label: root.t("HANDWRITING"); path: "input.handwriting"; dflt: false
                note: root.t("Adds a pen key to the keyboard: write one letter or digit at a time, recognised on the tablet. Swipe right for a space, left to delete.") }
    Btn { width: 858; height: 80; size: 26; label: root.t("Teach my handwriting")
          onClicked: root.go("app:HandwritingTrainer") }
    Text { width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(20); color: "#555"
           text: root.t("Write each digit a few times with the pen so the tablet learns your style. Used by the pen pad and the pen games. It also learns when you correct a digit in Sudoku.") }
    Rectangle { width: 858; height: 2; color: "black" }
    Caps { text: root.t("PREVIEW"); color: "#777"; font.pixelSize: root.fs(18) }
    Rectangle { width: 858; height: 80; radius: 12; border.width: 3; border.color: "black"; color: "white"
        Text { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 820; elide: Text.ElideLeft
               text: pk.text + "|"; font.family: root.serif; font.pixelSize: root.fs(40) } }
    Keyboard { id: pk; onEnter: text = ""; onHide: text = "" }
}
