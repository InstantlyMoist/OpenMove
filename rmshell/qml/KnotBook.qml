import QtQuick
import "KnotData.js" as KD
Item {
    id: kb
    property int ix: -1                        // -1 = list, else index into KD.KNOTS
    readonly property var knot: ix >= 0 && ix < KD.KNOTS.length ? KD.KNOTS[ix] : null
    function open(i) { ix = i; cv.requestPaint() }
    onIxChanged: cv.requestPaint()

    AppHeader { id: hd; title: root.t("Knots"); note: kb.knot ? root.t("KNOT %1 OF %2", kb.ix + 1, KD.KNOTS.length) : root.t("12 ESSENTIAL KNOTS") }

    // ---------- list ----------
    Column {
        visible: kb.ix < 0
        anchors.top: hd.bottom; anchors.topMargin: 16; spacing: 8
        Repeater {
            model: KD.KNOTS
            Rectangle {
                width: 858; height: 96; radius: 14; border.width: 3; border.color: "black"; color: "white"
                Serif { x: 26; y: 10; text: (index + 1) + ".  " + modelData.name; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
                Serif { x: 26; y: 62; width: 780; elide: Text.ElideRight; text: modelData.use; color: "#555"; font.pixelSize: root.fs(23) }
                Text { anchors.right: parent.right; anchors.rightMargin: 26; anchors.verticalCenter: parent.verticalCenter
                       text: "›"; font.family: root.sans; font.pixelSize: root.fs(56) }
                MouseArea { anchors.fill: parent; onClicked: kb.open(index) }
            }
        }
    }

    // ---------- knot view ----------
    Item {
        visible: kb.ix >= 0
        anchors.top: hd.bottom; anchors.topMargin: 16; width: 858; height: 1420
        Serif { x: 0; y: 0; width: 858; text: kb.knot ? kb.knot.name : ""; font.pixelSize: root.fs(56); font.weight: Font.DemiBold; elide: Text.ElideRight }
        Text { id: useTxt; x: 0; y: 72; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(24); color: "#444"; lineHeight: 1.15
               text: kb.knot ? kb.knot.use : "" }
        Rectangle {
            x: 0; y: 186; width: 858; height: 380; color: "white"; border.width: 3; border.color: "black"; radius: 12
            Canvas {
                id: cv
                anchors.fill: parent; anchors.margins: 3
                onPaint: {
                    var c = getContext("2d");
                    c.fillStyle = "white"; c.fillRect(0, 0, width, height);
                    var kn = kb.knot;
                    if (!kn) return;
                    var sc = (height - 20) / 200;                 // diagram box is 200 x 200 units, centred
                    var ox = (width - 200 * sc) / 2;
                    c.lineCap = "round"; c.lineJoin = "round";
                    for (var s = 0; s < kn.strokes.length; s++) {
                        var st = kn.strokes[s], pts = st.p;
                        c.strokeStyle = st.k === "w" ? "#d4141c" : (st.k === "s" ? "#777777" : "#000000");
                        c.lineWidth = st.k === "r" ? 12 : 9;
                        c.beginPath();
                        for (var j = 0; j < pts.length; j++) {
                            var X = ox + pts[j][0] * sc, Y = 10 + pts[j][1] * sc;
                            if (j === 0) c.moveTo(X, Y); else c.lineTo(X, Y);
                        }
                        c.stroke();
                    }
                }
            }
        }
        Serif { x: 0; y: 570; width: 858; text: root.t("Schematic diagram. Red is the working end, grey is the standing part."); color: "#777"; font.pixelSize: root.fs(24) }
        Text {
            x: 0; y: 612; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(30); lineHeight: 1.2
            text: kb.knot ? kb.knot.steps.map(function (s, i) { return (i + 1) + ".  " + s }).join("\n\n") : ""
        }
        Row {
            y: 1300; spacing: 12
            Btn { width: 210; height: 96; size: 28; label: root.t("‹ Knots"); onClicked: kb.ix = -1 }
            Btn { width: 190; height: 96; size: 30; label: root.t("‹ Prev"); dim: kb.ix <= 0; onClicked: if (kb.ix > 0) kb.open(kb.ix - 1) }
            Btn { width: 190; height: 96; size: 30; label: root.t("Next ›"); dim: kb.ix >= KD.KNOTS.length - 1; onClicked: if (kb.ix < KD.KNOTS.length - 1) kb.open(kb.ix + 1) }
        }
    }
}
