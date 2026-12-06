import QtQuick
// tiny JSON fetcher with an on-disk cache so pages show something offline
QtObject {
    id: net
    property string url
    property string cacheName
    property var data: null
    property string status: "loading"
    signal loaded
    function load() {
        if (data === null && cacheName) { try { var c = JSON.parse(sys.readData(cacheName) || "null"); if (c) { data = c; status = "cached" } } catch (e) {} }
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status === 200) {
                try { data = JSON.parse(x.responseText); status = "ok"; if (cacheName) sys.writeData(cacheName, x.responseText); loaded() } catch (e) { status = data ? "cached" : "error" }
            } else status = data ? "cached" : "error"
        }
        x.open("GET", url); x.setRequestHeader("Api-User-Agent", "rmshell/1.0"); x.send()
    }
}
