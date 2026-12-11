import QtQuick
Item {
    id: br
    property int pattern: 0
    readonly property var patterns: [["Box", [["Breathe in", 4], ["Hold", 4], ["Breathe out", 4], ["Hold", 4]]],
                                     ["4 · 7 · 8", [["Breathe in", 4], ["Hold", 7], ["Breathe out", 8]]],
                                     ["Calm", [["Breathe in", 4], ["Breathe out", 6]]]]
    // t: "Box"  // t: "Calm"  // t: "Breathe in"  // t: "Hold"  // t: "Breathe out"
    property bool running: false
    property int step: 0
    property int sec: 0
    property int cycles: 0
    readonly property var steps: patterns[pattern][1]
    readonly property real fill: {            // how open the square is, 0…1
        var name = steps[step][0], f = (sec + 1) / steps[step][1]
        return name === "Breathe in" ? f : name === "Breathe out" ? 1 - f : (step > 0 && steps[step - 1][0] === "Breathe in" ? 1 : 0)
    }
    Timer {
        id: tick; interval: 1000; repeat: true; running: br.running
        onTriggered: {
            br.sec++
            if (br.sec >= br.steps[br.step][1]) { br.sec = 0; br.step = (br.step + 1) % br.steps.length; if (br.step === 0) br.cycles++ }
        }
    }
    AppHeader { id: hd; title: root.t("Breathe"); note: root.t("%1 CYCLES", br.cycles) }
    Item {
        id: stage
        anchors.top: hd.bottom; anchors.topMargin: 30; width: 858; height: 820
        Rectangle { anchors.centerIn: parent; width: 760; height: 760; color: "white"; border.color: "#bbb"; border.width: 2 }
        Rectangle {
            anchors.centerIn: parent
            width: br.running ? 160 + 600 * br.fill : 160; height: width
            color: root.blue
        }
        Column {
            anchors.centerIn: parent; spacing: 4
            visible: br.running
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: br.steps[br.step][1] - br.sec
                   font.family: root.serif; font.pixelSize: root.fs(120); font.weight: Font.DemiBold; color: br.fill > 0.35 ? "white" : "black" }
        }
    }
    Serif { id: phaseText; anchors.top: stage.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            text: br.running ? root.t(br.steps[br.step][0]) : root.t("Press start and follow the square"); font.pixelSize: root.fs(br.running ? 64 : 40) }
    Row {
        anchors.bottom: parent.bottom; spacing: 18
        Repeater {
            model: br.patterns
            Btn { width: 190; size: 26; label: root.t(modelData[0]); filled: br.pattern === index
                  onClicked: { br.step = 0; br.sec = 0; br.pattern = index; tick.restart() } }
        }
        Btn { width: 212; label: br.running ? root.t("Stop") : root.t("Start"); filled: !br.running
              onClicked: { br.running = !br.running; br.step = 0; br.sec = 0; if (br.running) br.cycles = 0 } }
    }
}
