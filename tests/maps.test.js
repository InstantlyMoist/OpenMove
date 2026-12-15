const test = require("node:test")
const assert = require("node:assert/strict")
const { load } = require("./run.js")
const M = load("MapsLib")

const near = (a, b, eps) => assert.ok(Math.abs(a - b) <= (eps || 1e-6), a + " != " + b)

test("world pixels: zoom 0 covers the world in one 256 px tile", () => {
    near(M.worldX(-180, 0), 0)
    near(M.worldX(180, 0), 256)
    near(M.worldX(0, 0), 128)
    near(M.worldY(0, 0), 128)
})

test("project and unproject are inverses", () => {
    const p = M.project(6.13, 49.61, 6.1, 49.6, 14, 858, 1600)
    const back = M.unproject(p.x, p.y, 6.1, 49.6, 14, 858, 1600)
    near(back.lon, 6.13, 1e-9)
    near(back.lat, 49.61, 1e-9)
})

test("the centre projects to the middle of the screen", () => {
    const p = M.project(5.5, 50.2, 5.5, 50.2, 12, 858, 1600)
    near(p.x, 429)
    near(p.y, 800)
})

test("panning by a pixel offset moves the centre opposite to the drag", () => {
    const c = M.panCenter(6, 49.6, 100, 0, 14)   // finger moves right: map moves right, centre moves west
    assert.ok(c.lon < 6)
    near(c.lat, 49.6, 1e-9)
    const d = M.panCenter(6, 49.6, 0, -50, 14)   // finger moves up: centre moves south
    assert.ok(d.lat < 49.6)
    const back = M.panCenter(c.lon, c.lat, -100, 0, 14)
    near(back.lon, 6, 1e-9)
})

test("latitude is clamped to Web Mercator limits", () => {
    assert.ok(Number.isFinite(M.worldY(90, 3)))
    assert.ok(M.worldY(89, 3) >= 0)
})

test("metres per pixel halves each zoom level and shrinks with latitude", () => {
    near(M.metersPerPixel(0, 0), 156543.03392, 0.01)
    near(M.metersPerPixel(0, 1) * 2, M.metersPerPixel(0, 0), 1e-9)
    assert.ok(M.metersPerPixel(50, 10) < M.metersPerPixel(0, 10))
})

test("scale bar picks a round length that fits", () => {
    const s = M.scaleBar(49.6, 14, 200, false)
    assert.ok(s.px <= 200 && s.px > 0)
    assert.ok([1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000].includes(s.meters) || s.meters >= 10000)
    assert.equal(M.distanceLabel(250, false), "250 m")
    assert.equal(M.distanceLabel(1500, false), "1.5 km")
    assert.equal(M.distanceLabel(12000, false), "12 km")
    assert.equal(M.distanceLabel(100, true), "328 ft")
    assert.equal(M.distanceLabel(1609.344, true), "1 mi")
})

test("haversine: Luxembourg city to Esch-sur-Alzette is about 15 km", () => {
    const d = M.haversine(49.6116, 6.1319, 49.4958, 5.9806)
    assert.ok(d > 14000 && d < 17000, String(d))
    assert.equal(M.haversine(49.6, 6.1, 49.6, 6.1), 0)
})

test("compass bearing names", () => {
    assert.equal(M.bearingName(0, 0, 1, 0), "N")
    assert.equal(M.bearingName(0, 0, 0, 1), "E")
    assert.equal(M.bearingName(1, 0, 0, 0), "S")
    assert.equal(M.bearingName(0, 1, 0, 0), "W")
})

test("boundsOf and fitView show every point", () => {
    assert.equal(M.boundsOf([]), null)
    const b = M.boundsOf([{ lon: 5.7, lat: 49.4 }, { lon: 6.5, lat: 50.2 }])
    assert.equal(b.minLon, 5.7)
    assert.equal(b.maxLat, 50.2)
    const v = M.fitView(b, 858, 1600)
    near(v.lon, 6.1, 1e-9)
    near(v.lat, 49.8, 1e-9)
    const wx = Math.abs(M.worldX(b.maxLon, v.zoom) - M.worldX(b.minLon, v.zoom))
    assert.ok(wx <= 858 * 0.9)
})

test("fold removes accents and case", () => {
    assert.equal(M.fold("Éléonore"), "eleonore")
    assert.equal(M.fold(" Rue de l'Église "), "rue de l'eglise")
    assert.equal(M.fold(null), "")
})

