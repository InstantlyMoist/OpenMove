import QtQuick
import "GearDrawLib.js" as G
Item {
    id: gd
    property int bigR: 96
    property int smallR: 60
    property int pen: 45
    property int ink: 1
    readonly property var inks: ["#111111", "#d4141c", "#1f5fbf", "#178a3c", "#e09a00", "#7a3fb0"]
    readonly property var inkNames: ["Black", "Red", "Blue", "Green", "Amber", "Purple"]
    property var designs: []
    property int shown: -1          // index of the saved design last loaded, -1 if none

    function clampAll() {
        bigR = Math.max(20, Math.min(200, bigR))
        smallR = Math.max(2, Math.min(bigR - 1, smallR))
        pen = Math.max(1, Math.min(200, pen))
    }
    function setR(v) { bigR = v; clampAll(); cv.requestPaint() }
    function setr(v) { smallR = v; clampAll(); cv.requestPaint() }
    function setd(v) { pen = v; clampAll(); cv.requestPaint() }
    function randomise() {
        bigR = 40 + Math.floor(Math.random() * 160)
        smallR = 3 + Math.floor(Math.random() * (bigR - 4))
        pen = 5 + Math.floor(Math.random() * 120)
        ink = 1 + Math.floor(Math.random() * 5)
        shown = -1
        clampAll(); cv.requestPaint()
    }
    function save() { sys.writeData("geardraw", JSON.stringify({ designs: designs })) }
    function saveDesign() {
        var list = designs.slice()
        list.push({ R: bigR, r: smallR, d: pen, c: ink })
        if (list.length > 12) list.shift()
        designs = list
        shown = designs.length - 1
        save()
    }
    function load(i) {
        if (!designs.length) return
        shown = (i + designs.length) % designs.length
        var x = designs[shown]
        bigR = x.R; smallR = x.r; pen = x.d; ink = x.c
        clampAll(); cv.requestPaint()
    }
    Component.onCompleted: {
        try { designs = JSON.parse(sys.readData("geardraw") || "{}").designs || [] } catch (e) { designs = [] }
        cv.requestPaint()
    }

    AppHeader { id: hd; title: root.t("Gear Draw"); note: root.t("%1 SAVED", gd.designs.length) }
    Canvas {
        id: cv
        anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
        width: 780; height: 780
        onPaint: {
            var ctx = getContext("2d")
            ctx.fillStyle = "#ffffff"; ctx.fillRect(0, 0, width, height)
            ctx.strokeStyle = "#e6e6e6"; ctx.lineWidth = 2
            ctx.strokeRect(1, 1, width - 2, height - 2)
            var p = G.points(gd.bigR, gd.smallR, gd.pen, width / 2, height / 2, width / 2 - 24, 24000)
            ctx.beginPath()
            ctx.moveTo(p[0], p[1])
            for (var i = 2; i < p.length; i += 2) ctx.lineTo(p[i], p[i + 1])
            ctx.strokeStyle = gd.inks[gd.ink]; ctx.lineWidth = 2.5; ctx.lineJoin = "round"
            ctx.stroke()
        }
    }
    Serif { id: info; anchors.top: cv.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(30); color: "#555"
            text: root.t("R %1 · r %2 · d %3 · %4 loops", gd.bigR, gd.smallR, gd.pen, G.loops(gd.bigR, gd.smallR))
                  + (gd.shown >= 0 ? " · " + root.t("design %1 of %2", gd.shown + 1, gd.designs.length) : "") }
    Column {
        id: ctl; anchors.top: info.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        Row {
            spacing: 14
            Serif { width: 250; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(40); text: root.t("Outer R") }
            Btn { width: 150; label: "-"; size: 44; onClicked: gd.setR(gd.bigR - 5) }
            Btn { width: 150; label: "+"; size: 44; onClicked: gd.setR(gd.bigR + 5) }
            Text { anchors.verticalCenter: parent.verticalCenter; width: 150; horizontalAlignment: Text.AlignHCenter
                   font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; text: gd.bigR }
        }
        Row {
            spacing: 14
            Serif { width: 250; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(40); text: root.t("Inner r") }
            Btn { width: 150; label: "-"; size: 44; onClicked: gd.setr(gd.smallR - 1) }
            Btn { width: 150; label: "+"; size: 44; onClicked: gd.setr(gd.smallR + 1) }
            Text { anchors.verticalCenter: parent.verticalCenter; width: 150; horizontalAlignment: Text.AlignHCenter
                   font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; text: gd.smallR }
        }
        Row {
            spacing: 14
            Serif { width: 250; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(40); text: root.t("Pen d") }
            Btn { width: 150; label: "-"; size: 44; onClicked: gd.setd(gd.pen - 3) }
            Btn { width: 150; label: "+"; size: 44; onClicked: gd.setd(gd.pen + 3) }
            Text { anchors.verticalCenter: parent.verticalCenter; width: 150; horizontalAlignment: Text.AlignHCenter
                   font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; text: gd.pen }
        }
        Row {
            spacing: 0
            Repeater {
                model: gd.inks.length
                Rectangle {
                    width: 143; height: 96; color: gd.inks[index]
                    border.width: gd.ink === index ? 6 : 0; border.color: "white"
                    Rectangle { anchors.fill: parent; anchors.margins: -3; color: "transparent"; border.width: gd.ink === index ? 3 : 0; border.color: "black" }
                    MouseArea { anchors.fill: parent; onClicked: { gd.ink = index; cv.requestPaint() } }
                }
            }
        }
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 0
        Btn { width: 214; label: root.t("Random"); size: 30; onClicked: gd.randomise() }
        Btn { width: 214; label: root.t("Save"); size: 30; filled: true; onClicked: gd.saveDesign() }
        Btn { width: 214; label: root.t("‹ Prev"); size: 30; dim: gd.designs.length < 1; onClicked: gd.load(gd.shown < 0 ? gd.designs.length - 1 : gd.shown - 1) }
        Btn { width: 214; label: root.t("Next ›"); size: 30; dim: gd.designs.length < 1; onClicked: gd.load(gd.shown + 1) }
    }
}
