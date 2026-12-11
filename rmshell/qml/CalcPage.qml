import QtQuick
Item {
    id: cp
    property string expr: ""
    property string result: ""
    function press(k) {
        if (k === "C") { expr = ""; result = ""; return }
        if (k === "Del") { expr = expr.slice(0, -1); return }
        if (k === "=") { evaluate(); return }
        if (result !== "" && result !== "error" && expr === "") expr = /[+−×÷]/.test(k) ? result : ""
        expr += k
    }
    function evaluate() {
        var js = expr.replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-")
        if (js.trim() === "") return
        if (!/^[0-9+\-*/(). ]+$/.test(js)) { result = "error"; return }
        js = js.replace(/(^|[^0-9.])0+(?=[0-9])/g, "$1")   // strict mode rejects octal-looking literals such as 05
        try {
            var v = Function('"use strict"; return (' + js + ')')()
            result = (typeof v === "number" && isFinite(v)) ? String(parseFloat(v.toPrecision(12))) : "error"
        } catch (e) { result = "error" }
        expr = ""
    }
    Header { id: ch; title: root.t("Calculator") }
    Rectangle {
        id: display
        anchors.top: ch.bottom; anchors.topMargin: 30
        width: parent.width; height: 260; radius: 18; border.color: "black"; border.width: 4
        Text { anchors.right: parent.right; anchors.rightMargin: 30; anchors.top: parent.top; anchors.topMargin: 24
               text: cp.expr === "" && cp.result !== "" ? "=" : cp.expr; font.family: root.sans; font.pixelSize: root.fs(44); color: "#444"
               width: parent.width - 60; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft }
        Text { anchors.right: parent.right; anchors.rightMargin: 30; anchors.bottom: parent.bottom; anchors.bottomMargin: 18
               text: cp.result === "" ? "0" : cp.result === "error" ? root.t("error") : cp.result; font.family: root.serif; font.pixelSize: root.fs(110); font.weight: Font.DemiBold
               width: parent.width - 60; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft }
    }
    Grid {
        anchors.top: display.bottom; anchors.topMargin: 36
        columns: 4; spacing: 20
        Repeater {
            model: ["C", "(", ")", "÷", "7", "8", "9", "×", "4", "5", "6", "−", "1", "2", "3", "+", "0", ".", "Del", "="]
            Button { width: (858 - 60) / 4; height: 150; size: 56; label: modelData === "Del" ? root.t("Del") : modelData; filled: modelData === "="
                     onClicked: cp.press(modelData) }
        }
    }
}