const PLACES = [
    { name: "Luxembourg", kind: "city", lon: 6.13, lat: 49.61 },
    { name: "Luxembourg Gare", kind: "poi", lon: 6.13, lat: 49.6 },
    { name: "Rue de Luxembourg", kind: "street", lon: 6.2, lat: 49.5 },
    { name: "Mersch", kind: "town", lon: 6.1, lat: 49.75 },
    { name: "Esch-sur-Alzette", kind: "town", lon: 5.98, lat: 49.49 },
    { name: "Alzette", kind: "poi", lon: 6.0, lat: 49.6 },
    { name: "Bourglinster", kind: "village", lon: 6.3, lat: 49.7 },
    { name: "Éch", kind: "village", lon: 5.9, lat: 49.8 },
]

test("search: empty query gives nothing, no match gives nothing", () => {
    assert.deepEqual(M.searchPlaces(PLACES, "   "), [])
    assert.deepEqual(M.searchPlaces(PLACES, "zzzz"), [])
})

test("search: exact name first, then prefixes, then words, then substrings", () => {
    const names = M.searchPlaces(PLACES, "luxembourg").map(p => p.name)
    assert.equal(names[0], "Luxembourg")
    assert.equal(names[1], "Luxembourg Gare")
    assert.equal(names[2], "Rue de Luxembourg")
})

test("search: accents and case do not matter", () => {
    assert.equal(M.searchPlaces(PLACES, "ech")[0].name, "Éch")
    assert.equal(M.searchPlaces(PLACES, "ESCH")[0].name, "Esch-sur-Alzette")
    assert.equal(M.searchPlaces(PLACES, "sur")[0].name, "Esch-sur-Alzette")
})

test("search: a limit trims the list", () => {
    assert.equal(M.searchPlaces(PLACES, "l", 2).length, 2)
})

// the captured directory listings of https://download.mapsforge.org/maps/v5/ (root, europe/, north-america/us/)
const fsx = require("node:fs"), pathx = require("node:path")
const fx = (n) => fsx.readFileSync(pathx.join(__dirname, "fixtures", n), "utf8")

test("parseSize reads Apache sizes", () => {
    assert.equal(M.parseSize("346K"), 346 * 1024)
    assert.equal(M.parseSize(" 44M"), 44 * 1048576)
    assert.equal(M.parseSize("2.4M"), Math.round(2.4 * 1048576))
    assert.equal(M.parseSize("3.3G"), Math.round(3.3 * 1073741824))
    assert.equal(M.parseSize("  - "), 0)
    assert.equal(M.parseSize(""), 0)
})

test("regionName makes readable names", () => {
    assert.equal(M.regionName("bosnia-herzegovina.map"), "Bosnia Herzegovina")
    assert.equal(M.regionName("north-america/"), "North America")
    assert.equal(M.regionName("us/"), "US")
    assert.equal(M.regionName("netherlands.map"), "Netherlands")
    assert.equal(M.regionName("ireland-and-northern-ireland.map"), "Ireland And Northern Ireland")
})

test("parseListing: the continents of the root listing", () => {
    const rows = M.parseListing(fx("mapsforge-root.html"))
    const names = rows.map(r => r.name)
    for (const c of ["africa", "asia", "australia-oceania", "central-america", "europe", "north-america", "russia", "south-america"]) assert.ok(names.includes(c), c)
    assert.ok(rows.every(r => r.dir && r.href.endsWith("/")))
    assert.ok(!names.some(n => /parent|\?C=/i.test(n)))
    const eu = rows.find(r => r.name === "europe")
    assert.equal(eu.title, "Europe")
    assert.equal(eu.date, "2026-12-11 23:31")
})

test("parseListing: europe is sorted by name, with size and date", () => {
    const rows = M.parseListing(fx("mapsforge-europe.html"))
    const names = rows.map(r => r.name)
    const key = n => n.replace(/\.map$/, "")
    assert.deepEqual(names.map(key), names.map(key).sort((a, b) => a < b ? -1 : a > b ? 1 : 0))
    const i = rows.findIndex(r => r.name === "germany.map")
    assert.equal(rows[i].dir, false)                 // germany.map comes before the germany/ folder
    assert.equal(rows[i + 1].name, "germany")
    assert.equal(rows[i + 1].dir, true)
    const nl = rows.find(r => r.name === "netherlands.map")
    assert.equal(nl.href, "netherlands.map")
    assert.equal(nl.dir, false)
    assert.ok(nl.bytes > 500e6 && nl.bytes < 1.2e9, "NL size " + nl.bytes)
    assert.match(nl.date, /^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$/)
    const mc = rows.find(r => r.name === "monaco.map")
    assert.equal(mc.bytes, 346 * 1024)
    assert.equal(mc.date, "2026-09-11 07:54")
    assert.ok(rows.some(r => r.dir && r.name === "germany"))
    assert.ok(rows.some(r => !r.dir && r.name === "germany.map"))          // a folder and a map of the same name
    assert.equal(rows.find(r => r.name === "bosnia-herzegovina.map").title, "Bosnia Herzegovina")
})

