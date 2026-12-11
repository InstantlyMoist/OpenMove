import QtQuick
import Rmshell 1.0
import "ComicsLib.js" as CL
import "SheetLib.js" as SL
// Sheet music viewer. Files (PDF, PNG, JPG) are in <home>/sheetmusic. Views: whole page, fit width (turned in
// screen-high pieces) and two facing pages. Page turns: tap the left or right third, the arrow keys, PageUp/PageDown
// or a Bluetooth page turner. Set lists play their pieces one after another. The tablet stays awake while a piece is open.
Item {
    id: sm
    readonly property string folder: dp.home + "/sheetmusic"
    property string mode: "lib"            // lib | sets | setedit | read
    property var files: []
    property int libPage: 0
    property var sets: SL.parseSets(sys.readData("sheet_sets"))
    property string setName: ""            // set being edited
    property string playing: ""            // set being played ("" = a single piece)
    property var playList: []
    property int playIdx: 0
    property string note: ""
    property bool typingSet: false         // the keyboard is open for a new set's name
    // viewer
    property string cur: ""
    property var pages: []                 // page keys
    property int pg: 0
    property int part: 0                   // fit-width piece of the page
    property string viewMode: root.setting("sheet.view", "page")
    property var srcs: ({})                // page index -> image url ("" while it is being drawn)
    property var ratios: ({})              // page index -> height / width
    readonly property bool isPdf: CL.ext(cur) === "pdf"
    readonly property int screenH: 1420
    readonly property int viewW: 858
    property int token: 0
    readonly property string curPath: folder + "/" + cur

    DocPaths { id: dp }
    DocRender { id: doc }
    LineProcess { id: mk }
    LineProcess {
        id: lister
        property var got: []
        onLine: (t) => got.push(t)
        onFinished: (code) => {
            sm.files = CL.sortNatural(code === 0 ? got.filter(SL.isSheetFile) : [])
            sm.libPage = CL.clampPage(sm.libPage, Math.ceil(sm.files.length / 6))
            got = []
        }
    }
    Component.onCompleted: {
        if (!sys.fileExists(folder)) mk.start("/bin/mkdir", ["-p", folder])
        else refresh()
        root.appKeepAwake = mode === "read"
        // screenshot hook: app:SheetMusic#open=<file>
        var hk = String(root.page), oi = hk.indexOf("#open=")
        if (oi > 0) { var name = hk.slice(oi + 6).split("#")[0]; Qt.callLater(function () { sm.openFile(name) }) }
    }
    onModeChanged: root.appKeepAwake = mode === "read"
    Connections { target: mk; function onFinished() { sm.refresh() } }
    Connections { target: root; function onPageTurn(d) { if (sm.mode === "read") sm.turn(d) } }

    // the folder listing comes from `ls` (LineProcess), then the files are kept by name
    function refresh() {
        if (lister.running) return
        lister.got = []
        if (!lister.start("/bin/ls", ["-1", folder])) lister.finished(1)
    }
    function saveSets() { sys.writeData("sheet_sets", JSON.stringify(sets)) }

    // ── opening pieces ──
    function openFile(file) {
        cur = file
        pages = []; srcs = ({}); ratios = ({}); pg = 0; part = 0; note = ""
        mode = "read"
        var my = ++token
        if (!isPdf) { pages = ["1"]; srcs = ({ 0: "file://" + encodeURI(curPath).replace(/#/g, "%23").replace(/\?/g, "%3F") }); return }
        doc.pages(curPath, function (keys) {
            if (my !== token) return
            pages = keys
            if (!keys.length) { note = root.t("This file could not be opened."); mode = "lib"; playing = ""; playList = []; return }
            ensurePage(0)
            ensurePage(1)
        })
    }
    function ensurePage(i) {
        if (i < 0 || i >= pages.length || srcs[i] !== undefined) return
        var s = {}, k
        for (k in srcs) s[k] = srcs[k]
        s[i] = ""                              // requested
        srcs = s
        var my = token
        doc.page(curPath, pages[i], 1200, function (p) {
            if (my !== token) return
            var t = {}, j
            for (j in srcs) t[j] = srcs[j]
            t[i] = p ? "file://" + p : ""
            srcs = t
        }, i === pg)
    }
    function srcOf(i) { return srcs[i] || "" }
    function ratioOf(i) { return ratios[i] || 1.414 }
    function partsOf(i) { return Math.max(1, Math.ceil(viewW * ratioOf(i) / screenH)) }
    function viewPos() { return { page: pg, part: part } }

    // d = +1 forward, -1 back
    function turn(d) {
        if (!pages.length) return
        var np = SL.stepView(viewMode, viewPos(), d, pages.length, partsOf)
        if (!np) {
            if (playing && playList.length) { nextPiece(d); return }
            return
        }
        pg = np.page; part = np.part
        ensurePage(pg); ensurePage(pg + 1); ensurePage(pg + 2)
        note = ""
    }
    function nextPiece(d) {
        var i = playIdx + d
        if (i < 0 || i >= playList.length) return
        playIdx = i
        openFile(playList[i])
    }
    function changeView() {
        var i = SL.MODES.indexOf(viewMode)
        viewMode = SL.MODES[(i + 1) % SL.MODES.length]
        root.setSetting("sheet.view", viewMode)
        part = 0
    }
    function tapTurn(x) {
        var third = viewW / 3
        if (x < third) turn(-1)
        else if (x > 2 * third) turn(1)
    }
    function playSet(name) {
        var list = (sets[name] || []).filter(function (f) { return files.indexOf(f) >= 0 })
        if (!list.length) { note = root.t("This set has no pieces in the sheet music folder yet."); return }
        playing = name; playList = list; playIdx = 0
        openFile(list[0])
    }

    // ── set lists ──
    function toggle(file) { sets = SL.toggleInSet(sets, setName, file); saveSets() }
    function setPos(file) {
        var list = sets[setName] || []
        return list.indexOf(file)
    }

    AppHeader {
        id: hd
        title: sm.mode === "read" ? (sm.playing ? sm.playing : SL.title(sm.cur)) : sm.mode === "sets" ? root.t("Set lists")
               : sm.mode === "setedit" ? sm.setName : root.t("Sheet Music")
        note: sm.mode === "read" ? (sm.pages.length ? (sm.isPdf ? root.t("PAGE %1 OF %2", sm.pg + 1, sm.pages.length) : "") : "")
              : sm.mode === "lib" ? (sm.files.length === 1 ? root.t("1 PIECE") : root.t("%1 PIECES", sm.files.length)) : ""
        visible: sm.mode !== "read"
    }

    // library
    Item {
        anchors.fill: parent
        visible: sm.mode === "lib"
        Text {
            visible: sm.files.length === 0
            y: hd.height + 60; anchors.horizontalCenter: parent.horizontalCenter
            width: 700; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; lineHeight: 1.2
            font.family: root.serif; font.pixelSize: root.fs(36); color: "#333"
            text: root.t("No sheet music yet.\n\nCopy PDF, PNG or JPG files to\n%1\nover USB or SSH, then tap Refresh.", sm.folder)
        }
        Text {
            visible: sm.note !== ""
            y: hd.height + 10; anchors.left: parent.left; anchors.right: parent.right
            wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
            font.family: root.serif; font.pixelSize: root.fs(28); color: "#a33"; text: sm.note
        }
        Column {
            y: hd.height + 70; spacing: 14; x: 20
            Repeater {
                model: sm.files.slice(sm.libPage * 6, sm.libPage * 6 + 6)
                Rectangle {
                    readonly property var inSets: Object.keys(sm.sets).filter(function (s) { return (sm.sets[s] || []).indexOf(modelData) >= 0 })
                    width: 818; height: 120; color: "white"; border.width: 3; border.color: "black"; radius: 10
                    Text { x: 24; y: 16; width: 770; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(36); font.weight: Font.DemiBold
                           text: SL.title(modelData) }
                    Text { x: 24; y: 70; width: 770; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(20); color: "#555"
                           text: (SL.ext(modelData) === "pdf" ? "PDF" : root.t("IMAGE")) + (inSets.length ? "   ·   " + root.t("in %1", inSets.join(", ")) : "") }
                    MouseArea { anchors.fill: parent; onClicked: sm.openFile(modelData) }
                }
            }
        }
        Btn { visible: sm.files.length > 6 && sm.libPage > 0; x: 20; y: 1330; label: root.t("‹ Prev"); onClicked: sm.libPage-- }
        Btn { visible: sm.files.length > 6 && (sm.libPage + 1) * 6 < sm.files.length; x: 638; y: 1330; label: root.t("Next ›"); onClicked: sm.libPage++ }
        Btn { x: 20; y: 1460; width: 260; label: root.t("Set lists"); filled: true; onClicked: { sm.note = ""; sm.mode = "sets" } }
        Btn { x: 300; y: 1460; width: 260; label: root.t("Refresh"); onClicked: { sm.note = ""; sm.refresh() } }
    }

    // set lists
    Item {
        anchors.fill: parent
        visible: sm.mode === "sets"
        Text {
            y: hd.height + 20; anchors.left: parent.left; anchors.leftMargin: 20; anchors.right: parent.right; anchors.rightMargin: 20
            wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(28); color: "#444"
            text: root.t("A set is a list of pieces for one performance. Make one, add pieces to it, then Play set: the pieces turn one after another.")
        }
        Column {
            x: 20; y: hd.height + 130; spacing: 14
            Repeater {
                model: Object.keys(sm.sets)
                Rectangle {
                    width: 818; height: 110; color: "white"; border.width: 3; border.color: "black"; radius: 10
                    Text { x: 24; y: 14; width: 500; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(36); font.weight: Font.DemiBold
                           text: modelData }
                    Text { x: 24; y: 66; font.family: root.sans; font.pixelSize: root.fs(20); color: "#555"
                           text: root.t("%1 pieces", (sm.sets[modelData] || []).length) }
                    Btn { x: 540; y: 8; width: 130; height: 90; size: 26; label: root.t("Edit"); onClicked: { sm.setName = modelData; sm.mode = "setedit" } }
                    Btn { x: 680; y: 8; width: 130; height: 90; size: 26; label: root.t("Play"); filled: true; onClicked: sm.playSet(modelData) }
                }
            }
        }
        Text {
            visible: Object.keys(sm.sets).length === 0
            y: hd.height + 200; anchors.horizontalCenter: parent.horizontalCenter
            font.family: root.serif; font.pixelSize: root.fs(32); color: "#666"; text: root.t("No set lists yet.")
        }
        Keyboard { id: kb; visible: sm.typingSet
                   onEnter: { var n = kb.text.trim(); sm.typingSet = false; if (n) { sm.sets = SL.addSet(sm.sets, n); sm.saveSets(); sm.setName = n; sm.mode = "setedit" } }
                   onHide: sm.typingSet = false }
        Btn { x: 20; y: 1460; width: 260; label: root.t("‹ Music"); onClicked: { sm.note = ""; sm.mode = "lib" } }
        Btn { x: 300; y: 1460; width: 260; label: root.t("New set"); filled: true; onClicked: { kb.text = ""; sm.typingSet = true } }
        Text { visible: sm.note !== ""; x: 20; y: 1340; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(28); color: "#a33"; text: sm.note }
    }

    // edit one set: tap a piece to add or remove it
    Item {
        anchors.fill: parent
        visible: sm.mode === "setedit"
        Text {
            y: hd.height + 14; anchors.left: parent.left; anchors.leftMargin: 20; anchors.right: parent.right; anchors.rightMargin: 20
            wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(26); color: "#444"
            text: root.t("Tap a piece to add it to this set (tap again to take it out). Use Up and Down to change the order.")
        }
        Column {
            x: 20; y: hd.height + 110; spacing: 12
            Repeater {
                model: sm.files.slice(sm.libPage * 6, sm.libPage * 6 + 6)
                Rectangle {
                    readonly property int slot: sm.setPos(modelData)
                    width: 818; height: 110; color: slot >= 0 ? "#d6eedc" : "white"; border.width: 3; border.color: "black"; radius: 10
                    Text { x: 24; y: 14; width: 520; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
                           text: SL.title(modelData) }
                    Text { x: 24; y: 64; font.family: root.sans; font.pixelSize: root.fs(22); color: "#333"
                           text: slot >= 0 ? root.t("In the set, position %1", slot + 1) : root.t("Not in this set") }
                    Btn { x: 540; y: 10; width: 120; height: 90; size: 26; label: root.t("Up"); visible: slot > 0; onClicked: sm.sets = SL.moveInSet(sm.sets, sm.setName, slot, -1) }
                    Btn { x: 670; y: 10; width: 130; height: 90; size: 26; label: root.t("Down"); visible: slot >= 0 && slot < (sm.sets[sm.setName] || []).length - 1
                          onClicked: sm.sets = SL.moveInSet(sm.sets, sm.setName, slot, 1) }
                    MouseArea { x: 0; y: 0; width: 520; height: parent.height; onClicked: sm.toggle(modelData) }
                }
            }
        }
        Btn { x: 20; y: 1460; width: 200; label: root.t("‹ Sets"); onClicked: { sm.saveSets(); sm.mode = "sets" } }
        Btn { x: 240; y: 1460; width: 200; label: root.t("Play"); filled: true; onClicked: sm.playSet(sm.setName) }
        Btn { id: delBtn; property bool armed: false; x: 540; y: 1460; width: 200; label: armed ? root.t("Sure?") : root.t("Delete"); dim: !armed; filled: armed
              onClicked: { if (!armed) { armed = true; delT.restart(); return } armed = false; sm.sets = SL.removeSet(sm.sets, sm.setName); sm.saveSets(); sm.mode = "sets" } }
        Timer { id: delT; interval: 3000; onTriggered: delBtn.armed = false }
        Btn { visible: sm.files.length > 6 && sm.libPage > 0; x: 20; y: 1340; label: root.t("‹ Prev"); onClicked: sm.libPage-- }
        Btn { visible: sm.files.length > 6 && (sm.libPage + 1) * 6 < sm.files.length; x: 638; y: 1340; label: root.t("Next ›"); onClicked: sm.libPage++ }
        Text { visible: sm.note !== ""; x: 20; y: 1270; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(28); color: "#a33"; text: sm.note }
    }

    // viewer
    Rectangle { visible: sm.mode === "read"; anchors.fill: parent; color: "white" }
    Item {
        id: view
        visible: sm.mode === "read"
        x: 0; y: 0; width: sm.viewW; height: sm.screenH
        clip: true
        // whole page: fitted into the screen
        Image {
            id: pageA
            visible: sm.viewMode === "page"
            anchors.fill: parent
            source: sm.viewMode === "page" ? sm.srcOf(sm.pg) : ""
            asynchronous: true; fillMode: Image.PreserveAspectFit; sourceSize.width: 1400
            onStatusChanged: if (status === Image.Ready) { var r = {}, k; for (k in sm.ratios) r[k] = sm.ratios[k]; r[sm.pg] = implicitHeight / implicitWidth; sm.ratios = r }
        }
        // fit width: the page at screen width, shown one screen-high piece at a time
        Image {
            id: pageW
            visible: sm.viewMode === "width"
            width: sm.viewW
            height: width * sm.ratioOf(sm.pg)
            y: -sm.part * sm.screenH
            source: sm.viewMode === "width" ? sm.srcOf(sm.pg) : ""
            asynchronous: true; fillMode: Image.Stretch; sourceSize.width: 1400
            onStatusChanged: if (status === Image.Ready) { var r = {}, k; for (k in sm.ratios) r[k] = sm.ratios[k]; r[sm.pg] = implicitHeight / implicitWidth; sm.ratios = r }
        }
        // two facing pages: the page on screen and the next one
        Image {
            visible: sm.viewMode === "two"
            x: 0; y: 0; width: sm.viewW / 2 - 4; height: sm.screenH
            source: sm.viewMode === "two" ? sm.srcOf(sm.pg) : ""
            asynchronous: true; fillMode: Image.PreserveAspectFit; sourceSize.width: 1000
        }
        Rectangle { visible: sm.viewMode === "two"; x: sm.viewW / 2 - 2; y: 0; width: 4; height: sm.screenH; color: "#888" }
        Image {
            visible: sm.viewMode === "two"
            x: sm.viewW / 2 + 2; y: 0; width: sm.viewW / 2 - 4; height: sm.screenH
            source: sm.viewMode === "two" ? sm.srcOf(sm.pg + 1) : ""
            asynchronous: true; fillMode: Image.PreserveAspectFit; sourceSize.width: 1000
        }
        Text {
            anchors.centerIn: parent; visible: sm.srcOf(sm.pg) === "" && sm.mode === "read"
            font.family: root.serif; font.pixelSize: root.fs(36); color: "#666"
            text: sm.note !== "" ? sm.note : root.t("Opening…")
        }
        MouseArea { anchors.fill: parent; onClicked: (m) => sm.tapTurn(m.x) }
    }
    Row {
        visible: sm.mode === "read"
        x: 20; y: 1440; spacing: 12
        Btn { width: 200; height: 96; size: 26; label: sm.playing ? root.t("‹ Set") : root.t("‹ Music")
              onClicked: { if (sm.playing) { sm.mode = "sets"; sm.playing = ""; sm.playList = [] } else sm.mode = "lib" } }
        Btn { width: 300; height: 96; size: 26; label: root.t("View: %1", root.t(SL.MODE_LABEL[sm.viewMode])); onClicked: sm.changeView() }
        Btn { width: 200; height: 96; size: 26; label: root.t("Next piece ›"); visible: sm.playing !== ""
              enabled: sm.playIdx < sm.playList.length - 1; onClicked: sm.nextPiece(1) }
    }
    Text {
        visible: sm.mode === "read" && sm.playing !== ""
        x: 20; y: 1380; width: 818; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(22); color: "#444"
        text: root.t("Piece %1 of %2 in %3. Turn pages with the keys or a foot pedal.", sm.playIdx + 1, sm.playList.length, sm.playing)
    }
}
