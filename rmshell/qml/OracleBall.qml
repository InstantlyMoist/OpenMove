import QtQuick
Item {
    id: ob
    // 10 affirmative, 5 non-committal, 5 negative (the classic twenty)
    readonly property var answers: [
        "It is certain", "It is decidedly so", "Without a doubt", "Yes, definitely", "You may rely on it",
        "As I see it, yes", "Most likely", "Outlook good", "Yes", "Signs point to yes",
        "Reply hazy, try again", "Ask again later", "Better not tell you now", "Cannot predict now", "Concentrate and ask again",
        "Don't count on it", "My reply is no", "My sources say no", "Outlook not so good", "Very doubtful"
    ]
    // the answers are shown through root.t (history keeps the English text):
    // t: "It is certain"
    // t: "It is decidedly so"
    // t: "Without a doubt"
    // t: "Yes, definitely"
    // t: "You may rely on it"
    // t: "As I see it, yes"
    // t: "Most likely"
    // t: "Outlook good"
    // t: "Yes"
    // t: "Signs point to yes"
    // t: "Reply hazy, try again"
    // t: "Ask again later"
    // t: "Better not tell you now"
    // t: "Cannot predict now"
    // t: "Concentrate and ask again"
    // t: "Don't count on it"
    // t: "My reply is no"
    // t: "My sources say no"
    // t: "Outlook not so good"
    // t: "Very doubtful"
    readonly property var tints: ["#d6eedc", "#fbe8bf", "#f7d0d2"]
    property int shown: -1          // index of the answer on the triangle, -1 before the first shake
    property int last: -1
    property bool shaking: false
    property int asked: 0
    property var history: []        // most recent answers first, up to 3

    function category(i) { return i < 10 ? 0 : i < 15 ? 1 : 2 }
    function save() { sys.writeData("oracleball", JSON.stringify({ asked: asked, history: history })) }
    function shake() {
        if (shaking) return
        shaking = true
        shown = -2
        cv.requestPaint()
        revealTimer.restart()
    }
    function reveal() {
        var i = Math.floor(Math.random() * answers.length)
        if (i === last) i = (i + 1 + Math.floor(Math.random() * (answers.length - 1))) % answers.length
        last = i; shown = i; shaking = false
        asked++
        history = [answers[i]].concat(history.slice(0, 2))
        save()
        cv.requestPaint()
    }
    Timer { id: revealTimer; interval: 700; onTriggered: ob.reveal() }
    Component.onCompleted: {
        try {
            var d = JSON.parse(sys.readData("oracleball") || "{}")
            asked = d.asked || 0
            history = d.history || []
        } catch (e) {}
    }
    Component.onDestruction: revealTimer.stop()

    AppHeader { id: hd; title: root.t("Oracle Ball"); note: root.t("ASKED %1", ob.asked) }
    Item {
        id: ball
        anchors.top: hd.bottom; anchors.topMargin: 36; anchors.horizontalCenter: parent.horizontalCenter
        width: 600; height: 600
        Rectangle { anchors.fill: parent; radius: width / 2; color: "black"
                    MouseArea { anchors.fill: parent; onClicked: ob.shake() } }
        Rectangle {
            id: win; width: 300; height: 300; radius: 150; color: "white"
            anchors.centerIn: parent
            Canvas {
                id: cv; anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    var col = ob.shown === -2 ? "#e6e6e6" : ob.shown < 0 ? "#ffffff" : ob.tints[ob.category(ob.shown)]
                    ctx.fillStyle = col
                    ctx.strokeStyle = "#1f5fbf"; ctx.lineWidth = 4
                    ctx.beginPath(); ctx.moveTo(150, 52); ctx.lineTo(246, 218); ctx.lineTo(54, 218); ctx.closePath()
                    ctx.fill(); ctx.stroke()
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.top; anchors.topMargin: 132
                width: 180; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold; color: "black"; lineHeight: 0.95
                text: ob.shown === -2 ? "..." : ob.shown < 0 ? "" : root.t(ob.answers[ob.shown])
            }
        }
    }
    Serif { id: hint; anchors.top: ball.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(40); color: "#333"
            text: ob.shown === -1 ? root.t("Think of a question, then tap the ball") : ob.shaking ? root.t("Shaking...") : root.t("Tap the ball to ask again") }
    Column {
        anchors.top: hint.bottom; anchors.topMargin: 36; anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10
        Caps { width: 858; horizontalAlignment: Text.AlignHCenter; text: ob.history.length ? root.t("RECENT") : ""; color: "#777" }
        Repeater {
            model: ob.history
            Serif { width: 820; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(32); color: index === 0 ? "black" : "#888"; text: root.t(modelData) }
        }
    }
    Btn { anchors.bottom: parent.bottom; width: 858; label: ob.shaking ? root.t("Shaking...") : root.t("Shake the ball")
          filled: !ob.shaking; dim: ob.shaking; onClicked: ob.shake() }
}
