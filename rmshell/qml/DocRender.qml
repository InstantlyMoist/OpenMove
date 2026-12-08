import QtQuick
import Rmshell 1.0
// Runs the rmdoc helper (rmdoc/rmdoc: bsdtar and mutool) one job at a time for the Comics and Sheet Music apps.
//   doc.pages(file, cb)            cb(keys): the page keys of an archive (image names) or PDF (1..N); [] on failure
//   doc.page(file, key, px, cb)    cb(path): the page as an image file (PDF: PNG <px> wide); "" on failure
//   doc.helperOk                   false when the helper is not installed in <home>/rmdoc
//   doc.clear()                    drop jobs that are waiting (not the one running)
// Results come back in order; `front` puts a job ahead of the waiting ones (the page on screen).
// Callers compare a token before they show a result, since a page the reader already left still arrives.
Item {
    id: dr
    visible: false
    DocPaths { id: dp }
    readonly property bool helperOk: sys.fileExists(dp.rmdoc)
    property var queue: []
    property var job: null
    property var out: []
    LineProcess {
        id: lp
        onLine: (t) => { if (dr.job) dr.out.push(t) }
        onFinished: (code) => {
            var j = dr.job, lines = dr.out
            dr.job = null; dr.out = []
            if (j && j.cb) {
                if (j.kind === "pages") j.cb(code === 0 ? lines.filter(function (l) { return l.length > 0 }) : [])
                else j.cb(code === 0 && lines.length ? lines[lines.length - 1] : "")
            }
            dr.pump()
        }
    }
    function run(args, kind, cb, front) {
        var j = { args: args, kind: kind, cb: cb }
        if (front) queue.unshift(j); else queue.push(j)
        pump()
    }
    function pump() {
        if (job !== null || lp.running || queue.length === 0) return
        var j = queue.shift()
        job = j; out = []
        if (!helperOk || !lp.start("/bin/sh", [dp.rmdoc].concat(j.args))) {
            if (job !== j) return                 // onFinished already answered this job and moved on
            job = null
            if (j.cb) j.cb(j.kind === "pages" ? [] : "")
            pump()
        }
    }
    function pages(file, cb) { run(["list", file], "pages", cb, false) }
    function page(file, key, px, cb, front) { run(["page", file, String(key), String(px)], "page", cb, front === true) }
    function clear() { queue.length = 0 }
}
