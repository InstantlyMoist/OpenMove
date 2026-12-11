import QtQuick
import "FractalCore.js" as Fc
Item {
    id: fx
    readonly property int px: 160
    readonly property var juliaSet: [[-0.8, 0.156], [0.285, 0.01], [-0.4, 0.6], [-0.70176, -0.3842], [0.355, 0.355], [-0.123, 0.745]]
    property int mode: 0                         // 0 Mandelbrot, 1 Julia
    property int jIdx: 0
    property var jc: [-0.8, 0.156]
    property var view: ({ cx: -0.5, cy: 0, span: 3.2 })
    property int maxIt: 64
    property int pal: 1
    property var palette: Fc.palette(1)
    property int nextRow: 0
    property bool busy: false
    property var pending: []
    property int shownRow: 0
    property double lastPaint: 0
    property bool wipe: true
    function home() { view = mode === 0 ? { cx: -0.5, cy: 0, span: 3.2 } : { cx: 0, cy: 0, span: 3.2 }; render() }
    function render() { nextRow = 0; shownRow = 0; lastPaint = Date.now(); pending = []; wipe = true; busy = true; cv.requestPaint(); work.restart() }
    function setMode(m) { mode = m; home() }
    function zoomIn(mx, my) { view = Fc.zoomAt(view, mx / 5, my / 5, px, 3); render() }
    function zoomOut() { view = { cx: view.cx, cy: view.cy, span: Math.min(view.span * 2.5, 6) }; render() }
    function save() { sys.writeData("fractals", JSON.stringify({ mode: mode, jIdx: jIdx, jc: jc, view: view, maxIt: maxIt, pal: pal })) }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("fractals") || "null")
            if (o && o.view) { mode = o.mode; jIdx = o.jIdx; jc = o.jc; view = o.view; maxIt = o.maxIt; pal = o.pal; palette = Fc.palette(pal) } } catch (e) {}
        render()
    }
    Timer {
        id: work; interval: 30; repeat: false
        onTriggered: {
            var t0 = Date.now(), out = pending.slice()
            while (nextRow < px && Date.now() - t0 < 120) { out.push({ y: nextRow, s: Fc.row(view, nextRow, px, mode, jc, maxIt, palette) }); nextRow++ }
            pending = out
            var now = Date.now()
            if (nextRow >= px || now - lastPaint > 1500) { lastPaint = now; shownRow = nextRow; cv.requestPaint() }
            if (nextRow < px) work.restart(); else { busy = false; save() }
        }
    }
    AppHeader { id: hd; title: root.t("Fractals"); note: (fx.mode === 0 ? root.t("MANDELBROT") : root.t("JULIA")) + (fx.busy ? " · " + root.t("DRAWING %1%", Math.round(fx.shownRow * 100 / fx.px)) : "") }
    Item {
        id: frame; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
        width: 800; height: 800; clip: true
        Canvas {
            id: cv; width: fx.px; height: fx.px; scale: 5; transformOrigin: Item.TopLeft; smooth: false
            onPaint: {
                var ctx = getContext("2d")
                if (fx.wipe) { ctx.fillStyle = "#ffffff"; ctx.fillRect(0, 0, width, height); fx.wipe = false }
                var q = fx.pending
                for (var i = 0; i < q.length; i++) for (var j = 0; j < q[i].s.length; j++) { var sg = q[i].s[j]; ctx.fillStyle = sg.c; ctx.fillRect(sg.x, q[i].y, sg.w, 1) }
                fx.pending = []
            }
        }
        MouseArea { anchors.fill: parent; onClicked: function(m) { fx.zoomIn(m.x, m.y) } }
    }
    Serif { id: info; anchors.top: frame.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(28); color: "#555"
            text: root.t("Zoom ×%1 · centre %2", (3.2 / fx.view.span).toFixed(1), fx.view.cx.toFixed(5) + (fx.view.cy < 0 ? " − " : " + ") + Math.abs(fx.view.cy).toFixed(5) + "i")
                  + (fx.mode === 1 ? "\nc = " + fx.jc[0] + (fx.jc[1] < 0 ? " − " : " + ") + Math.abs(fx.jc[1]) + "i" : "") ; horizontalAlignment: Text.AlignHCenter }
    Column {
        anchors.top: info.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
        Row { spacing: 8
            Btn { width: 207; label: fx.mode === 0 ? root.t("Julia") : root.t("Mandel"); onClicked: fx.setMode(1 - fx.mode) }
            Btn { width: 207; label: root.t("Zoom out"); onClicked: fx.zoomOut() }
            Btn { width: 207; label: root.t("Reset"); onClicked: fx.home() }
            Btn { width: 207; label: fx.mode === 0 ? root.t("Julia here") : root.t("Next c")
                  onClicked: { if (fx.mode === 0) { fx.jc = [fx.view.cx, fx.view.cy]; fx.mode = 1; fx.home() }
                               else { fx.jIdx = (fx.jIdx + 1) % fx.juliaSet.length; fx.jc = fx.juliaSet[fx.jIdx]; fx.home() } } }
        }
        Row { spacing: 8
            Btn { width: 207; label: root.t("Iter −"); dim: fx.maxIt <= 32; onClicked: if (fx.maxIt > 32) { fx.maxIt /= 2; fx.render() } }
            Btn { width: 207; label: root.t("%1 it", fx.maxIt); dim: true }
            Btn { width: 207; label: root.t("Iter +"); dim: fx.maxIt >= 512; onClicked: if (fx.maxIt < 512) { fx.maxIt *= 2; fx.render() } }
            Btn { width: 207; label: root.t(Fc.NAMES[fx.pal]); onClicked: { fx.pal = (fx.pal + 1) % Fc.NAMES.length; fx.palette = Fc.palette(fx.pal); fx.render() } }
        }
    }
}
