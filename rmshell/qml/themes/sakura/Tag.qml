import QtQuick
Rectangle {
    id: tag
    property string jp: ""
    property string en: ""
    property color fg: "white"
    property color bg: "#111"
    color: bg
    width: tagRow.width + 32; height: 52
    FontLoader { id: bang; source: "fonts/Bangers-Regular.ttf" }
    Row {
        id: tagRow; anchors.centerIn: parent; spacing: 10
        Text { text: tag.jp; font.family: "Noto Sans JP"; font.weight: Font.Black; font.pixelSize: 26; color: "#f6b6cd"; anchors.baseline: enText.baseline }
        Text { id: enText; text: tag.en; font.family: bang.name; font.pixelSize: root.fs(32); font.letterSpacing: 2; color: tag.fg }
    }
}
