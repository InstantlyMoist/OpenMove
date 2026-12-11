import QtQuick
// One block of a Browser page (heading, paragraph, list item, picture, form field, search result ...).
// `b` is a block from browser.cpp / browserparse.cpp; `owner` is Browser.qml (font size, form values, actions).
Item {
    id: bl
    property var b
    property var owner
    readonly property string ty: b.type
    readonly property real fs: owner.fontSize
    readonly property bool isText: ty === "p" || ty === "h1" || ty === "h2" || ty === "h3" || ty === "li" || ty === "quote" || ty === "pre" || ty === "tr" || ty === "note"
    readonly property bool plain: ty === "pre" || ty === "note"
    readonly property int ind: Math.round((b.indent || 0) * 34) + (ty === "quote" ? 30 : 0)
    readonly property var sp: spec(ty)
    readonly property var imgInfo: ty === "img" ? owner.imgFiles[b.src] : undefined
    readonly property bool imgOk: imgInfo !== undefined && imgInfo !== null && imgInfo.path !== ""
    readonly property string kind: b.kind || ""
    readonly property bool textKind: ty === "field" && kind !== "checkbox" && kind !== "radio" && kind !== "select" && kind !== "submit"
    readonly property var val: ty === "field" && owner.formVals[b.form] ? owner.formVals[b.form][b.fi] : undefined
    width: 858

    function spec(t) {
        var f = fs
        if (t === "h1") return { px: f * 1.5, lh: Math.round(f * 1.5 * 1.2), gap: Math.round(f * 0.9), bold: true, fam: root.serif }
        if (t === "h2") return { px: f * 1.25, lh: Math.round(f * 1.25 * 1.22), gap: Math.round(f * 0.85), bold: true, fam: root.serif }
        if (t === "h3") return { px: f * 1.08, lh: Math.round(f * 1.08 * 1.25), gap: Math.round(f * 0.6), bold: true, fam: root.serif }
        if (t === "li") return { px: f, lh: Math.round(f * 1.36), gap: Math.round(f * 0.18), bold: false, fam: root.serif }
        if (t === "pre") return { px: f * 0.78, lh: Math.round(f * 1.12), gap: Math.round(f * 0.5), bold: false, fam: "monospace" }
        if (t === "tr") return { px: f * 0.88, lh: Math.round(f * 1.3), gap: Math.round(f * 0.14), bold: false, fam: root.serif }
        if (t === "note") return { px: f * 0.9, lh: Math.round(f * 1.3), gap: Math.round(f * 0.55), bold: false, fam: root.sans }
        return { px: f, lh: Math.round(f * 1.38), gap: Math.round(f * 0.55), bold: false, fam: root.serif }
    }
    readonly property int fieldLabelH: ty === "field" && (b.label || "") !== "" && (textKind || kind === "select") ? 34 : 0

    // text blocks
    Rectangle { visible: bl.ty === "quote"; x: 0; y: bl.sp.gap; width: 4; height: t.height; color: "#777" }
    Text {
        id: t
        visible: bl.isText
        x: bl.ind; y: bl.sp.gap; width: 858 - bl.ind
        text: bl.isText ? b.text : ""
        textFormat: bl.plain ? Text.PlainText : Text.StyledText
        wrapMode: bl.ty === "pre" ? Text.WrapAnywhere : Text.Wrap
        font.family: bl.sp.fam; font.pixelSize: root.fs(Math.round(bl.sp.px)); font.weight: bl.sp.bold ? Font.DemiBold : Font.Normal
        font.italic: bl.ty === "quote"
        lineHeightMode: Text.FixedHeight; lineHeight: bl.sp.lh
        linkColor: root.blue
        color: bl.ty === "note" ? "#444" : "black"
    }
    // rule
    Rectangle { visible: bl.ty === "hr"; y: 16; width: 858; height: 3; color: "black" }
    // picture (or its description while off or loading)
    Image {
        id: im
        visible: bl.imgOk
        y: 10; asynchronous: true; cache: false; sourceSize.width: 858   // implicit size is the decoded size (never above the native one)
        source: bl.imgOk ? "file://" + bl.imgInfo.path : ""
        readonly property real sc: implicitWidth > 0 && implicitHeight > 0 ? Math.min(1, 858 / implicitWidth, (owner.pageH - 30) / implicitHeight) : 1
        width: implicitWidth * sc; height: implicitHeight * sc
        fillMode: Image.PreserveAspectFit
    }
    Text {
        visible: bl.ty === "img" && !bl.imgOk && (b.text || "").length >= 6
        y: 6; width: 858; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
        text: root.t("[Image: %1]", b.text || ""); font.family: root.sans; font.pixelSize: root.fs(Math.round(bl.fs * 0.72)); color: "#666"
        lineHeightMode: Text.FixedHeight; lineHeight: Math.round(bl.fs * 1.0)
    }
    // search result
    Text { id: rt; visible: bl.ty === "res"; y: Math.round(bl.fs * 0.6); width: 858; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
           text: bl.ty === "res" ? b.text : ""; textFormat: Text.PlainText; font.family: root.serif; font.pixelSize: root.fs(Math.round(bl.fs * 1.1)); font.weight: Font.DemiBold
           lineHeightMode: Text.FixedHeight; lineHeight: Math.round(bl.fs * 1.3) }
    Text { id: rh; visible: bl.ty === "res"; y: rt.y + rt.height + 2; width: 858; elide: Text.ElideRight; textFormat: Text.PlainText
           text: bl.ty === "res" ? (b.host || "").toUpperCase() : ""; font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 2.5; color: root.blue }
    Text { id: rs; visible: bl.ty === "res" && (b.sub || "") !== ""; y: rh.y + rh.height + 4; width: 858; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; textFormat: Text.PlainText
           text: bl.ty === "res" ? (b.sub || "") : ""; font.family: root.sans; font.pixelSize: root.fs(Math.round(bl.fs * 0.74)); color: "#444"
           lineHeightMode: Text.FixedHeight; lineHeight: Math.round(bl.fs * 1.12) }

    // form fields
    Text { visible: bl.fieldLabelH > 0; y: bl.sp.gap; width: 858; elide: Text.ElideRight; textFormat: Text.PlainText
           text: b.label || ""; font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold; color: "#444" }
    Rectangle {
        visible: bl.textKind || bl.kind === "select"
        y: bl.sp.gap + bl.fieldLabelH; width: 858; height: 80; radius: 14; border.width: 3; border.color: "black"; color: "white"
        Text {
            x: 20; width: parent.width - (bl.kind === "select" ? 170 : 40); anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
            textFormat: Text.PlainText; font.family: root.sans; font.pixelSize: root.fs(30)
            readonly property string shown: bl.kind === "select" ? bl.selText() : (bl.val === undefined ? "" : String(bl.val))
            text: shown !== "" ? (bl.kind === "password" ? "•".repeat(shown.length) : shown) : (b.hint || "")
            color: shown !== "" ? "black" : "#999"
        }
        Text { visible: bl.kind === "select"; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter
               text: root.t("Change ›"); font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold; color: "#555" }
    }
    Rectangle {          // checkbox / radio
        visible: bl.kind === "checkbox" || bl.kind === "radio"
        y: bl.sp.gap; width: 52; height: 52; radius: bl.kind === "radio" ? 26 : 8; border.width: 3; border.color: "black"; color: "white"
        Rectangle { visible: bl.val === true; anchors.centerIn: parent; width: 28; height: 28; radius: bl.kind === "radio" ? 14 : 3; color: "black" }
    }
    Text { id: cl; visible: bl.kind === "checkbox" || bl.kind === "radio"; x: 76; y: bl.sp.gap - 1; width: 782; wrapMode: Text.Wrap; textFormat: Text.PlainText
           text: b.label || ""; font.family: root.serif; font.pixelSize: root.fs(Math.round(bl.fs)); lineHeightMode: Text.FixedHeight; lineHeight: Math.round(bl.fs * 1.3) }
    Rectangle {
        visible: bl.kind === "submit"
        y: bl.sp.gap; width: 858; height: 84; radius: 14; color: "black"
        Text { anchors.centerIn: parent; width: parent.width - 40; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; textFormat: Text.PlainText
               text: b.label || root.t("Submit"); font.family: root.sans; font.pixelSize: root.fs(32); font.weight: Font.DemiBold; color: "white" }
    }

    readonly property int fieldH: kind === "submit" ? 84 : (kind === "checkbox" || kind === "radio") ? Math.max(56, Math.ceil(cl.height) + 6) : 80 + fieldLabelH
    height: ty === "field" ? sp.gap + fieldH + 6
          : isText ? sp.gap + t.height
          : ty === "hr" ? 35
          : ty === "img" ? (imgOk ? im.height + 26 : (b.text || "").length >= 6 ? Math.round(fs * 1.0) * 2 + 12 : 0)
          : ty === "res" ? rs.y + (rs.visible ? rs.height : 0) + 8
          : 0
    visible: height > 0

    function selText() {
        var o = b.options || [], v = val
        for (var i = 0; i < o.length; i++) if (o[i].v === v) return o[i].t
        return o.length ? o[0].t : ""
    }
    // [[top, bottom], ...] of the lines inside this block, relative to it (pages never cut a line)
    function lineList() {
        if (isText) {
            var n = Math.max(1, Math.round(t.height / sp.lh)), a = []
            for (var i = 0; i < n; i++) a.push([sp.gap + i * sp.lh, sp.gap + (i + 1) * sp.lh])
            return a
        }
        return [[ty === "field" || ty === "res" ? sp.gap || Math.round(fs * 0.5) : 0, height]]
    }
    // a tap (or lng press) at px, py inside this block
    function tap(px, py, lng) {
        if (isText) {
            var l = t.linkAt(px - t.x, py - t.y)
            if (l && l.charAt(0) === "L") owner.openLink(owner.doc.links[parseInt(l.slice(1))], lng)
        } else if (ty === "res") owner.openLink(b.href, lng)
        else if (ty === "field" && !lng) {
            if (textKind) owner.editField(b)
            else if (kind === "checkbox") owner.toggleCheck(b)
            else if (kind === "radio") owner.pickRadio(b)
            else if (kind === "select") owner.openPicker(b)
            else if (kind === "submit") owner.submitForm(b.form, b.fi)
        }
    }
}