test("parseListing: long names are cut in the link text but not in the href", () => {
    const rows = M.parseListing(fx("mapsforge-us.html"))
    const dc = rows.find(r => r.href === "district-of-columbia.map")
    assert.ok(dc)
    assert.equal(dc.title, "District Of Columbia")
    assert.ok(rows.length > 40)
})

test("parseListing ignores parents, sort links, other files and odd hrefs", () => {
    const html = '<table><tr><td><a href="?C=N;O=D">Name</a></td></tr>' +
        '<tr><td><a href="/maps/">Parent Directory</a></td><td align="right">  - </td><td>&nbsp;</td></tr>' +
        '<tr><td><a href="readme.txt">readme.txt</a></td><td align="right">2026-01-01 10:00  </td><td align="right">1K</td><td>&nbsp;</td></tr>' +
        '<tr><td><a href="../evil.map">evil.map</a></td><td align="right">2026-01-01 10:00  </td><td align="right">1K</td><td>&nbsp;</td></tr>' +
        '<tr><td><a href="http://x.example/a.map">a.map</a></td><td align="right">2026-01-01 10:00  </td><td align="right">1K</td><td>&nbsp;</td></tr>' +
        '<tr><td><a href="ok.map">ok.map</a></td><td align="right">2026-02-03 04:05  </td><td align="right">1.5M</td><td>&nbsp;</td></tr></table>'
    const rows = M.parseListing(html)
    assert.equal(rows.length, 1)
    assert.equal(rows[0].name, "ok.map")
    assert.equal(rows[0].bytes, Math.round(1.5 * 1048576))
    assert.deepEqual(M.parseListing(""), [])
    assert.deepEqual(M.parseListing(null), [])
})

test("packId, mapsUrl and mapEntry", () => {
    assert.equal(M.packId("europe/netherlands.map"), "europe-netherlands")
    assert.equal(M.packId("north-america/us/alaska-1.map"), "north-america-us-alaska-1")
    assert.equal(M.mapsUrl("europe/monaco.map"), "https://download.mapsforge.org/maps/v5/europe/monaco.map")
    assert.equal(M.mapsUrl(""), "https://download.mapsforge.org/maps/v5/")
    assert.equal(M.mapsUrl("../etc/passwd"), "")
    assert.equal(M.mapsUrl("/abs"), "")
    const e = M.mapEntry("europe/", { name: "luxembourg.map", dir: false, bytes: 100, date: "2026-09-11 06:41", title: "Luxembourg" })
    assert.deepEqual(e, { id: "europe-luxembourg", name: "Luxembourg", url: "https://download.mapsforge.org/maps/v5/europe/luxembourg.map",
        path: "europe/luxembourg.map", bytes: 100, date: "2026-09-11 06:41", region: "Europe" })
    assert.equal(M.mapEntry("europe/", { name: "germany", dir: true }), null)
    assert.ok(/^[a-z0-9-]+$/.test(e.id))
    assert.ok(e.url.startsWith("https://"))
})

test("the old release index is gone", () => {
    const qml = fsx.readFileSync(pathx.join(__dirname, "..", "rmshell/qml/Maps.qml"), "utf8")
    const lib = fsx.readFileSync(pathx.join(__dirname, "..", "rmshell/qml/MapsLib.js"), "utf8")
    assert.ok(!qml.includes("maps-1") && !lib.includes("maps-1") && !qml.includes("packs.json"))
    assert.ok(qml.includes("download.mapsforge.org") || lib.includes("download.mapsforge.org"))
})

test("sizeLabel", () => {
    assert.equal(M.sizeLabel(500000), "500 KB")
    assert.equal(M.sizeLabel(95400000), "95 MB")
    assert.equal(M.sizeLabel(1200000000), "1.2 GB")
    assert.equal(M.sizeLabel(2000000000), "2 GB")
})

test("packForPoint finds the installed pack that holds a point", () => {
    const packs = [
        { id: "a", box: { minLon: 5.7, minLat: 49.4, maxLon: 6.6, maxLat: 50.2 } },
        { id: "b", box: { minLon: 3, minLat: 50, maxLon: 7, maxLat: 53.6 } },
    ]
    assert.equal(M.packForPoint(packs, 6.1, 49.6), 0)
    assert.equal(M.packForPoint(packs, 4.9, 52.4), 1)
    assert.equal(M.packForPoint(packs, 0, 0), -1)
})

