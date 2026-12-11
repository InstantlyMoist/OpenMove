import QtQuick
import "Themes.js" as Th
// Themes: pick the look of the home screen and the Apps page. Six previews a page, tap one to use it.
// The choice is stored as "theme" in config.json; other apps keep their own look.
Item {
    id: tp
    property int pg: 0
    readonly property int per: 6
    readonly property int pages: Math.ceil(Th.THEMES.length / per)
    Header { id: th; title: root.t("Themes") }
    Text {
        id: note; anchors.top: th.bottom; anchors.topMargin: 4; width: 858; wrapMode: Text.WordWrap
        text: root.themeFailed ? root.t("This theme failed to load, so the standard look is shown. Pick another one.")
                               : root.t("Changes the home screen and the Apps page. Everything else stays the same.")
        font.family: root.sans; font.pixelSize: root.fs(24); color: root.themeFailed ? root.accent : "#555"
    }
    Grid {
        anchors.top: note.bottom; anchors.topMargin: 26
        columns: 3; columnSpacing: 18; rowSpacing: 24
        Repeater {
            model: Th.THEMES.slice(tp.pg * tp.per, tp.pg * tp.per + tp.per)
            Item {
                width: (858 - 36) / 3; height: shot.height + 140
                readonly property bool cur: root.theme === modelData.id
                Rectangle {
                    id: shot; width: parent.width; height: Math.round(width * 1696 / 954)
                    color: "#eee"; border.color: "black"; border.width: parent.cur ? 6 : 2
                    Image { anchors.fill: parent; anchors.margins: parent.border.width; fillMode: Image.PreserveAspectCrop; asynchronous: false
                            source: modelData.id === "newspaper" ? "themes/newspaper.png" : "themes/" + modelData.id + "/preview.png" }
                }
                Text { anchors.top: shot.bottom; anchors.topMargin: 8; width: parent.width; elide: Text.ElideRight
                       text: (parent.cur ? "✓ " : "") + root.t(modelData.name); font.family: root.serif; font.pixelSize: root.fs(34); font.weight: Font.DemiBold }
                Text { anchors.top: shot.bottom; anchors.topMargin: 50; width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 3
                       text: root.t(modelData.blurb); font.family: root.sans; font.pixelSize: root.fs(18); color: "#666" }
                MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.setTheme(modelData.id) } }
            }
        }
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 22
        Btn { width: 300; label: root.t("‹ Prev"); dim: tp.pg === 0; onClicked: if (tp.pg > 0) tp.pg-- }
        Text { width: 214; height: 96; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
               text: (tp.pg + 1) + " / " + tp.pages; font.family: root.sans; font.pixelSize: root.fs(28) }
        Btn { width: 300; label: root.t("Next ›"); dim: tp.pg >= tp.pages - 1; onClicked: if (tp.pg < tp.pages - 1) tp.pg++ }
    }
}
