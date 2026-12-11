import QtQuick
import "GraphMath.js" as Gm
Item {
    id: gr
    property var fns: ["x^2-2", "sin(x)", ""]
    property int active: 0
    property real cx: 0
    property real cy: 0
    property real span: 20                      // x-range shown, in units
    property real traceX: NaN
    property int traceFn: -1
    property var hidden: [false, false, false]
    readonly property var colors: [root.accent, root.blue, root.green]
    readonly property var parsed: [Gm.parse(fns[0]), Gm.parse(fns[1]), Gm.parse(fns[2])]
    readonly property real pw: 858
    readonly property real ph: 540
    readonly property real ySpan: span * ph / pw
    function save() { sys.writeData("graph", JSON.stringify({ f: fns, cx: cx, cy: cy, s: span, h: hidden, a: active })) }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("graph") || "{}")
              if (o.f && o.f.length === 3) fns = o.f
              if (o.s > 0) { span = o.s; cx = o.cx; cy = o.cy }
              if (o.h && o.h.length === 3) hidden = o.h
              if (o.a >= 0 && o.a < 3) active = o.a } catch (e) { }
    }
    onParsedChanged: { traceX = NaN; plot.requestPaint() }
    onSpanChanged: plot.requestPaint()
    onCxChanged: plot.requestPaint()
    onCyChanged: plot.requestPaint()
    onHiddenChanged: plot.requestPaint()
    onTraceXChanged: plot.requestPaint()
    function setFn(i, s) { var a = fns.slice(); a[i] = s; fns = a; save() }
    function press(k) {
        var s = fns[active]
        if (k === "bs") s = s.replace(/(sin|cos|tan|sqrt|abs|log|ln|exp)\($/, "").length < s.length ? s.replace(/(sin|cos|tan|sqrt|abs|log|ln|exp)\($/, "") : s.slice(0, -1)
        else if (k === "clr") s = ""
        else if (s.length < 40) s += k
        setFn(active, s)
    }
    function zoom(f) { span = Math.max(0.01, Math.min(20000, span * f)); save() }
    function pan(dx, dy) { cx += dx * span; cy += dy * ySpan; save() }
    function home() { cx = 0; cy = 0; span = 20; traceX = NaN; save() }
    function evalAt(i, x) { var p = parsed[i]; if (!p.f) return NaN; var v = p.f(x); return typeof v === "number" ? v : NaN }
    function tap(mx, my) {
        var x = cx - span / 2 + mx / pw * span, best = -1, bd = 1e9
        for (var i = 0; i < 3; i++) {
            if (hidden[i]) continue
            var v = evalAt(i, x)
            if (!isFinite(v)) continue
            var d = Math.abs((cy + ySpan / 2 - v) / ySpan * ph - my)
            if (d < bd) { bd = d; best = i }
        }
        if (best < 0) { traceX = NaN; traceFn = -1; return }
        traceFn = best; active = best; traceX = x
    }
    readonly property string readout: {
        if (parsed[active].err) return "y" + (active + 1) + ": " + root.t(parsed[active].err)
        if (isNaN(traceX) || traceFn < 0) return root.t("Tap the graph to trace a curve")
        var v = evalAt(traceFn, traceX)
        return "y" + (traceFn + 1) + ":  x = " + Gm.fmt(traceX) + ",  y = " + Gm.fmt(v)
    }

    AppHeader { id: hd; title: root.t("Graph"); note: "y = f(x)" }

    Canvas {
        id: plot
        anchors.top: hd.bottom; anchors.topMargin: 8
        width: gr.pw; height: gr.ph
        onPaint: {
            var c = getContext("2d"); c.reset()
            var W = width, H = height, xs = gr.span, ys = gr.ySpan
            var x0 = gr.cx - xs / 2, y1 = gr.cy + ys / 2
            var px = function (x) { return (x - x0) / xs * W }
            var py = function (y) { return (y1 - y) / ys * H }
            c.fillStyle = "white"; c.fillRect(0, 0, W, H)
            // grid
            var step = Gm.niceStep(xs), ystep = Gm.niceStep(ys)
            c.lineWidth = 1; c.strokeStyle = "#d4d4d4"; c.fillStyle = "#444"; c.font = "20px '" + root.sans + "'"
            c.beginPath()
            for (var gx = Math.ceil(x0 / step) * step; gx <= x0 + xs; gx += step) { c.moveTo(Math.round(px(gx)) + 0.5, 0); c.lineTo(Math.round(px(gx)) + 0.5, H) }
            for (var gy = Math.ceil((y1 - ys) / ystep) * ystep; gy <= y1; gy += ystep) { c.moveTo(0, Math.round(py(gy)) + 0.5); c.lineTo(W, Math.round(py(gy)) + 0.5) }
            c.stroke()
            // axes
            var ax = Math.min(Math.max(px(0), 0), W), ay = Math.min(Math.max(py(0), 0), H)
            c.lineWidth = 3; c.strokeStyle = "black"; c.beginPath()
            c.moveTo(ax, 0); c.lineTo(ax, H); c.moveTo(0, ay); c.lineTo(W, ay); c.stroke()
            // labels
            var ly = Math.min(Math.max(ay + 18, 18), H - 4)
            for (gx = Math.ceil(x0 / step) * step; gx <= x0 + xs; gx += step) {
                if (Math.abs(gx) < step / 2) continue
                var lx = px(gx); c.fillText(Gm.fmt(Math.round(gx / step * 1e6) / 1e6 * step), Math.min(lx + 3, W - 50), ly)
            }
            var lxx = ax > W - 70 ? ax - 66 : ax + 5
            for (gy = Math.ceil((y1 - ys) / ystep) * ystep; gy <= y1; gy += ystep) {
                if (Math.abs(gy) < ystep / 2) continue
                c.fillText(Gm.fmt(Math.round(gy / ystep * 1e6) / 1e6 * ystep), lxx, py(gy) - 4)
            }
            // curves
            c.lineWidth = 4; c.lineJoin = "round"
            for (var i = 0; i < 3; i++) {
                if (gr.hidden[i] || !gr.parsed[i].f) continue
                var f = gr.parsed[i].f
                c.strokeStyle = gr.colors[i]; c.beginPath()
                var prev = NaN, started = false
                for (var sx = 0; sx <= W; sx += 2) {
                    var v = f(x0 + sx / W * xs), sy = py(v)
                    if (typeof v !== "number" || !isFinite(sy)) { prev = NaN; started = false; continue }
                    sy = Math.max(-5000, Math.min(5000, sy))
                    if (started && Math.abs(sy - prev) < H * 1.5) c.lineTo(sx, sy); else c.moveTo(sx, sy)
                    started = true; prev = sy
                }
                c.stroke()
            }
            // trace marker
            if (!isNaN(gr.traceX) && gr.traceFn >= 0) {
                var tv = gr.evalAt(gr.traceFn, gr.traceX), tx = px(gr.traceX), ty = py(tv)
                if (isFinite(ty)) {
                    c.lineWidth = 1.5; c.strokeStyle = "#555"; c.setLineDash([6, 6]); c.beginPath()
                    c.moveTo(tx, 0); c.lineTo(tx, H); c.moveTo(0, ty); c.lineTo(W, ty); c.stroke(); c.setLineDash([])
                    c.fillStyle = "white"; c.strokeStyle = gr.colors[gr.traceFn]; c.lineWidth = 5
                    c.beginPath(); c.arc(tx, ty, 11, 0, 2 * Math.PI); c.fill(); c.stroke()
                }
            }
            c.lineWidth = 3; c.strokeStyle = "black"; c.strokeRect(1.5, 1.5, W - 3, H - 3)
        }
        MouseArea { anchors.fill: parent; onClicked: gr.tap(mouse.x, mouse.y) }
    }

    Column {
        id: rows
        anchors.top: plot.bottom; anchors.topMargin: 8
        spacing: 6
        Repeater { model: 3
            Rectangle {
                readonly property int fi: index
                readonly property bool sel: gr.active === fi
                width: 858; height: 62; radius: 12
                color: sel ? "#f2f2f2" : "white"; border.width: sel ? 4 : 2; border.color: gr.hidden[fi] ? "#bbb" : gr.colors[fi]
                Text { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "y" + (fi + 1) + " ="; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.Bold; color: gr.colors[fi] }
                Text { x: 106; width: 600; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideLeft
                       text: gr.fns[fi] === "" ? (sel ? root.t("type with the keypad") : "") : gr.fns[fi].replace(/\*/g, "×")
                       font.family: root.serif; font.pixelSize: root.fs(40); color: gr.fns[fi] === "" ? "#aaa" : (gr.hidden[fi] ? "#aaa" : "black") }
                Text { visible: gr.parsed[fi].err !== ""; anchors.right: parent.right; anchors.rightMargin: 120; anchors.verticalCenter: parent.verticalCenter
                       text: "!"; font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.Bold; color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: { gr.active = fi; gr.save() } }
                Btn { anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; width: 100; height: 50; size: 22
                      label: gr.hidden[fi] ? root.t("show") : root.t("hide"); dim: gr.hidden[fi]
                      onClicked: { var a = gr.hidden.slice(); a[fi] = !a[fi]; gr.hidden = a; gr.save() } }
            }
        }
    }
    Text { id: ro; anchors.top: rows.bottom; anchors.topMargin: 6; width: 858; height: 40; verticalAlignment: Text.AlignVCenter
           text: gr.readout; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold
           color: gr.parsed[gr.active].err ? root.accent : "black" }

    Row {
        id: nav
        anchors.top: ro.bottom; anchors.topMargin: 4; spacing: 7
        Repeater { model: ["←", "→", "↑", "↓", "+", "−", "home"]
            Btn { width: 116; height: 74; size: modelData === "home" ? 24 : 40; label: modelData === "home" ? root.t("home") : modelData; filled: modelData === "+" || modelData === "−"
                  onClicked: { if (modelData === "←") gr.pan(-0.25, 0); else if (modelData === "→") gr.pan(0.25, 0)
                               else if (modelData === "↑") gr.pan(0, 0.25); else if (modelData === "↓") gr.pan(0, -0.25)
                               else if (modelData === "+") gr.zoom(0.6); else if (modelData === "−") gr.zoom(1 / 0.6); else gr.home() } } }
    }
    Grid {
        anchors.top: nav.bottom; anchors.topMargin: 7
        columns: 7; spacing: 7
        Repeater {
            model: [["7", "7"], ["8", "8"], ["9", "9"], ["(", "("], [")", ")"], ["⌫", "bs"], ["C", "clr"],
                    ["4", "4"], ["5", "5"], ["6", "6"], ["×", "*"], ["÷", "/"], ["^", "^"], ["x", "x"],
                    ["1", "1"], ["2", "2"], ["3", "3"], ["+", "+"], ["−", "-"], ["π", "pi"], ["e", "e"],
                    ["0", "0"], [".", "."], ["sin", "sin("], ["cos", "cos("], ["tan", "tan("], ["√", "sqrt("], ["abs", "abs("],
                    ["ln", "ln("], ["log", "log("], ["exp", "exp("], ["x²", "^2"], ["1/x", "1/"], ["−x", "-x"], ["x³", "^3"]]
            Btn { width: 116; height: 70; size: modelData[0].length > 2 ? 26 : 34
                  label: modelData[0]; filled: modelData[1] === "clr"
                  onClicked: gr.press(modelData[1]) }
        }
    }
}
