import QtQuick
import Rmshell 1.0
Item {
    id: dm
    width: 954; height: 1696
    readonly property int kUp: 0xad
    readonly property int kDown: 0xaf
    readonly property int kLeft: 0xac
    readonly property int kRight: 0xae
    property bool run: false
    property var held: ({})
    // hit boxes of the multi-touch pad, in pad coordinates
    readonly property var pads: [
        { x: 30,  y: 30,  w: 150, h: 150, keys: [kUp, kLeft] },   { x: 180, y: 30,  w: 150, h: 150, keys: [kUp], label: "↑" },
        { x: 330, y: 30,  w: 150, h: 150, keys: [kUp, kRight] },  { x: 30,  y: 180, w: 150, h: 150, keys: [kLeft], label: "←" },
        { x: 330, y: 180, w: 150, h: 150, keys: [kRight], label: "→" }, { x: 30, y: 330, w: 150, h: 150, keys: [kDown, kLeft] },
        { x: 180, y: 330, w: 150, h: 150, keys: [kDown], label: "↓" }, { x: 330, y: 330, w: 150, h: 150, keys: [kDown, kRight] },
        { x: 30,  y: 510, w: 220, h: 140, keys: [0xa0], label: root.t("« Strafe") }, { x: 260, y: 510, w: 220, h: 140, keys: [0xa1], label: root.t("Strafe »") },
        { x: 520, y: 30,  w: 404, h: 320, keys: [0xa3], label: root.t("FIRE"), big: true },
        { x: 520, y: 370, w: 404, h: 280, keys: [0xa2], label: root.t("USE / OPEN") },
        { x: 30,  y: 690, w: 122, h: 130, keys: [49], label: "1" }, { x: 157, y: 690, w: 122, h: 130, keys: [50], label: "2" },
        { x: 284, y: 690, w: 122, h: 130, keys: [51], label: "3" }, { x: 411, y: 690, w: 122, h: 130, keys: [52], label: "4" },
        { x: 538, y: 690, w: 122, h: 130, keys: [53], label: "5" }, { x: 665, y: 690, w: 122, h: 130, keys: [54], label: "6" },
        { x: 792, y: 690, w: 132, h: 130, keys: [55], label: "7" } ]
    function sync(points) {
        var now = {}
        for (var i = 0; i < points.length; i++) {
            var p = points[i]; if (!p.pressed) continue
            for (var j = 0; j < pads.length; j++) { var b = pads[j]
                if (p.x >= b.x && p.x < b.x + b.w && p.y >= b.y && p.y < b.y + b.h) { for (var k = 0; k < b.keys.length; k++) now[b.keys[k]] = true; break } }
        }
        for (var o in held) if (!now[o]) game.key(parseInt(o), false)
        for (var n in now) if (!held[n]) game.key(parseInt(n), true)
        held = now
    }
    DoomView {
        id: game
        x: 0; y: 0; width: 954; height: 596
        Component.onCompleted: start()
        onFinished: { if (game.wad !== "") root.go(root.backTo("apps")) }
    }
    Rectangle { x: 0; y: 596; width: 954; height: 1100; color: "white" }
    Text { visible: !game.running && game.wad === ""; anchors.centerIn: game; color: "white"; font.family: root.serif; font.pixelSize: root.fs(40)
           text: game.wad === "" && !game.running ? root.t("NO GAME DATA\nRun scripts/fetch-freedoom.sh") : root.t("Starting…") }
    // ── control strip: momentary keys + toggles ──
    Row {
        x: 30; y: 612; spacing: 8
        Repeater {
            model: [[root.t("‹ Apps"), -1], [root.t("Menu"), 27], [root.t("Enter"), 13], [root.t("Yes"), 121], [root.t("Map"), 9], [root.t("Run"), -2], [root.t("Mode"), -3], ["?", -4]]
            Rectangle {
                width: 104; height: 76; radius: 12; border.width: 3
                color: (modelData[1] === -2 && dm.run) ? "black" : "white"
                Text { anchors.centerIn: parent; font.family: root.sans; font.weight: Font.DemiBold; font.pixelSize: root.fs(24)
                       color: (modelData[1] === -2 && dm.run) ? "white" : "black"
                       text: modelData[1] === -3 ? [root.t("B/W"), root.t("Grey"), root.t("HQ")][game.mode] : modelData[0] }
                MouseArea {
                    anchors.fill: parent
                    onPressed: if (modelData[1] > 0) game.key(modelData[1], true)
                    onReleased: if (modelData[1] > 0) game.key(modelData[1], false)
                    onClicked: {
                        if (modelData[1] === -1) { game.stop(); root.go(root.backTo("apps")) }
                        else if (modelData[1] === -2) { dm.run = !dm.run; game.key(0xb6, dm.run) }
                        else if (modelData[1] === -3) game.mode = (game.mode + 1) % 3
                        else if (modelData[1] === -4) rulesHdr.rulesOpen = true
                    }
                }
            }
        }
    }
    Text { x: 30; y: 700; font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: "#555"
           text: (game.wad.toUpperCase() || root.t("NO GAME DATA")) + "  ·  " + root.t("%1 FPS", game.fps) }
    // ── multi-touch pad ──
    MultiPointTouchArea {
        id: pad
        x: 0; y: 730; width: 954; height: 966
        mouseEnabled: true; minimumTouchPoints: 1; maximumTouchPoints: 5
        touchPoints: [ TouchPoint { id: t1 }, TouchPoint { id: t2 }, TouchPoint { id: t3 }, TouchPoint { id: t4 }, TouchPoint { id: t5 } ]
        onPressed: dm.sync([t1, t2, t3, t4, t5])
        onUpdated: dm.sync([t1, t2, t3, t4, t5])
        onReleased: dm.sync([t1, t2, t3, t4, t5])
        onCanceled: dm.sync([])
        Repeater {
            model: dm.pads
            Rectangle {
                visible: modelData.label !== undefined
                x: modelData.x + 4; y: modelData.y + 4; width: modelData.w - 8; height: modelData.h - 8; radius: 18
                color: modelData.big ? "black" : "white"; border.width: 4
                Text { anchors.centerIn: parent; text: modelData.label || ""; font.family: root.sans; font.weight: Font.Bold
                       font.pixelSize: root.fs(modelData.big ? 72 : (modelData.label && modelData.label.length > 2 ? 30 : 46))
                       color: modelData.big ? "white" : "black" }
            }
        }
        Rectangle { x: 184; y: 184; width: 142; height: 142; radius: 71; color: "#eee" }    // d-pad centre
    }
    Component.onDestruction: game.stop()
    // rules sheet (the shared AppHeader provides it); only shown while open
    Rectangle { visible: rulesHdr.rulesOpen; anchors.fill: parent; color: "white"; z: 999
        MouseArea { anchors.fill: parent }
        Item { x: 48; y: 48; width: 858; height: parent.height - 96
            AppHeader { id: rulesHdr; title: root.t("Doom"); visible: rulesOpen } } }
}
