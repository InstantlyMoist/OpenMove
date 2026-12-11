import QtQuick
Item {
    id: cu
    readonly property var list: ["EUR", "USD", "GBP", "CHF", "JPY", "CNY", "SEK", "NOK", "DKK", "PLN", "TRY", "AUD", "CAD"]
    property string from: "EUR"
    readonly property var rates: { var r = feed.data && feed.data.rates ? JSON.parse(JSON.stringify(feed.data.rates)) : {}; r.EUR = 1; return r }
    readonly property real amount: pad.value === "" || pad.value === "." ? 0 : parseFloat(pad.value)
    function conv(to) { if (!rates[from] || !rates[to]) return "–"; var v = amount / rates[from] * rates[to]; return v.toLocaleString(Qt.locale(), "f", v >= 1000 ? 0 : 2) }
    Net { id: feed; url: "https://api.frankfurter.dev/v1/latest?from=EUR"; cacheName: "currency" }
    Component.onCompleted: feed.load()
    AppHeader { id: hd; title: root.t("Currency"); note: feed.data ? root.t("ECB %1", feed.data.date) : "" }
    Flow {
        id: pick; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; spacing: 8
        Repeater { model: cu.list
            Btn { width: 118; height: 64; size: 22; label: modelData; filled: cu.from === modelData; onClicked: cu.from = modelData } }
    }
    Rectangle {
        id: display; anchors.top: pick.bottom; anchors.topMargin: 14; width: 858; height: 120; radius: 14; border.width: 3
        Serif { anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: 24
                text: (pad.value || "0") + " " + cu.from; font.pixelSize: root.fs(76); font.weight: Font.DemiBold }
    }
    Grid {
        anchors.top: display.bottom; anchors.topMargin: 12; columns: 2; columnSpacing: 40
        Repeater { model: cu.list.filter(function(c) { return c !== cu.from })
            Item { width: 409; height: 58
                   Rectangle { width: parent.width; height: 1; color: "#ddd" }
                   Caps { anchors.verticalCenter: parent.verticalCenter; text: modelData; color: "#777" }
                   Serif { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: cu.conv(modelData); font.pixelSize: root.fs(36) } } }
    }
    NumPad { id: pad; value: "100"; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; keyW: 270; keyH: 80 }
}
