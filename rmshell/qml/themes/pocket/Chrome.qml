import QtQuick
// The organiser: plastic case, LCD panel, top bar, printed writing area with round buttons.
Item {
    id: ch
    anchors.fill: parent
    default property alias lcdData: lcd.data
    property string title: "All"
    property string current: "home"          // which round button is lit
    property bool caretOpen: false
    signal titleTapped()
    property alias lcdItem: lcd
    readonly property color bg: "#b9c4a2"
    readonly property color ink: "#1f2a1a"
    readonly property color dim: "#7b8a66"
    readonly property color caseCol: "#8f937a"
    readonly property color band: "#4f5542"
    readonly property string pix: sk.name
    readonly property string pixB: skb.name
    readonly property string vt: vtf.name
    FontLoader { id: sk; source: "fonts/Silkscreen-Regular.ttf" }
    FontLoader { id: skb; source: "fonts/Silkscreen-Bold.ttf" }
    FontLoader { id: vtf; source: "fonts/VT323-Regular.ttf" }

    Rectangle { anchors.fill: parent; color: ch.caseCol }
    // bezel + LCD
    Rectangle { x: 26; y: 26; width: 902; height: 1296; radius: 26; color: "#2b3224" }
    Rectangle { id: lcdRect; x: 40; y: 40; width: 874; height: 1268; color: ch.bg
        Item { id: lcd; anchors.fill: parent }
        // top bar
        Rectangle { id: bar; x: 0; y: 0; width: parent.width; height: 68; color: ch.ink
            Rectangle { x: 10; y: 10; width: 240; height: 48; color: ch.bg
                Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: ch.title.toUpperCase(); font.family: ch.pixB; font.pixelSize: root.fs(24); color: ch.ink
                       width: 170; elide: Text.ElideRight }
                Caret { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; ink: ch.ink; visible: !ch.caretOpen }
                MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: { root.touch(); ch.titleTapped() } }
            }
            Text { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter
                   text: root.clock(root.now); font.family: ch.pixB; font.pixelSize: root.fs(34); color: ch.bg }
        }
    }

    // writing area
    Rectangle { x: 26; y: 1344; width: 902; height: 318; radius: 26; color: ch.band
        // graffiti boxes
        Rectangle { x: 34; y: 22; width: 834; height: 100; radius: 10; color: "#5e654f"; border.width: 3; border.color: "#9aa07f"
            Rectangle { x: 270; y: 10; width: 3; height: 80; color: "#9aa07f" }
            Rectangle { x: 560; y: 10; width: 3; height: 80; color: "#9aa07f" }
            Text { x: 100; anchors.verticalCenter: parent.verticalCenter; text: "abc"; font.family: ch.pixB; font.pixelSize: root.fs(34); color: "#c9ceb2" }
            Text { x: 400; anchors.verticalCenter: parent.verticalCenter; text: "1 2 3"; font.family: ch.pixB; font.pixelSize: root.fs(34); color: "#c9ceb2" }
            Item { x: 690; y: 18   // pixel stylus
                Repeater { model: 7; Rectangle { x: index * 14; y: 56 - index * 8; width: 14 + (index === 0 ? 0 : 0); height: 14; color: "#c9ceb2" } }
                Rectangle { x: 0; y: 56; width: 14; height: 14; color: "#c9ceb2" }
                Rectangle { x: 14; y: 56; width: 14; height: 14; color: "#c9ceb2" }
                Rectangle { x: 14; y: 42; width: 14; height: 14; color: "#c9ceb2" }
            }
        }
        Row {
            x: 34; y: 140; spacing: (834 - 4 * 112) / 3
            Repeater {
                model: [["home", root.t("Home"), "home"], ["apps", root.t("Apps"), "apps"], ["calc", root.t("Calc"), "calc"], ["news", root.t("News"), "find"]]
                Item {
                    width: 112; height: 158
                    readonly property bool lit: ch.current === modelData[0]
                    Rectangle { width: 112; height: 112; radius: 56; color: lit ? ch.ink : "#d3d8bd"; border.width: 5; border.color: "#2b3224"
                        PixelIcon { anchors.centerIn: parent; cell: 4; key: modelData[2]; ink: lit ? "#d3d8bd" : ch.ink } }
                    Text { y: 122; width: 112; horizontalAlignment: Text.AlignHCenter; text: modelData[1].toUpperCase(); font.family: ch.pixB; font.pixelSize: root.fs(20); color: "#c9ceb2" }
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.go(modelData[0]) } }
                }
            }
        }
    }
}
