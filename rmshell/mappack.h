#pragma once
// OpenMove map pack format (single file map.omp), shared by the converter (scripts/map_pack.cpp) and the
// reader (mapview.cpp). Header only, no Qt. Format description: docs/maps.md.
// Map data (c) OpenStreetMap contributors, ODbL.
#include <cstdint>
#include <cstring>
#include <string>
#include <vector>

namespace mappack {

static const char MAGIC[4] = {'O', 'M', 'P', '1'};
enum { VERSION = 1, NLEVELS = 4, EXT = 16384 };      // tile coordinates run 0..EXT across a tile (a little beyond at the edges)
// Levels: 0 overview (zoom <= 9), 1 mid (10-12), 2 detail (13+), 3 buildings (same grid as 2, loaded from zoom 15).
enum { AREA_KINDS = 3, LINE_TYPES = 9, LABEL_KINDS = 7 };
// area kinds: 0 water, 1 green, 2 building
// line types: 0..5 road class (motorway, trunk/primary, secondary, tertiary, minor, path), 6 main railway,
//             7 other railway, 8 coastline
// label kinds: 0 city, 1 town, 2 village, 3 suburb, 4 street, 5 poi, 6 hamlet
static const char *const kindNames[LABEL_KINDS] = {"city", "town", "village", "suburb", "street", "poi", "village"};

#pragma pack(push, 1)
struct LevelInfo {
    uint32_t tileW, tileH;      // tile size in 1e-7 degrees (grid origin: lon -180, lat 90, rows count south)
    uint32_t ext, reserved;
    uint64_t indexOff, indexCount;
};
struct Header {
    char magic[4];
    uint32_t version;
    int32_t bbox[4];            // minLon, minLat, maxLon, maxLat in 1e-7 degrees
    uint32_t nLevels, reserved;
    LevelInfo level[NLEVELS];
    uint64_t searchOff, searchCount, blobOff, blobLen;
    uint8_t pad[256 - 4 - 4 - 16 - 8 - NLEVELS * 32 - 32];
};
struct IndexEntry { uint32_t tx, ty; uint64_t off; uint32_t len, rawLen; };            // sorted by (ty, tx); tile blob is zlib data
struct SearchRec { uint32_t keyOff, nameOff; int32_t lon, lat; uint8_t kind, pad[3]; };  // sorted by key string
#pragma pack(pop)
static_assert(sizeof(Header) == 256, "header size");
static_assert(sizeof(IndexEntry) == 24, "index entry size");
static_assert(sizeof(SearchRec) == 20, "search record size");

// ---- tile payload: zlib( area groups, line groups, label groups ), each group = varint count + records
//   area record : varint nRings, per ring: varint nPts, points
//   line record : varint nPts, points
//   label record: varint x, varint y, varint len, utf-8 bytes
//   points: first = zigzag(x), zigzag(y); next = zigzag(dx), zigzag(dy)
inline void putVar(std::vector<uint8_t> &b, uint64_t v) {
    while (v >= 0x80) { b.push_back(uint8_t(v | 0x80)); v >>= 7; }
    b.push_back(uint8_t(v));
}
inline uint64_t zig(int64_t v) { return (uint64_t(v) << 1) ^ uint64_t(v >> 63); }
inline int64_t unzig(uint64_t v) { return int64_t(v >> 1) ^ -int64_t(v & 1); }
inline uint64_t getVar(const uint8_t *&p, const uint8_t *end) {
    uint64_t v = 0; int s = 0;
    while (p < end) {
        uint8_t c = *p++;
        v |= uint64_t(c & 0x7f) << s;
        if (!(c & 0x80)) break;
        s += 7;
    }
    return v;
}

// ---- search key folding: lower case, accents removed (Latin-1/Latin Extended-A, basic Greek and Cyrillic).
// The converter and the app both use this, so keys and queries agree.
inline void putUtf8(std::string &o, uint32_t c) {
    if (c < 0x80) o += char(c);
    else if (c < 0x800) { o += char(0xC0 | (c >> 6)); o += char(0x80 | (c & 63)); }
    else if (c < 0x10000) { o += char(0xE0 | (c >> 12)); o += char(0x80 | ((c >> 6) & 63)); o += char(0x80 | (c & 63)); }
    else { o += char(0xF0 | (c >> 18)); o += char(0x80 | ((c >> 12) & 63)); o += char(0x80 | ((c >> 6) & 63)); o += char(0x80 | (c & 63)); }
}
inline const char *foldLatin(uint32_t c) {      // for U+00C0..U+017F
    static const char *const t1[64] = {   // C0..FF
        "a","a","a","a","a","a","ae","c","e","e","e","e","i","i","i","i","d","n","o","o","o","o","o","","o","u","u","u","u","y","th","ss",
        "a","a","a","a","a","a","ae","c","e","e","e","e","i","i","i","i","d","n","o","o","o","o","o","","o","u","u","u","u","y","th","y"};
    static const char *const t2[128] = {   // 100..17F
        "a","a","a","a","a","a","c","c","c","c","c","c","c","c","d","d","d","d","e","e","e","e","e","e","e","e","e","e","g","g","g","g",
        "g","g","g","g","h","h","h","h","i","i","i","i","i","i","i","i","i","i","ij","ij","j","j","k","k","k","l","l","l","l","l","l","l",
        "l","l","l","n","n","n","n","n","n","n","n","n","o","o","o","o","o","o","oe","oe","r","r","r","r","r","r","s","s","s","s","s","s",
        "s","s","t","t","t","t","t","t","u","u","u","u","u","u","u","u","u","u","u","u","w","w","y","y","y","z","z","z","z","z","z","s"};
    if (c >= 0xC0 && c <= 0xFF) return t1[c - 0xC0];
    if (c >= 0x100 && c <= 0x17F) return t2[c - 0x100];
    return nullptr;
}
inline std::string fold(const std::string &s) {
    std::string o;
    o.reserve(s.size());
    for (size_t i = 0; i < s.size();) {
        uint8_t b = uint8_t(s[i]);
        uint32_t c; int n;
        if (b < 0x80) { c = b; n = 1; }
        else if ((b >> 5) == 6 && i + 1 < s.size()) { c = ((b & 31) << 6) | (s[i + 1] & 63); n = 2; }
        else if ((b >> 4) == 14 && i + 2 < s.size()) { c = ((b & 15) << 12) | ((s[i + 1] & 63) << 6) | (s[i + 2] & 63); n = 3; }
        else if ((b >> 3) == 30 && i + 3 < s.size()) { c = ((b & 7) << 18) | ((s[i + 1] & 63) << 12) | ((s[i + 2] & 63) << 6) | (s[i + 3] & 63); n = 4; }
        else { i++; continue; }
        i += n;
        if (c < 0x80) { o += char(c >= 'A' && c <= 'Z' ? c + 32 : c); continue; }
        if (const char *f = foldLatin(c)) { o += f; continue; }
        if (c >= 0x391 && c <= 0x3A9) c += 32;
        else if (c >= 0x410 && c <= 0x42F) c += 32;
        else if (c >= 0x400 && c <= 0x40F) c += 80;
        putUtf8(o, c);
    }
    // collapse runs of blanks, trim
    std::string r;
    for (char ch : o) { if (ch == ' ' && (r.empty() || r.back() == ' ')) continue; r += ch; }
    while (!r.empty() && r.back() == ' ') r.pop_back();
    return r;
}

}  // namespace mappack
