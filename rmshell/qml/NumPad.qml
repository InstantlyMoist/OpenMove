import QtQuick
// 3×4 keypad; edits `value` (a string)
Grid {
    id: pad
    property string value: ""
    property int maxLen: 10
    property real keyW: 180
    property real keyH: 96
    columns: 3; spacing: 12
    Repeater {
        model: ["7", "8", "9", "4", "5", "6", "1", "2", "3", ".", "0", "Del"]
        Btn {
            width: pad.keyW; height: pad.keyH; size: modelData === "Del" ? 28 : 40; label: modelData === "Del" ? root.t("Del") : modelData
            onClicked: {
                var v = pad.value
                if (modelData === "Del") v = v.slice(0, -1)
                else if (modelData === "." ) { if (v.indexOf(".") < 0 && v.length < pad.maxLen) v = (v === "" ? "0" : v) + "." }
                else if (v.length < pad.maxLen) v = (v === "0" ? "" : v) + modelData
                pad.value = v
            }
        }
    }
}
