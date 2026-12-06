.pragma library
var N = 32
var COLORS = ["#000000", "#444444", "#888888", "#cccccc", "#ffffff", "#d4141c", "#e09a00", "#178a3c", "#1f5fbf", "#f7d0d2", "#fbe8bf", "#cfe0f7"]
// Canvas = string of N*N chars: '.' empty, else base-36 palette index
function blank() { return new Array(N * N + 1).join(".") }
function get(s, i) { return s.charAt(i) }
function put(s, i, ch) { return s.substring(0, i) + ch + s.substring(i + 1) }
function chOf(idx) { return idx < 0 ? "." : idx.toString(36) }
function mirrorCells(x, y, mode) {   // 0 off, 1 left-right, 2 four-way
    var r = [y * N + x]
    if (mode >= 1) r.push(y * N + (N - 1 - x))
    if (mode >= 2) { r.push((N - 1 - y) * N + x); r.push((N - 1 - y) * N + (N - 1 - x)) }
    return r
}
function paint(s, x, y, ch, mode) {
    var cells = mirrorCells(x, y, mode), a = s.split("")
    for (var i = 0; i < cells.length; i++) a[cells[i]] = ch
    return a.join("")
}
function fill(s, x, y, ch) {
    var from = s.charAt(y * N + x)
    if (from === ch) return s
    var a = s.split(""), st = [y * N + x]
    while (st.length) {
        var i = st.pop()
        if (a[i] !== from) continue
        a[i] = ch
        var cx = i % N, cy = Math.floor(i / N)
        if (cx > 0) st.push(i - 1)
        if (cx < N - 1) st.push(i + 1)
        if (cy > 0) st.push(i - N)
        if (cy < N - 1) st.push(i + N)
    }
    return a.join("")
}
function isBlank(s) { return s.split(".").length - 1 === N * N }
