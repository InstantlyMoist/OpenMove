import QtQuick
// On/off settings row: SetToggle { label: "COVER SLEEP"; path: "power.coverSleep"; dflt: true; note: "help text" }
Item {
    id: st
    property string label
    property string path
    property bool dflt: false
    property string note
    property bool on: path ? root.setting(path, dflt) : dflt
    signal toggled(bool on)
    width: 858; height: Math.max(80, info.height + 30)
    Column {
        id: info; width: 640; anchors.verticalCenter: parent.verticalCenter; spacing: 4
        Caps { text: st.label; font.pixelSize: root.fs(19) }
        Serif { visible: st.note !== ""; width: 640; wrapMode: Text.WordWrap; font.pixelSize: root.fs(22); color: "#666"; text: st.note }
    }
    Btn { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 190; height: 76; size: 26
          label: st.on ? root.t("On") : root.t("Off"); filled: st.on
          onClicked: { var v = !st.on; if (st.path) root.setSetting(st.path, v); st.toggled(v) } }
}
