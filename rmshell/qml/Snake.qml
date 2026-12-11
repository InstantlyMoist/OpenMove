import QtQuick
Item {
    id: sn
    readonly property int cols: 17
    readonly property int rows: 21
    readonly property int cell: 50
    property var body: []
    property int dir: 1                      // 0 up 1 right 2 down 3 left
    property var queue: []
    property int food: -1
    property bool alive: false
    property int score: 0
    property int best: 0
    property int speed: 1
    function reset() { var mid = Math.floor(rows / 2) * cols + 4; body = [mid, mid - 1, mid - 2]; dir = 1; queue = []; score = 0; alive = true; place() }
    function place() { var f; do { f = Math.floor(Math.random() * rows * cols) } while (body.indexOf(f) >= 0); food = f }
    function turn(d) { var last = queue.length ? queue[queue.length - 1] : dir; if ((d + 2) % 4 !== last && d !== last) queue = queue.concat([d]).slice(-3) }
    function step() {
        if (queue.length) { dir = queue[0]; queue = queue.slice(1) }
        var h = body[0], r = Math.floor(h / cols), c = h % cols
        if (dir === 0) r--; else if (dir === 1) c++; else if (dir === 2) r++; else c--
        var n = r * cols + c
        if (r < 0 || r >= rows || c < 0 || c >= cols || body.indexOf(n) >= 0 && n !== body[body.length - 1]) {
            alive = false; if (score > best) { best = score; sys.writeData("snake", JSON.stringify({ best: best })) } return }
        var b = [n].concat(body)
        if (n === food) { score++; place() } else b.pop()
        body = b
    }
    Component.onCompleted: { try { best = JSON.parse(sys.readData("snake") || "{}").best || 0 } catch (e) {} }
    Timer { interval: [520, 380, 260][sn.speed]; repeat: true; running: sn.alive; onTriggered: sn.step() }
    AppHeader { id: hd; title: root.t("Snake"); note: root.t("%1  ·  BEST %2", sn.score, sn.best) }
    Rectangle {
        id: field; anchors.top: hd.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
        width: sn.cols * sn.cell + 8; height: sn.rows * sn.cell + 8; border.width: 4; color: "white"
        Repeater { model: sn.body
            Rectangle { x: 4 + (modelData % sn.cols) * sn.cell + 2; y: 4 + Math.floor(modelData / sn.cols) * sn.cell + 2; width: sn.cell - 4; height: sn.cell - 4
                        radius: index === 0 ? 14 : 6; color: index === 0 ? "#0d5c27" : root.green } }
        Rectangle { visible: sn.food >= 0; x: 4 + (sn.food % sn.cols) * sn.cell + 8; y: 4 + Math.floor(sn.food / sn.cols) * sn.cell + 8; width: sn.cell - 16; height: width; radius: width / 2; color: root.accent }
        Column { anchors.centerIn: parent; visible: !sn.alive; spacing: 10
            Serif { anchors.horizontalCenter: parent.horizontalCenter; text: sn.body.length ? root.t("Game over · %1", sn.score) : root.t("Snake"); font.pixelSize: root.fs(70); font.weight: Font.DemiBold }
            Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("SWIPE ON THE FIELD OR USE THE ARROWS"); color: "#777" } }
        MouseArea {                              // swipe to steer
            anchors.fill: parent; property real sx; property real sy
            onPressed: { sx = mouse.x; sy = mouse.y }
            onReleased: { var dx = mouse.x - sx, dy = mouse.y - sy; if (Math.max(Math.abs(dx), Math.abs(dy)) < 30) return
                          sn.turn(Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? 1 : 3) : (dy > 0 ? 2 : 0)) }
        }
    }
    Item {
        anchors.top: field.bottom; anchors.topMargin: 14; width: 858; height: 330
        Btn { x: 300; y: 0; width: 200; height: 100; size: 50; label: "↑"; onClicked: sn.turn(0) }
        Btn { x: 90; y: 108; width: 200; height: 100; size: 50; label: "←"; onClicked: sn.turn(3) }
        Btn { x: 510; y: 108; width: 200; height: 100; size: 50; label: "→"; onClicked: sn.turn(1) }
        Btn { x: 300; y: 216; width: 200; height: 100; size: 50; label: "↓"; onClicked: sn.turn(2) }
        Btn { x: 0; y: 216; width: 180; height: 100; size: 24; label: [root.t("Slow"), root.t("Normal"), root.t("Fast")][sn.speed]; onClicked: sn.speed = (sn.speed + 1) % 3 }
        Btn { x: 678; y: 216; width: 180; height: 100; size: 28; filled: !sn.alive; label: sn.alive ? root.t("Restart") : root.t("Start"); onClicked: sn.reset() }
    }
}
