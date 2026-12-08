.pragma library
// Comics reader logic (no Qt): file names, page order, manga direction and panel detection.
// Panels: the rendered page is sampled into a small grayscale grid (w x h, 0 = black, 255 = white) and cut
// recursively along the white gutters (XY-cut), then ordered like a reader reads them.

var COMIC_EXT = ["cbz", "cbr", "cb7", "zip", "rar", "7z", "pdf"]
var IMAGE_EXT = ["jpg", "jpeg", "png", "gif", "webp"]

function ext(name) {
    var i = String(name).lastIndexOf(".")
    return i < 0 ? "" : String(name).slice(i + 1).toLowerCase()
}

// "Golden Age 01.cbz" -> "Golden Age 01"
function title(name) {
    return String(name).replace(/\.[^.]+$/, "").replace(/[_]+/g, " ").replace(/\s+/g, " ").trim()
}

function isComicFile(name) { return COMIC_EXT.indexOf(ext(name)) >= 0 }

function isImageName(name) {
    var n = String(name)
    return IMAGE_EXT.indexOf(ext(n)) >= 0 && n.indexOf("__MACOSX") < 0 && n.split("/").pop().charAt(0) !== "."
}

// Natural order: "page2" before "page10", case-insensitive.
function naturalCompare(a, b) {
    var ra = String(a).toLowerCase().match(/\d+|\D+/g) || [], rb = String(b).toLowerCase().match(/\d+|\D+/g) || []
    for (var i = 0; i < Math.min(ra.length, rb.length); i++) {
        var x = ra[i], y = rb[i]
        if (x === y) continue
        var nx = /^\d/.test(x), ny = /^\d/.test(y)
        if (nx && ny) { var d = parseInt(x, 10) - parseInt(y, 10); if (d !== 0) return d }
        return x < y ? -1 : 1
    }
    return ra.length - rb.length
}

function sortNatural(list) { return list.slice().sort(naturalCompare) }

// Page list of an archive or PDF: image names in natural order (PDF pages are numbers 1..N already in order).
function pageNames(names) {
    return sortNatural(names.filter(isImageName))
}

// A book is read right to left when its name (or its folder's name) says manga, unless the user chose otherwise.
function isMangaPath(path) {
    return /manga|\bmanhwa\b|\bmanhua\b|\bjapanese\b/i.test(String(path))
}

function clampPage(p, n) {
    if (!(n > 0)) return 0
    return Math.max(0, Math.min(n - 1, p | 0))
}

// Reading progress: { "<file>": { page: 3, rtl: true } }, stored as JSON in the app's data file.
function parseProgress(text) {
    try { var o = JSON.parse(text || "{}"); return o && typeof o === "object" && !Array.isArray(o) ? o : {} } catch (e) { return {} }
}
function progressFor(map, file) {
    var e = map[file]
    return e && typeof e === "object" ? e : { page: 0 }
}
function withProgress(map, file, patch) {
    var out = {}, k
    for (k in map) out[k] = map[k]
    var cur = progressFor(map, file), next = {}
    for (k in cur) next[k] = cur[k]
    for (k in patch) next[k] = patch[k]
    out[file] = next
    return out
}

// Panels ------------------------------------------------------------------

// gray: array-like of w*h values (0..255). opts: { white (255-ish threshold, default 235), rtl (order right to left),
// gap (smallest gutter as a share of the shorter side, default 0.02), minSide (smallest panel share, default 0.12) }.
// Returns [{x, y, w, h}] in the same units as w/h, in reading order. Falls back to the whole page.
function findPanels(gray, w, h, opts) {
    opts = opts || {}
    var white = opts.white || 235, rtl = !!opts.rtl
    var minGap = Math.max(2, Math.round(Math.min(w, h) * (opts.gap || 0.02)))
    var minFrac = opts.minFrac || 0.01

    function isWhite(x, y) { return gray[y * w + x] >= white }
    function rowBlank(y, x0, x1) {
        var n = 0
        for (var x = x0; x < x1; x++) if (!isWhite(x, y)) n++
        return n <= (x1 - x0) * minFrac
    }
    function colBlank(x, y0, y1) {
        var n = 0
        for (var y = y0; y < y1; y++) if (!isWhite(x, y)) n++
        return n <= (y1 - y0) * minFrac
    }
    function bbox(x0, y0, x1, y1) {
        var bx0 = x1, by0 = y1, bx1 = x0 - 1, by1 = y0 - 1
        for (var y = y0; y < y1; y++) for (var x = x0; x < x1; x++) {
            if (!isWhite(x, y)) { if (x < bx0) bx0 = x; if (x > bx1) bx1 = x; if (y < by0) by0 = y; if (y > by1) by1 = y }
        }
        return bx1 < bx0 ? null : { x0: bx0, y0: by0, x1: bx1 + 1, y1: by1 + 1 }
    }
    // runs of content separated by blank runs at least minGap long
    function segments(a, b, blankAt) {
        var res = [], start = -1, run = 0
        for (var i = a; i < b; i++) {
            if (blankAt(i)) {
                run++
                if (start >= 0 && run >= minGap) { res.push([start, i - run + 1]); start = -1 }
            } else {
                if (start < 0) start = i
                run = 0
            }
        }
        if (start >= 0) res.push([start, b])
        return res
    }
    function split(x0, y0, x1, y1, depth) {
        var b = bbox(x0, y0, x1, y1)
        if (!b) return []
        x0 = b.x0; y0 = b.y0; x1 = b.x1; y1 = b.y1
        if (depth < 6) {
            var rows = segments(y0, y1, function (y) { return rowBlank(y, x0, x1) })
            if (rows.length > 1) {
                var out = []
                for (var r = 0; r < rows.length; r++) out = out.concat(split(x0, rows[r][0], x1, rows[r][1], depth + 1))
                return out
            }
            var cols = segments(x0, x1, function (x) { return colBlank(x, y0, y1) })
            if (cols.length > 1) {
                if (rtl) cols.reverse()
                var outc = []
                for (var c = 0; c < cols.length; c++) outc = outc.concat(split(cols[c][0], y0, cols[c][1], y1, depth + 1))
                return outc
            }
        }
        return [{ x: x0, y: y0, w: x1 - x0, h: y1 - y0 }]
    }
    var minW = w * (opts.minSide || 0.12), minH = h * (opts.minSide || 0.12)
    var all = split(0, 0, w, h, 0).filter(function (p) { return p.w >= minW && p.h >= minH })
    if (all.length < 2) return [{ x: 0, y: 0, w: w, h: h }]
    return all
}

// Turn a panel index into a page step: returns { page, panel } after moving d (+1 or -1) panels.
// panelCounts[i] = number of panels on page i (0 or 1 means the whole page).
function stepPanel(page, panel, d, panelCounts) {
    var n = panelCounts.length
    var p = page, k = panel + d
    while (true) {
        var cnt = Math.max(1, panelCounts[p] || 1)
        if (k >= 0 && k < cnt) return { page: p, panel: k }
        if (k >= cnt) { if (p + 1 >= n) return null; p += 1; k = 0 }
        else { if (p - 1 < 0) return null; p -= 1; k = Math.max(1, panelCounts[p] || 1) - 1 }
    }
}

if (typeof module !== "undefined") module.exports = {
    ext: ext, title: title, isComicFile: isComicFile, isImageName: isImageName, naturalCompare: naturalCompare,
    sortNatural: sortNatural, pageNames: pageNames, isMangaPath: isMangaPath, clampPage: clampPage,
    parseProgress: parseProgress, progressFor: progressFor, withProgress: withProgress,
    findPanels: findPanels, stepPanel: stepPanel
}
