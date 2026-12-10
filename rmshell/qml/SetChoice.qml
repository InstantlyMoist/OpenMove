import QtQuick
// One settings row: a caption and a row of buttons, one per option.
//   SetChoice { label: "AUTO-SLEEP"; path: "power.autoSleep"; dflt: 15
//               options: [[0, "Never"], [5, "5 min"], [15, "15 min"]]; note: "optional grey help text" }
// Saves with root.setSetting(path, value). Set `onPicked` instead of `path` to handle it yourself.
Column {
    id: sc
    property string label
    property string path
    property var dflt
    property var options: []
    property string note
    property var current: path ? root.setting(path, dflt) : dflt
    signal picked(var value)
    width: 858; spacing: 8
    Caps { text: sc.label; color: "#777"; font.pixelSize: root.fs(18) }
    Row {
        spacing: 10
        Repeater {
            model: sc.options
            Btn {
                width: Math.min(274, (858 - 10 * (sc.options.length - 1)) / sc.options.length); height: 76; size: sc.options.length > 4 ? 22 : 26
                label: modelData[1]; filled: JSON.stringify(sc.current) === JSON.stringify(modelData[0])
                onClicked: { if (sc.path) root.setSetting(sc.path, modelData[0]); sc.picked(modelData[0]) }
            }
        }
    }
    Serif { visible: sc.note !== ""; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(22); color: "#666"; text: sc.note }
}
