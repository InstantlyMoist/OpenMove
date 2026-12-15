#pragma once
// Reader for Mapsforge binary map files (.map, versions 3 to 5), the format served by download.mapsforge.org.
// Qt free: the file is handed in as a memory map. Only the tiles asked for are decoded, into the same compact
// shapes MapView draws from a map.omp tile (int16 points, rings, lines, labels). Format: docs/maps.md and
// https://github.com/mapsforge/mapsforge/blob/master/docs/Specification-Binary-Map-File.md
// Map data (c) OpenStreetMap contributors, ODbL.
#include <atomic>
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

namespace mapsforge {

enum { EXT = 8192 };       // a decoded tile is EXT units wide and high (web mercator, square); points may lie a few tiles outside

struct Ring { int off, n; };                       // points (x,y int16 pairs) in Tile::xy
struct Area { uint8_t kind; int ring0, nRings; };  // 0 water, 1 green, 2 building (as mappack.h), 3 sea, 4 land cut out of the sea
struct Line { uint8_t type; int off, n; };         // 0..5 road class, 6 main rail, 7 other rail, 8 coast
struct Lab { uint8_t kind; int x, y; std::string name; };   // 0 city, 1 town, 2 village, 3 suburb, 4 street, 5 poi, 6 hamlet
struct Tile {
    std::vector<int16_t> xy;
    std::vector<Ring> rings;
    std::vector<Area> areas;
    std::vector<Line> lines;
    std::vector<Lab> labels;
};

struct Sub {                                       // one zoom interval of the file
    int base = 0, minZ = 0, maxZ = 0;
    uint64_t start = 0, size = 0;
    uint32_t tx0 = 0, ty0 = 0, tx1 = 0, ty1 = 0;   // tile range at the base zoom (inclusive)
    uint64_t cols = 0, count = 0;
};

struct TagInfo {                                   // what a tag of the header's table means for drawing
    char wild = 0;                                 // 'b' 'i' 'f' 'h' 's' when the value is stored with the object, else 0
    bool colour = false;
    uint8_t road = 255, rail = 255, area = 255, place = 255;
    bool coast = false, sea = false, nosea = false, service = false, poiLabel = false, poiSearch = false, named = false;
};

class File {
public:
    // parses the header; the memory must stay valid while the File is used. false (with err) when it is not a valid map file
    bool open(const uint8_t *data, int64_t size, std::string *err = nullptr);
    bool valid() const { return m_ok; }
    int version() const { return m_version; }
    int64_t dateMs() const { return m_date; }
    double minLat() const { return m_bb[0] / 1e6; }
    double minLon() const { return m_bb[1] / 1e6; }
    double maxLat() const { return m_bb[2] / 1e6; }
    double maxLon() const { return m_bb[3] / 1e6; }
    bool hasStart() const { return m_hasStart; }
    double startLat() const { return m_startLat; }
    double startLon() const { return m_startLon; }
    int startZoom() const { return m_startZoom; }
    int subCount() const { return int(m_subs.size()); }
    const Sub &sub(int i) const { return m_subs[size_t(i)]; }
    int subForZoom(int z) const;                   // the sub-file whose zoom interval holds z (clamped to the file's range)
    // Decode one tile of a sub-file with everything visible at zoom z. buildings: also decode buildings. forSearch: decode
    // for the name index instead (all zoom levels, wider set of named places, no unnamed geometry). false: tile not in the file.
    bool decode(int sub, uint32_t tx, uint32_t ty, int z, bool buildings, bool forSearch, Tile &out) const;
    // hint that the tile data of one row of a sub-file will not be needed soon (the name index scan walks the whole file; this
    // keeps the file's pages from piling up in memory)
    void dropRow(int sub, uint32_t ty) const;
    // geographic corners of a tile (degrees), and unit (0..EXT) to lon/lat
    static void tileCorners(int base, uint32_t tx, uint32_t ty, double &lat0, double &lon0, double &lat1, double &lon1);
    static void unitToLonLat(int base, uint32_t tx, uint32_t ty, double x, double y, double &lon, double &lat);

    struct Cur;                                    // byte cursor (internal)

private:
    bool m_ok = false;
    const uint8_t *m_d = nullptr;
    int64_t m_size = 0;
    int m_version = 0;
    int64_t m_date = 0;
    int32_t m_bb[4] = {0, 0, 0, 0};                // minLat, minLon, maxLat, maxLon in microdegrees
    bool m_debug = false, m_hasStart = false;
    double m_startLat = 0, m_startLon = 0;
    int m_startZoom = 0;
    std::vector<TagInfo> m_poiTags, m_wayTags;
    std::vector<Sub> m_subs;
};

// true when path starts like a Mapsforge map file and its header agrees with the file size (the download check)
bool checkFile(const std::string &path, std::string *err = nullptr);

// Name index for search: scans every tile for named places, streets and POIs and writes <outPath> (search.idx):
//   header (56 bytes): "OMS1", u32 version 1, u64 mapSize, u64 mapDate, u64 recOff, u64 recCount, u64 blobOff, u64 blobLen
//   records (mappack::SearchRec, 20 bytes, sorted by folded key), then the NUL separated strings (as map.omp's search part).
// progress(percent) is called now and then; cancel stops early (returns false, nothing written). Memory stays bounded:
// names are deduplicated per map cell and at most kMaxNames are kept.
struct SearchIndexHeader { char magic[4]; uint32_t version; uint64_t mapSize, mapDate, recOff, recCount, blobOff, blobLen; };
static_assert(sizeof(SearchIndexHeader) == 56, "search index header");
bool buildSearchIndex(const File &f, int64_t mapSize, const std::string &outPath, const std::function<void(int)> &progress,
                      const std::atomic<bool> &cancel, std::string *summary = nullptr);

}  // namespace mapsforge
