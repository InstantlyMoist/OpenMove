import QtQuick
Item {
    id: dc
    property int mode: 0                  // 0 dice, 1 coin, 2 number, 3 yes/no
    property int count: 2
    property var dice: [3, 5]
    property string result: ""
    property int rolls: 0
    readonly property var modes: ["Dice", "Coin", "1–100", "Yes / No"]   // t: "Dice"  // t: "Coin"  // t: "Yes / No"
    function roll() {
        rolls++
        if (mode === 0) { var d = []; for (var i = 0; i < count; i++) d.push(1 + Math.floor(Math.random() * 6)); dice = d }
        else if (mode === 1) result = Math.random() < 0.5 ? "Heads" : "Tails"
        else if (mode === 2) result = String(1 + Math.floor(Math.random() * 100))
        else result = ["Yes", "No", "Yes", "No", "Maybe"][Math.floor(Math.random() * 5)]   // t: "Heads"  // t: "Tails"  // t: "Yes"  // t: "No"  // t: "Maybe"
    }
    AppHeader { id: hd; title: root.t("Dice & Coin") }
    Row {
        id: tabs; anchors.top: hd.bottom; anchors.topMargin: 10; spacing: 10
        Repeater { model: dc.modes
            Btn { width: (858 - 30) / 4; height: 80; size: 26; label: root.t(modelData); filled: dc.mode === index; onClicked: { dc.mode = index; dc.result = "" } } }
    }
    Item {
        id: stage; anchors.top: tabs.bottom; anchors.topMargin: 30; width: 858; height: 900
        Flow {
            visible: dc.mode === 0; anchors.centerIn: parent; width: dc.count <= 2 ? 2 * 300 + 40 : 3 * 260 + 60; spacing: 30
            Repeater {
                model: dc.dice
                Rectangle {
                    readonly property int v: modelData
                    readonly property var pips: [[], [[1, 1]], [[0, 0], [2, 2]], [[0, 0], [1, 1], [2, 2]], [[0, 0], [0, 2], [2, 0], [2, 2]],
                                                 [[0, 0], [0, 2], [1, 1], [2, 0], [2, 2]], [[0, 0], [0, 2], [1, 0], [1, 2], [2, 0], [2, 2]]]
                    width: dc.count <= 2 ? 300 : 240; height: width; radius: width / 7; border.width: 6; color: "white"
                    Repeater { model: parent.pips[parent.v]
                        Rectangle { width: parent.width / 6; height: width; radius: width / 2; color: "black"
                                    x: parent.width * (0.2 + 0.3 * modelData[1]) - width / 2; y: parent.height * (0.2 + 0.3 * modelData[0]) - width / 2 } }
                }
            }
        }
        Serif { visible: dc.mode === 0; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                text: dc.rolls ? root.t("Total %1", dc.dice.reduce(function(a, b) { return a + b }, 0)) : root.t("Tap Roll"); font.pixelSize: root.fs(54) }
        Text { visible: dc.mode !== 0; anchors.centerIn: parent; text: dc.result ? root.t(dc.result) : "?"
               font.family: root.serif; font.pixelSize: root.fs(dc.result.length > 3 ? 220 : 320); font.weight: Font.DemiBold }
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 120; label: "−"; size: 44; visible: dc.mode === 0; onClicked: { dc.count = Math.max(1, dc.count - 1); dc.dice = dc.dice.slice(0, dc.count) } }
        Btn { width: 120; label: "+"; size: 44; visible: dc.mode === 0; onClicked: { dc.count = Math.min(6, dc.count + 1); var d = dc.dice.slice(); while (d.length < dc.count) d.push(1); dc.dice = d } }
        Btn { width: dc.mode === 0 ? 858 - 276 : 858; label: root.t("Roll"); filled: true; size: 40; onClicked: dc.roll() }
    }
}
