import QtQuick
// tiny JSON fetcher with an on-disk cache so pages show something offline
QtObject {
    id: net
    property string url
    property string cacheName
    property var data: null
    property string status: "loading"
    signal loaded
    property int reqId: 0
    function load() {
        if (net.data === null && net.cacheName) { try { var c = JSON.parse(sys.readData(net.cacheName) || "null"); if (c) { net.data = c; net.status = "cached" } } catch (e) {} }
        var x = new XMLHttpRequest(), id = ++net.reqId
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE || id !== net.reqId) return   // a newer load() replaced this one
            if (x.status === 200) {
                try { net.data = JSON.parse(x.responseText); net.status = "ok"; if (net.cacheName) sys.writeData(net.cacheName, x.responseText); net.loaded() } catch (e) { net.status = net.data ? "cached" : "error" }
            } else net.status = net.data ? "cached" : "error"
        }
        x.open("GET", net.url); x.setRequestHeader("Api-User-Agent", "rmshell/1.0"); x.send()
    }
}
