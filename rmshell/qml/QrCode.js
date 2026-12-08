.pragma library
// QR code encoder (ISO/IEC 18004): byte mode, error correction L or M, versions 1-40.
// encode(text[, ecl, mask]) -> { size, dark: [bool], version } with dark[y * size + x]; ecl "M" (default, falls back
// to "L" when the text is too long) or "L"; mask 0-7 forces a mask, otherwise the one with the lowest penalty is used.

// per version (index 1-40): error correction codewords per block, and number of blocks
var ECC_PER_BLOCK = {
    L: [-1, 7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28, 28, 28, 30, 30, 26, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
    M: [-1, 10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28]
}
var ECC_BLOCKS = {
    L: [-1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8, 8, 9, 9, 10, 12, 12, 12, 13, 14, 15, 16, 17, 18, 19, 19, 20, 21, 22, 24, 25],
    M: [-1, 1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16, 17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49]
}
var FORMAT_ECL = { L: 1, M: 0 }

function rawModules(ver) {          // data + ECC modules: everything that isn't a function pattern
    var r = (16 * ver + 128) * ver + 64
    if (ver >= 2) { var na = Math.floor(ver / 7) + 2; r -= (25 * na - 10) * na - 55; if (ver >= 7) r -= 36 }
    return r
}
function dataCodewords(ver, ecl) { return Math.floor(rawModules(ver) / 8) - ECC_PER_BLOCK[ecl][ver] * ECC_BLOCKS[ecl][ver] }

function utf8(s) {
    var out = [], e = unescape(encodeURIComponent(s))
    for (var i = 0; i < e.length; i++) out.push(e.charCodeAt(i))
    return out
}

// GF(256) with the QR polynomial 0x11D
function gmul(x, y) {
    var z = 0
    for (var i = 7; i >= 0; i--) { z = (z << 1) ^ ((z >>> 7) * 0x11D); z ^= ((y >>> i) & 1) * x }
    return z & 0xFF
}
function rsDivisor(deg) {
    var r = []; for (var i = 0; i < deg; i++) r.push(0)
    r[deg - 1] = 1
    var root = 1
    for (i = 0; i < deg; i++) {
        for (var j = 0; j < deg; j++) { r[j] = gmul(r[j], root); if (j + 1 < deg) r[j] ^= r[j + 1] }
        root = gmul(root, 2)
    }
    return r
}
function rsRemainder(data, div) {
    var r = div.map(function () { return 0 })
    data.forEach(function (b) {
        var f = b ^ r.shift(); r.push(0)
        for (var i = 0; i < div.length; i++) r[i] ^= gmul(div[i], f)
    })
    return r
}

function alignPositions(ver) {
    if (ver === 1) return []
    var n = Math.floor(ver / 7) + 2, size = ver * 4 + 17
    var step = ver === 32 ? 26 : Math.ceil((ver * 4 + 4) / (n * 2 - 2)) * 2
    var res = [6]
    for (var pos = size - 7; res.length < n; pos -= step) res.splice(1, 0, pos)
    return res
}

function encode(text, ecl, forceMask) {
    var bytes = utf8(String(text))
    var tries = ecl === "L" ? ["L"] : ecl === "Monly" ? ["M"] : ["M", "L"], ver = 0
    for (var t = 0; t < tries.length && !ver; t++) {
        for (var v = 1; v <= 40; v++) {
            var bits = 4 + (v <= 9 ? 8 : 16) + bytes.length * 8
            if (bits <= dataCodewords(v, tries[t]) * 8) { ver = v; ecl = tries[t]; break }
        }
    }
    if (!ver) return null                                      // too long for any QR code

    // data bits: mode 0100 (byte), count, bytes, terminator, padding
    var bb = []
    function put(val, len) { for (var i = len - 1; i >= 0; i--) bb.push((val >>> i) & 1) }
    put(4, 4); put(bytes.length, ver <= 9 ? 8 : 16)
    bytes.forEach(function (b) { put(b, 8) })
    var cap = dataCodewords(ver, ecl) * 8
    put(0, Math.min(4, cap - bb.length))
    put(0, (8 - bb.length % 8) % 8)
    for (var pad = 0xEC; bb.length < cap; pad ^= 0xEC ^ 0x11) put(pad, 8)
    var data = []
    for (var i = 0; i < bb.length; i += 8) { var x = 0; for (var k = 0; k < 8; k++) x = (x << 1) | bb[i + k]; data.push(x) }

    // split into blocks, add error correction, interleave
    var nb = ECC_BLOCKS[ecl][ver], el = ECC_PER_BLOCK[ecl][ver], raw = Math.floor(rawModules(ver) / 8)
    var nShort = nb - raw % nb, shortLen = Math.floor(raw / nb), div = rsDivisor(el), blocks = [], at = 0
    for (i = 0; i < nb; i++) {
        var d = data.slice(at, at + shortLen - el + (i < nShort ? 0 : 1)); at += d.length
        var ec = rsRemainder(d, div)
        if (i < nShort) d.push(0)
        blocks.push(d.concat(ec))
    }
    var cw = []
    for (i = 0; i < blocks[0].length; i++)
        for (var j = 0; j < nb; j++) if (i !== shortLen - el || j >= nShort) cw.push(blocks[j][i])

    // function patterns
    var size = ver * 4 + 17, dark = [], fn = []
    for (i = 0; i < size * size; i++) { dark.push(false); fn.push(false) }
    function set(x, y, on) { dark[y * size + x] = on; fn[y * size + x] = true }
    for (i = 0; i < size; i++) { set(6, i, i % 2 === 0); set(i, 6, i % 2 === 0) }
    ;[[3, 3], [size - 4, 3], [3, size - 4]].forEach(function (c) {
        for (var dy = -4; dy <= 4; dy++) for (var dx = -4; dx <= 4; dx++) {
            var xx = c[0] + dx, yy = c[1] + dy, dist = Math.max(Math.abs(dx), Math.abs(dy))
            if (xx >= 0 && xx < size && yy >= 0 && yy < size) set(xx, yy, dist !== 2 && dist !== 4)
        }
    })
    var ap = alignPositions(ver), na = ap.length
    for (i = 0; i < na; i++) for (j = 0; j < na; j++) {
        if ((i === 0 && j === 0) || (i === 0 && j === na - 1) || (i === na - 1 && j === 0)) continue
        for (var dy2 = -2; dy2 <= 2; dy2++) for (var dx2 = -2; dx2 <= 2; dx2++)
            set(ap[i] + dx2, ap[j] + dy2, Math.max(Math.abs(dx2), Math.abs(dy2)) !== 1)
    }
    function drawFormat(mask) {
        var dt = FORMAT_ECL[ecl] << 3 | mask, rem = dt
        for (var q = 0; q < 10; q++) rem = (rem << 1) ^ ((rem >>> 9) * 0x537)
        var b = (dt << 10 | rem) ^ 0x5412
        function bit(n) { return ((b >>> n) & 1) !== 0 }
        for (q = 0; q <= 5; q++) set(8, q, bit(q))
        set(8, 7, bit(6)); set(8, 8, bit(7)); set(7, 8, bit(8))
        for (q = 9; q < 15; q++) set(14 - q, 8, bit(q))
        for (q = 0; q < 8; q++) set(size - 1 - q, 8, bit(q))
        for (q = 8; q < 15; q++) set(8, size - 15 + q, bit(q))
        set(8, size - 8, true)
    }
    drawFormat(0)
    if (ver >= 7) {
        var rm = ver
        for (i = 0; i < 12; i++) rm = (rm << 1) ^ ((rm >>> 11) * 0x1F25)
        var vb = ver << 12 | rm
        for (i = 0; i < 18; i++) {
            var on = ((vb >>> i) & 1) !== 0, a = size - 11 + i % 3, b2 = Math.floor(i / 3)
            set(a, b2, on); set(b2, a, on)
        }
    }

    // data in the zigzag, two columns at a time from the bottom right
    var n = 0
    for (var right = size - 1; right >= 1; right -= 2) {
        if (right === 6) right = 5
        for (var vert = 0; vert < size; vert++) for (j = 0; j < 2; j++) {
            var cx = right - j, up = ((right + 1) & 2) === 0, cy = up ? size - 1 - vert : vert
            if (!fn[cy * size + cx] && n < cw.length * 8) { dark[cy * size + cx] = ((cw[n >>> 3] >>> (7 - (n & 7))) & 1) !== 0; n++ }
        }
    }

    function masked(m) {
        var out = dark.slice()
        for (var y = 0; y < size; y++) for (var x = 0; x < size; x++) {
            if (fn[y * size + x]) continue
            var inv = [(x + y) % 2 === 0, y % 2 === 0, x % 3 === 0, (x + y) % 3 === 0, (Math.floor(x / 3) + Math.floor(y / 2)) % 2 === 0,
                       x * y % 2 + x * y % 3 === 0, (x * y % 2 + x * y % 3) % 2 === 0, ((x + y) % 2 + x * y % 3) % 2 === 0][m]
            if (inv) out[y * size + x] = !out[y * size + x]
        }
        return out
    }
    function penalty(g) {               // runs, 2×2 blocks and dark/light balance (enough to avoid the worst masks)
        var p = 0, darkN = 0
        for (var y = 0; y < size; y++) {
            var runX = 1, runY = 1
            for (var x = 0; x < size; x++) {
                if (g[y * size + x]) darkN++
                if (x > 0) { if (g[y * size + x] === g[y * size + x - 1]) { if (++runX === 5) p += 3; else if (runX > 5) p++ } else runX = 1 }
                if (x > 0) { if (g[x * size + y] === g[(x - 1) * size + y]) { if (++runY === 5) p += 3; else if (runY > 5) p++ } else runY = 1 }
                if (x > 0 && y > 0) { var c = g[y * size + x]; if (c === g[y * size + x - 1] && c === g[(y - 1) * size + x] && c === g[(y - 1) * size + x - 1]) p += 3 }
            }
        }
        return p + Math.floor(Math.abs(darkN * 20 - size * size * 10) / (size * size)) * 10
    }
    var best = forceMask >= 0 && forceMask <= 7 ? forceMask : -1, bestP = Infinity
    if (best < 0) for (var m = 0; m < 8; m++) {
        drawFormat(m)
        var pp = penalty(masked(m))
        if (pp < bestP) { bestP = pp; best = m }
    }
    drawFormat(best)
    return { size: size, dark: masked(best), version: ver, ecl: ecl, mask: best }
}