test("bookmarks: add, dedupe nearby points, rename, remove", () => {
    let list = M.addBookmark([], { name: "Home", lon: 6.1, lat: 49.6, zoom: 15 })
    list = M.addBookmark(list, { name: "Work", lon: 6.2, lat: 49.5, zoom: 99 })
    assert.equal(list.length, 2)
    assert.equal(list[1].zoom, 17)               // zoom clamped
    list = M.addBookmark(list, { name: "Home again", lon: 6.1, lat: 49.6, zoom: 15 })
    assert.equal(list.length, 2)
    assert.equal(list[1].name, "Home again")
    list = M.renameBookmark(list, 0, "Work!")
    assert.equal(list[0].name, "Work!")
    assert.equal(list[0].zoom, 17)
    list = M.removeBookmark(list, 0)
    assert.equal(list.length, 1)
    assert.equal(M.addBookmark(null, { lon: 1, lat: 1 })[0].name, "Place")
})

test("hasUpdate: only a newer listing date of the same map counts", () => {
    assert.equal(M.hasUpdate({ id: "nl", date: "2026-11-01 10:00" }, { id: "nl", date: "2026-12-01 09:00" }), true)
    assert.equal(M.hasUpdate({ id: "nl", date: "2026-12-01 09:00" }, { id: "nl", date: "2026-12-01 09:00" }), false)
    assert.equal(M.hasUpdate({ id: "nl", date: "2026-12-01 09:00" }, { id: "nl", date: "2026-11-01 09:00" }), false)
    assert.equal(M.hasUpdate({ id: "nl", date: "" }, { id: "nl", date: "2026-12-01 09:00" }), true)
    assert.equal(M.hasUpdate({ id: "nl", date: "2026-12-01" }, { id: "nl", date: "2026-12-01 09:00" }), false)   // same day
    assert.equal(M.hasUpdate({ id: "nl", date: "2026-11-01" }, { id: "nl", date: "" }), false)
    assert.equal(M.hasUpdate({ id: "lu", date: "2026-01-01" }, { id: "nl", date: "2026-12-01" }), false)
    assert.equal(M.hasUpdate(null, { id: "nl", date: "x" }), false)
})

// The pack format is shared by the converter (scripts/map_pack.cpp) and the reader (rmshell/mapview.cpp)
// through rmshell/mappack.h; the docs must describe the same constants.
const fs = require("node:fs")
const path = require("node:path")
const root = path.join(__dirname, "..")
const hdr = fs.readFileSync(path.join(root, "rmshell/mappack.h"), "utf8")
const doc = fs.readFileSync(path.join(root, "docs/maps.md"), "utf8")

test("pack format: header constants match the docs", () => {
    assert.match(hdr, /MAGIC\[4\] = \{'O', 'M', 'P', '1'\}/)
    assert.match(hdr, /VERSION = 1, NLEVELS = 4, EXT = 16384/)
    assert.ok(doc.includes("OMP1"))
    assert.ok(doc.includes("16384"))
    assert.match(hdr, /sizeof\(Header\) == 256/)
    assert.match(hdr, /sizeof\(IndexEntry\) == 24/)
    assert.match(hdr, /sizeof\(SearchRec\) == 20/)
    for (const s of ["256 bytes", "24 bytes", "20 bytes"]) assert.ok(doc.includes(s), s)
})

test("pack format: the app and the converter both use the shared header, and no map.txt is left", () => {
    const view = fs.readFileSync(path.join(root, "rmshell/mapview.cpp"), "utf8")
    const conv = fs.readFileSync(path.join(root, "scripts/map_pack.cpp"), "utf8")
    assert.ok(view.includes("mappack") || fs.readFileSync(path.join(root, "rmshell/mapview.h"), "utf8").includes("mappack.h"))
    assert.ok(conv.includes("rmshell/mappack.h"))
    const qml = fs.readFileSync(path.join(root, "rmshell/qml/Maps.qml"), "utf8")
    assert.ok(qml.includes("map.omp"))
    assert.ok(!qml.includes("map.txt"))
    assert.ok(qml.includes("installedPacks"))
})

test("search folding table: every Latin-1/Extended-A entry is filled in", () => {
    const m1 = hdr.match(/t1\[64\] = \{([\s\S]*?)\};/)[1].match(/"[a-z]*"/g)
    const m2 = hdr.match(/t2\[128\] = \{([\s\S]*?)\};/)[1].match(/"[a-z]*"/g)
    assert.equal(m1.length, 64)
    assert.equal(m2.length, 128)
    assert.equal(m1[0xe9 - 0xc0], '"e"')       // é
    assert.equal(m1[0xdf - 0xc0], '"ss"')      // ß
    assert.equal(m2[0x142 - 0x100], '"l"')     // ł
})
