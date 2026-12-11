import QtQuick
Item {
    id: lib
    property var items: notes.list()
    property int pageNo: 0
    property string confirmDelete: ""
    readonly property int perPage: 6
    readonly property int pages: Math.max(1, Math.ceil(items.length / perPage))
    Header { id: nh; title: root.t("Notes") }
    Row {
        id: newRow
        anchors.top: nh.bottom; anchors.topMargin: 18; spacing: 16
        Text { text: root.t("New"); font.family: root.sans; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; width: 86; anchors.verticalCenter: parent.verticalCenter }
        Repeater {
            model: [[root.t("Blank"), "blank"], [root.t("Lined"), "lined"], [root.t("Grid"), "grid"], [root.t("Dots"), "dots"]]
            Button { width: 168; height: 86; size: 30; filled: true; label: modelData[0]
                     onClicked: root.openNote(notes.create(modelData[1])) }
        }
    }
    Text {
        anchors.top: newRow.bottom; anchors.topMargin: 60; width: parent.width
        visible: lib.items.length === 0; wrapMode: Text.WordWrap
        text: root.t("No notes yet. Pick a paper above and start writing with the pen.")
        font.family: root.serif; font.pixelSize: root.fs(40); color: "#444"
    }
    Grid {
        anchors.top: newRow.bottom; anchors.topMargin: 30
        columns: 3; spacing: 21
        Repeater {
            model: lib.items.slice(lib.pageNo * lib.perPage, (lib.pageNo + 1) * lib.perPage)
            Rectangle {
                width: 272; height: 560; radius: 14
                border.color: "black"; border.width: 3
                Rectangle {
                    id: paper
                    x: 14; y: 14; width: 244; height: 434
                    border.color: "#999"; border.width: 1
                    Image {
                        anchors.fill: parent; anchors.margins: 1
                        source: modelData.thumb; cache: false; asynchronous: true; sourceSize: Qt.size(244, 434)
                        fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignTop
                        visible: modelData.thumb !== ""
                    }
                }
                Column {
                    anchors.top: paper.bottom; anchors.topMargin: 12; x: 16; spacing: 2
                    Text { text: modelData.title; font.family: root.serif; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; width: 240; elide: Text.ElideRight }
                    Text { text: (modelData.pages === 1 ? root.t("1 page") : root.t("%1 pages", modelData.pages)) + " · " + root.ago(modelData.modified)
                           font.family: root.sans; font.pixelSize: root.fs(20); color: "#555" }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.openNote(modelData.id)
                    onPressAndHold: lib.confirmDelete = modelData.id
                }
                Rectangle {                         // long-press: delete?
                    anchors.fill: parent; radius: 14; color: "white"
                    border.color: "black"; border.width: 3
                    visible: lib.confirmDelete === modelData.id
                    Column {
                        anchors.centerIn: parent; spacing: 20
                        Text { text: root.t("Delete this note?"); font.family: root.serif; font.pixelSize: root.fs(34); anchors.horizontalCenter: parent.horizontalCenter }
                        Button { width: 220; filled: true; label: root.t("Delete"); anchors.horizontalCenter: parent.horizontalCenter
                                 onClicked: { notes.remove(modelData.id); lib.confirmDelete = ""; lib.items = notes.list(); lib.pageNo = Math.min(lib.pageNo, lib.pages - 1) } }
                        Button { width: 220; label: root.t("Keep"); anchors.horizontalCenter: parent.horizontalCenter; onClicked: lib.confirmDelete = "" }
                    }
                }
            }
        }
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 22
        visible: lib.pages > 1
        Button { label: root.t("‹ Prev"); width: 260; onClicked: lib.pageNo = Math.max(0, lib.pageNo - 1) }
        Text { text: (lib.pageNo + 1) + " / " + lib.pages; font.family: root.sans; font.pixelSize: root.fs(32); width: 294; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter }
        Button { label: root.t("Next ›"); width: 260; onClicked: lib.pageNo = Math.min(lib.pages - 1, lib.pageNo + 1) }
    }
    Text {
        anchors.bottom: parent.bottom; anchors.bottomMargin: lib.pages > 1 ? 110 : 0
        text: root.t("Hold a note to delete it"); font.family: root.sans; font.pixelSize: root.fs(22); color: "#777"
        visible: lib.items.length > 0
    }
}
