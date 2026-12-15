#include "mapsforge.h"
#include "mappack.h"
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <unordered_set>
#ifdef __linux__
#include <sys/mman.h>
#include <unistd.h>
#endif

namespace mapsforge {

// ---- byte cursor (big endian, variable length numbers); any read past the end sets bad and returns 0
struct File::Cur {
    const uint8_t *p, *end;
    bool bad = false;
    Cur(const uint8_t *a, const uint8_t *b) : p(a), end(b) {}
    uint8_t u8() { if (p >= end) { bad = true; return 0; } return *p++; }
    uint32_t u16() { uint32_t a = u8(); return (a << 8) | u8(); }
    uint32_t u32() { uint32_t a = u16(); return (a << 16) | u16(); }
    uint64_t u64() { uint64_t a = u32(); return (a << 32) | u32(); }
    uint32_t vu() {
        uint32_t v = 0; int s = 0;
        for (;;) {
            uint8_t b = u8();
            if (bad) return 0;
            if (!(b & 0x80)) return v | (uint32_t(b) << s);
            v |= uint32_t(b & 0x7f) << s; s += 7;
            if (s > 35) { bad = true; return 0; }
        }
    }
    int32_t vs() {
        int32_t v = 0; int s = 0;
        for (;;) {
            uint8_t b = u8();
            if (bad) return 0;
            if (!(b & 0x80)) { v |= int32_t(b & 0x3f) << s; return (b & 0x40) ? -v : v; }
            v |= int32_t(b & 0x7f) << s; s += 7;
            if (s > 35) { bad = true; return 0; }
        }
    }
    std::string str() {
        uint32_t n = vu();
        if (bad || n > uint64_t(end - p)) { bad = true; return std::string(); }
        std::string s(reinterpret_cast<const char *>(p), n);
        p += n;
        return s;
    }
    void skip(uint64_t n) { if (n > uint64_t(end - p)) { bad = true; p = end; } else p += n; }
};

// ---- tile geometry (web mercator)
static double mercY(double latDeg) {             // radians-based mercator ordinate, north positive
    double s = std::sin(latDeg * M_PI / 180.0);
    return 0.5 * std::log((1 + s) / (1 - s));
}
static double latOfMerc(double m) { return std::atan(std::sinh(m)) * 180.0 / M_PI; }
static double tileLon(uint32_t tx, int z) { return double(tx) / std::ldexp(1.0, z) * 360.0 - 180.0; }
static double tileLat(uint32_t ty, int z) { return latOfMerc(M_PI * (1.0 - 2.0 * double(ty) / std::ldexp(1.0, z))); }
static uint32_t lonToTileX(double lon, int z) { double v = std::floor((lon + 180.0) / 360.0 * std::ldexp(1.0, z)); return v < 0 ? 0 : uint32_t(v); }
static uint32_t latToTileY(double lat, int z) {
    if (lat > 85.0511) lat = 85.0511;
    if (lat < -85.0511) lat = -85.0511;
    double v = std::floor((1.0 - mercY(lat) / M_PI) / 2.0 * std::ldexp(1.0, z));
    return v < 0 ? 0 : uint32_t(v);
}
void File::tileCorners(int base, uint32_t tx, uint32_t ty, double &lat0, double &lon0, double &lat1, double &lon1) {
    lat0 = tileLat(ty, base); lat1 = tileLat(ty + 1, base); lon0 = tileLon(tx, base); lon1 = tileLon(tx + 1, base);
}
void File::unitToLonLat(int base, uint32_t tx, uint32_t ty, double x, double y, double &lon, double &lat) {
    double lat0, lon0, lat1, lon1;
    tileCorners(base, tx, ty, lat0, lon0, lat1, lon1);
    lon = lon0 + (lon1 - lon0) * x / EXT;
    double m0 = mercY(lat0), m1 = mercY(lat1);
    lat = latOfMerc(m0 + (m1 - m0) * y / EXT);
}

// ---- tag tables: what each "key=value" of the header means for the map style
static bool has(const std::string &v, std::initializer_list<const char *> l) { for (const char *s : l) if (v == s) return true; return false; }

static TagInfo classify(const std::string &tag, bool way) {
    TagInfo t;
    size_t eq = tag.find('=');
    std::string k = eq == std::string::npos ? tag : tag.substr(0, eq), v = eq == std::string::npos ? std::string() : tag.substr(eq + 1);
    if (v.size() == 2 && v[0] == '%' && has(v.substr(1), {"b", "i", "f", "h", "s"})) { t.wild = v[1]; t.colour = k.find(":colour") != std::string::npos; }
    if (k == "name") t.named = true;
    if (way) {
        if (k == "highway") {
            static const struct { const char *n; int c; } R[] = {
                {"motorway", 0}, {"motorway_link", 0}, {"trunk", 1}, {"trunk_link", 1}, {"primary", 1}, {"primary_link", 1},
                {"secondary", 2}, {"secondary_link", 2}, {"tertiary", 3}, {"tertiary_link", 3},
                {"residential", 4}, {"unclassified", 4}, {"living_street", 4}, {"road", 4},
                {"service", 5}, {"footway", 5}, {"path", 5}, {"cycleway", 5}, {"pedestrian", 5}, {"track", 5}, {"steps", 5}};
            for (auto &r : R) if (v == r.n) t.road = uint8_t(r.c);
        } else if (k == "railway") {
            if (v == "rail") t.rail = 6;
            else if (v == "light_rail" || v == "narrow_gauge") t.rail = 7;
        } else if (k == "service") t.service = true;
        else if (k == "natural") {
            if (v == "coastline") t.coast = true;
            else if (v == "water") t.area = 0;
            else if (v == "sea") t.sea = true;
            else if (v == "nosea") t.nosea = true;
            else if (v == "wood" || v == "scrub") t.area = 1;
        } else if (k == "waterway") { if (v == "riverbank") t.area = 0; }
        else if (k == "landuse") {
            if (v == "reservoir" || v == "basin") t.area = 0;
            else if (has(v, {"forest", "meadow", "grass", "recreation_ground", "village_green", "orchard", "vineyard", "allotments"})) t.area = 1;
        } else if (k == "leisure") { if (has(v, {"park", "garden", "playground", "pitch", "golf_course"})) t.area = 1; }
        else if (k == "building") t.area = 2;
        if (k == "amenity" || k == "shop" || k == "tourism" || k == "historic" || k == "leisure") t.poiSearch = true;   // named areas for search
    } else {
        if (k == "place") {
            t.place = v == "city" ? 0 : v == "town" ? 1 : v == "village" ? 2 : (v == "suburb" || v == "quarter" || v == "neighbourhood") ? 3 : v == "hamlet" ? 6 : 255;
        } else if (k == "amenity") {
            t.poiSearch = true;
            t.poiLabel = has(v, {"cafe", "restaurant", "pharmacy", "hospital", "school", "bus_station", "fuel", "library", "post_office", "police",
                                 "fire_station", "theatre", "cinema", "place_of_worship", "university", "townhall"});
        } else if (k == "tourism") {
            t.poiSearch = true;
            t.poiLabel = has(v, {"hotel", "museum", "attraction", "viewpoint", "castle", "information"});
        } else if (k == "railway") { t.poiLabel = v == "station"; t.poiSearch = v == "station" || v == "halt" || v == "tram_stop"; }
        else if (k == "shop" || k == "historic" || k == "leisure") t.poiSearch = true;
        else if (k == "natural") t.poiSearch = v == "peak";
    }
    return t;
}

// ---- header
bool File::open(const uint8_t *data, int64_t size, std::string *err) {
    m_ok = false; m_subs.clear(); m_poiTags.clear(); m_wayTags.clear();
    auto fail = [&](const char *m) { if (err) *err = m; return false; };
    if (!data || size < 100 || memcmp(data, "mapsforge binary OSM", 20) != 0) return fail("not a Mapsforge map file");
    m_d = data; m_size = size;
    Cur c(data + 20, data + std::min<int64_t>(size, 20 + 4 + 4000000));
    uint32_t headerSize = c.u32();
    m_version = int(c.u32());
    uint64_t fileSize = c.u64();
    m_date = int64_t(c.u64());
    for (int i = 0; i < 4; i++) m_bb[i] = int32_t(c.u32());
    c.u16();                                       // tile size in pixels
    c.str();                                       // projection
    uint8_t flags = c.u8();
    if (c.bad || m_version < 3 || m_version > 5) return fail("unsupported Mapsforge version");
    if (fileSize != uint64_t(size)) return fail("the map file is incomplete");
    if (headerSize > 4000000) return fail("bad header");
    m_debug = (flags & 0x80) != 0;
    m_hasStart = (flags & 0x40) != 0;
    if (m_hasStart) { m_startLat = int32_t(c.u32()) / 1e6; m_startLon = int32_t(c.u32()) / 1e6; }
    if (flags & 0x20) m_startZoom = c.u8();
    if (flags & 0x10) c.str();
    if (flags & 0x08) c.str();
    if (flags & 0x04) c.str();
    for (int w = 0; w < 2; w++) {
        uint32_t n = c.u16();
        std::vector<TagInfo> &tb = w ? m_wayTags : m_poiTags;
        tb.reserve(n);
        for (uint32_t i = 0; i < n && !c.bad; i++) tb.push_back(classify(c.str(), w == 1));
    }
    int ns = c.u8();
    if (c.bad || ns < 1) return fail("bad header");
    for (int i = 0; i < ns; i++) {
        Sub s;
        s.base = c.u8(); s.minZ = c.u8(); s.maxZ = c.u8(); s.start = c.u64(); s.size = c.u64();
        if (c.bad || s.maxZ < s.minZ || s.start + s.size > uint64_t(size) || s.base > 22) return fail("bad zoom interval");
        s.tx0 = lonToTileX(minLon(), s.base); s.tx1 = lonToTileX(maxLon(), s.base);
        s.ty0 = latToTileY(maxLat(), s.base); s.ty1 = latToTileY(minLat(), s.base);
        if (s.tx1 < s.tx0 || s.ty1 < s.ty0) return fail("bad bounding box");
        s.cols = uint64_t(s.tx1 - s.tx0) + 1;
        s.count = s.cols * (uint64_t(s.ty1 - s.ty0) + 1);
        if ((m_debug ? 16 : 0) + s.count * 5 > s.size) return fail("bad tile index");
        m_subs.push_back(s);
    }
    m_ok = true;
    return true;
}

int File::subForZoom(int z) const {
    if (m_subs.empty()) return -1;
    int best = 0;
    for (size_t i = 0; i < m_subs.size(); i++) {
        if (z >= m_subs[i].minZ && z <= m_subs[i].maxZ) return int(i);
        if (m_subs[i].minZ < m_subs[size_t(best)].minZ) best = int(i);
    }
    if (z < m_subs[size_t(best)].minZ) return best;
    int top = 0;
    for (size_t i = 0; i < m_subs.size(); i++) if (m_subs[i].maxZ > m_subs[size_t(top)].maxZ) top = int(i);
    return top;
}

void File::dropRow(int si, uint32_t ty) const {
#ifdef __linux__
    if (!m_ok || si < 0 || si >= int(m_subs.size())) return;
    const Sub &s = m_subs[size_t(si)];
    if (ty < s.ty0 || ty > s.ty1) return;
    auto off = [&](uint64_t idx) -> uint64_t {
        if (idx >= s.count) return s.size;
        const uint8_t *q = m_d + s.start + (m_debug ? 16 : 0) + idx * 5;
        uint64_t v = 0;
        for (int i = 0; i < 5; i++) v = (v << 8) | q[i];
        return v & 0x7fffffffffULL;
    };
    const uint64_t a = s.start + off(uint64_t(ty - s.ty0) * s.cols), b = s.start + off(uint64_t(ty - s.ty0 + 1) * s.cols);
    const uint64_t pg = uint64_t(sysconf(_SC_PAGESIZE));
    const uint64_t a2 = (a + pg - 1) / pg * pg, b2 = b / pg * pg;
    if (b2 > a2 && b2 <= uint64_t(m_size)) madvise(const_cast<uint8_t *>(m_d) + a2, b2 - a2, MADV_DONTNEED);
#else
    (void)si; (void)ty;
#endif
}

// ---- tile decoding
static std::string cleanName(const std::string &s) {         // default name only (before the first \r of the multilingual list), controls to blanks
    std::string o;
    for (unsigned char ch : s) {
        if (ch == '\r' || ch == '\b') break;
        if (ch < 32) ch = ' ';
        if (ch == ' ' && (o.empty() || o.back() == ' ')) continue;
        o += char(ch);
    }
    while (!o.empty() && o.back() == ' ') o.pop_back();
    return o;
}

namespace {
struct Xf {                                                   // microdegrees to tile units
    int32_t lat0, lon0, lat1, lon1;
    double Y[33];
    int base;
    void init(int b, uint32_t tx, uint32_t ty) {
        base = b;
        lat0 = int32_t(tileLat(ty, b) * 1e6); lat1 = int32_t(tileLat(ty + 1, b) * 1e6);
        lon0 = int32_t(tileLon(tx, b) * 1e6); lon1 = int32_t(tileLon(tx + 1, b) * 1e6);
        double m0 = mercY(lat0 / 1e6), m1 = mercY(lat1 / 1e6);
        for (int i = 0; i <= 32; i++) Y[i] = (mercY((lat0 + (lat1 - lat0) * double(i) / 32.0) / 1e6) - m0) / (m1 - m0) * EXT;
    }
    static int16_t clampI(double v) { return int16_t(v < -32000 ? -32000 : v > 32000 ? 32000 : std::lround(v)); }
    double xd(int32_t lon) const { return double(lon - lon0) * EXT / double(lon1 - lon0); }
    double yd(int32_t lat) const {
        double t = double(lat - lat0) / double(lat1 - lat0) * 32.0;
        int i = int(std::floor(t));
        if (i < 0) i = 0;
        if (i > 31) i = 31;
        return Y[i] + (Y[i + 1] - Y[i]) * (t - i);
    }
    int16_t x(int32_t lon) const { return clampI(xd(lon)); }
    int16_t y(int32_t lat) const { return clampI(yd(lat)); }
};
}

struct TagIds { uint8_t n = 0; uint32_t id[15]; };

static bool readTags(File::Cur &c, int n, const std::vector<TagInfo> &tb, TagIds &out) {
    out.n = 0;
    for (int i = 0; i < n; i++) {
        uint32_t id = c.vu();
        if (c.bad || id >= tb.size()) return false;
        out.id[out.n++] = id;
    }
    for (int i = 0; i < out.n; i++) {                         // variable values: skip them (no style uses them)
        switch (tb[out.id[i]].wild) {
        case 'b': c.u8(); break;
        case 'h': c.u16(); break;
        case 'i': case 'f': c.u32(); break;
        case 's': c.str(); break;
        default: break;
        }
    }
    return !c.bad;
}

// Ways are stored whole in every tile they touch, so a long road would be drawn once per tile: cut a polyline to the tile
// plus a margin (Liang-Barsky per segment). Runs of points come out in runs (x,y pairs).
static void clipPolyline(const std::vector<double> &P, double lo, double hi, std::vector<std::vector<double>> &runs) {
    runs.clear();
    std::vector<double> cur;
    const size_t n = P.size() / 2;
    for (size_t i = 0; i + 1 < n; i++) {
        double x0 = P[2 * i], y0 = P[2 * i + 1], dx = P[2 * i + 2] - x0, dy = P[2 * i + 3] - y0;
        double t0 = 0, t1 = 1;
        const double pp[4] = {-dx, dx, -dy, dy}, qq[4] = {x0 - lo, hi - x0, y0 - lo, hi - y0};
        bool in = true;
        for (int k = 0; k < 4 && in; k++) {
            if (pp[k] == 0) { if (qq[k] < 0) in = false; }
            else {
                double r = qq[k] / pp[k];
                if (pp[k] < 0) { if (r > t1) in = false; else if (r > t0) t0 = r; }
                else { if (r < t0) in = false; else if (r < t1) t1 = r; }
            }
        }
        if (!in) { if (cur.size() >= 4) runs.push_back(cur); cur.clear(); continue; }
        double ax = x0 + t0 * dx, ay = y0 + t0 * dy, bx = x0 + t1 * dx, by = y0 + t1 * dy;
        if (!cur.empty() && (cur[cur.size() - 2] != ax || cur[cur.size() - 1] != ay)) { if (cur.size() >= 4) runs.push_back(cur); cur.clear(); }
        if (cur.empty()) { cur.push_back(ax); cur.push_back(ay); }
        cur.push_back(bx); cur.push_back(by);
    }
    if (cur.size() >= 4) runs.push_back(cur);
}

bool File::decode(int si, uint32_t tx, uint32_t ty, int z, bool buildings, bool forSearch, Tile &out) const {
    if (!m_ok || si < 0 || si >= int(m_subs.size())) return false;
    const Sub &s = m_subs[size_t(si)];
    if (tx < s.tx0 || tx > s.tx1 || ty < s.ty0 || ty > s.ty1) return false;
    const uint64_t idx = uint64_t(ty - s.ty0) * s.cols + (tx - s.tx0);
    const uint8_t *sub = m_d + s.start;
    const uint8_t *ip = sub + (m_debug ? 16 : 0) + idx * 5;
    auto be40 = [](const uint8_t *q) { uint64_t v = 0; for (int i = 0; i < 5; i++) v = (v << 8) | q[i]; return v; };
    const uint64_t MASK = 0x7fffffffffULL;
    const uint64_t e0 = be40(ip);
    const bool water = (e0 >> 39) & 1;
    const uint64_t off0 = e0 & MASK, off1 = idx + 1 < s.count ? (be40(ip + 5) & MASK) : s.size;
    out = Tile();
    Xf xf;
    xf.init(s.base, tx, ty);
    if (water && !forSearch) {                                 // the whole tile is sea: one big rectangle with some overlap
        const int a = -40, b = EXT + 40;
        out.xy = {int16_t(a), int16_t(a), int16_t(b), int16_t(a), int16_t(b), int16_t(b), int16_t(a), int16_t(b)};
        out.rings.push_back({0, 4}); out.areas.push_back({3, 0, 1});
    }
    if (off1 <= off0 || off1 > s.size) return true;           // empty tile
    const uint8_t *tend = sub + off1;
    Cur c(sub + off0, tend);
    if (m_debug) c.skip(32);
    const int rows = s.maxZ - s.minZ + 1;
    const int zrow = forSearch ? rows - 1 : std::max(0, std::min(rows - 1, z - s.minZ));
    uint32_t nPoi = 0, nWay = 0;
    for (int r = 0; r < rows; r++) {
        uint32_t a = c.vu(), b = c.vu();
        if (r <= zrow) { nPoi += a; nWay += b; }
    }
    const uint32_t firstWay = c.vu();
    if (c.bad) return false;
    const uint8_t *wayStart = c.p + firstWay;
    if (wayStart > tend) return false;
    const double mpu = 40075016.686 / std::ldexp(1.0, s.base) / EXT * std::cos((xf.lat0 + xf.lat1) / 2e6 * M_PI / 180.0);   // metres per unit

    // POIs: place names, a few kinds of named places
    for (uint32_t i = 0; i < nPoi && !c.bad && c.p < wayStart; i++) {
        if (m_debug) c.skip(32);
        int32_t dlat = c.vs(), dlon = c.vs();
        uint8_t special = c.u8();
        TagIds ids;
        if (!readTags(c, special & 0x0f, m_poiTags, ids)) return true;
        uint8_t flags = c.u8();
        std::string name;
        if (flags & 0x80) name = cleanName(c.str());
        if (flags & 0x40) c.str();
        if (flags & 0x20) c.vs();
        if (name.empty()) continue;
        int kind = -1;
        for (int k = 0; k < ids.n && kind < 0; k++) if (m_poiTags[ids.id[k]].place != 255) kind = m_poiTags[ids.id[k]].place;
        if (kind < 0) for (int k = 0; k < ids.n; k++) if (forSearch ? m_poiTags[ids.id[k]].poiSearch || m_poiTags[ids.id[k]].poiLabel : m_poiTags[ids.id[k]].poiLabel) { kind = 5; break; }
        if (kind < 0) continue;
        out.labels.push_back({uint8_t(kind), xf.x(xf.lon0 + dlon), xf.y(xf.lat0 + dlat), name});
    }
    if (c.bad) return true;
    // ways
    Cur w(wayStart, tend);
    std::vector<double> pts;
    std::vector<std::vector<double>> runs;
    for (uint32_t i = 0; i < nWay && !w.bad; i++) {
        if (m_debug) w.skip(32);
        uint32_t size = w.vu();
        if (w.bad || size > uint64_t(w.end - w.p)) break;
        const uint8_t *wend = w.p + size;
        Cur c2(w.p, wend);
        c2.u16();                                              // sub tile bitmap
        uint8_t special = c2.u8();
        TagIds ids;
        if (!readTags(c2, special & 0x0f, m_wayTags, ids)) { w.p = wend; continue; }
        uint8_t flags = c2.u8();
        std::string name;
        if (flags & 0x80) name = cleanName(c2.str());
        if (flags & 0x40) c2.str();
        if (flags & 0x20) c2.str();
        const bool hasLp = (flags & 0x10) != 0;
        if (hasLp) { c2.vs(); c2.vs(); }
        uint32_t nData = (flags & 0x08) ? c2.vu() : 1;
        const bool dbl = (flags & 0x04) != 0;
        w.p = wend;
        if (c2.bad) continue;
        // what is it?
        int road = 255, rail = 255, area = 255;
        bool coast = false, sea = false, nosea = false, service = false, anyArea = false;
        for (int k = 0; k < ids.n; k++) {
            const TagInfo &t = m_wayTags[ids.id[k]];
            if (t.road < road) road = t.road;
            if (t.rail < rail) rail = t.rail;
            if (t.area < area) area = t.area;
            coast |= t.coast; sea |= t.sea; nosea |= t.nosea; service |= t.service; anyArea |= t.poiSearch;
        }
        enum { NONE, ROAD, RAIL, COAST, AREA, NAMEDAREA } what = NONE;
        int type = 0, akind = 0;
        if (sea || nosea) { what = AREA; akind = sea ? 3 : 4; }       // sea and the land cut out of it: painted first
        else if (road != 255) {
            what = ROAD; type = road;
            if (!forSearch && ((type == 5 && z < 15) || (type == 4 && z < 13))) what = NONE;     // not drawn at this zoom
        } else if (rail != 255) { if (!service) { what = RAIL; type = rail; } }
        else if (coast) what = COAST;
        else if (area != 255) {
            akind = area; what = AREA;
            if (area == 2 && (!buildings || forSearch)) what = NONE;
            if (forSearch && area != 2 && name.empty()) what = NONE;
        } else if (forSearch && anyArea && !name.empty()) what = NAMEDAREA;
        if (what == NONE) continue;
        if (forSearch && name.empty() && what != NONE) {                    // unnamed geometry is of no use for the name index
            continue;
        }
        if (forSearch && what != ROAD && what != NAMEDAREA && what != AREA) continue;
        // geometry
        bool first = true;
        int firstAreaRing = -1;
        double lenUnits = 0; int16_t midX = 0, midY = 0; bool haveMid = false;
        int16_t fx = 0, fy = 0; bool haveFirst = false;
        for (uint32_t d = 0; d < nData && !c2.bad; d++) {
            uint32_t nRings = c2.vu();
            const int ring0 = int(out.rings.size());
            int addedRings = 0;
            for (uint32_t r = 0; r < nRings && !c2.bad; r++) {
                uint32_t nn = c2.vu();
                if (c2.bad || nn > 200000) { c2.bad = true; break; }
                pts.clear();
                int32_t lat = 0, lon = 0, dLat = 0, dLon = 0;
                for (uint32_t k = 0; k < nn; k++) {
                    int32_t a = c2.vs(), b = c2.vs();
                    if (k == 0) { lat = xf.lat0 + a; lon = xf.lon0 + b; }
                    else if (dbl) { dLat += a; dLon += b; lat += dLat; lon += dLon; }
                    else { lat += a; lon += b; }
                    pts.push_back(xf.xd(lon)); pts.push_back(xf.yd(lat));
                }
                if (c2.bad || nn < 2) continue;
                if (first) { fx = Xf::clampI(pts[0]); fy = Xf::clampI(pts[1]); haveFirst = true; first = false; }
                if (what == ROAD || what == RAIL || what == COAST) {
                    bool outside = false;
                    for (size_t q = 0; q < pts.size() && !outside; q++) outside = pts[q] < -300 || pts[q] > EXT + 300;
                    if (outside) clipPolyline(pts, -300, EXT + 300, runs);
                    else { runs.resize(1); runs[0] = pts; }
                    for (const auto &run : runs) {
                        int off = int(out.xy.size());
                        for (double v : run) out.xy.push_back(Xf::clampI(v));
                        out.lines.push_back({uint8_t(what == COAST ? 8 : type), off, int(run.size() / 2)});
                    }
                    if (what == ROAD && !haveMid && !runs.empty()) {
                        const std::vector<double> &pts = runs[0];
                        const uint32_t nn = uint32_t(pts.size() / 2);                       // half way along the first line, for the street name
                        double tot = 0;
                        for (uint32_t k = 1; k < nn; k++) tot += std::hypot(double(pts[2 * k] - pts[2 * k - 2]), double(pts[2 * k + 1] - pts[2 * k - 1]));
                        lenUnits = tot;
                        double acc = 0;
                        for (uint32_t k = 1; k < nn; k++) {
                            double dd = std::hypot(double(pts[2 * k] - pts[2 * k - 2]), double(pts[2 * k + 1] - pts[2 * k - 1]));
                            if (acc + dd >= tot / 2) {
                                double f = dd > 0 ? (tot / 2 - acc) / dd : 0;
                                midX = Xf::clampI(pts[2 * k - 2] + (pts[2 * k] - pts[2 * k - 2]) * f); midY = Xf::clampI(pts[2 * k - 1] + (pts[2 * k + 1] - pts[2 * k - 1]) * f);
                                break;
                            }
                            acc += dd;
                        }
                        haveMid = true;
                    }
                } else if (nn >= 3 && (what == AREA || what == NAMEDAREA)) {
                    if (what == NAMEDAREA) continue;
                    int off = int(out.xy.size());
                    for (double v : pts) out.xy.push_back(Xf::clampI(v));
                    out.rings.push_back({off, int(nn)});
                    addedRings++;
                    if (firstAreaRing < 0) firstAreaRing = int(out.rings.size()) - 1;
                }
            }
            if (what == AREA && addedRings > 0) out.areas.push_back({uint8_t(akind), ring0, addedRings});
        }
        if (c2.bad) continue;
        // names: streets, and named parks, lakes and places for search
        if (!name.empty()) {
            if (what == ROAD && haveMid && (forSearch ? type <= 5 : type <= 4)) {
                if (forSearch || lenUnits * mpu >= 60) out.labels.push_back({4, midX, midY, name});
            } else if (forSearch && (what == AREA || what == NAMEDAREA) && !sea && !nosea && haveFirst) {
                out.labels.push_back({5, fx, fy, name});
            }
        }
    }
    if (forSearch) { out.xy.clear(); out.rings.clear(); out.areas.clear(); out.lines.clear(); }
    return true;
}

// ---- check a downloaded file
bool checkFile(const std::string &path, std::string *err) {
    FILE *f = fopen(path.c_str(), "rb");
    auto fail = [&](const char *m) { if (err) *err = m; return false; };
    if (!f) return fail("cannot open");
    uint8_t hd[8192];
    size_t n = fread(hd, 1, sizeof hd, f);
    fseek(f, 0, SEEK_END);
    long long total = ftell(f);
    fclose(f);
    if (n < 100 || memcmp(hd, "mapsforge binary OSM", 20) != 0) return fail("not a Mapsforge map file");
    uint64_t fs = 0;
    for (int i = 0; i < 8; i++) fs = (fs << 8) | hd[28 + i];
    int version = int((uint32_t(hd[24]) << 24) | (uint32_t(hd[25]) << 16) | (uint32_t(hd[26]) << 8) | hd[27]);
    if (version < 3 || version > 5) return fail("unsupported Mapsforge version");
    if (fs != uint64_t(total)) return fail("the file is incomplete or damaged");
    return true;
}

// ---- search index
static const size_t kMaxNames = 2500000;

static uint64_t hashKey(const std::string &s, int a, int b, int k) {
    uint64_t h = 1469598103934665603ULL;
    for (unsigned char c : s) { h ^= c; h *= 1099511628211ULL; }
    h ^= uint64_t(uint32_t(a)) * 0x9E3779B97F4A7C15ULL; h *= 1099511628211ULL;
    h ^= uint64_t(uint32_t(b)) * 0xC2B2AE3D27D4EB4FULL; h *= 1099511628211ULL;
    h ^= uint64_t(k); h *= 1099511628211ULL;
    return h;
}

bool buildSearchIndex(const File &f, int64_t mapSize, const std::string &outPath, const std::function<void(int)> &progress,
                      const std::atomic<bool> &cancel, std::string *summary) {
    using namespace mappack;
    struct Ent { uint32_t off; int32_t lon, lat; uint8_t kind; };
    std::vector<Ent> ents;
    std::string pool;                                           // display names, NUL terminated
    std::unordered_set<uint64_t> seen;
    uint64_t total = 0, done = 0;
    for (int i = 0; i < f.subCount(); i++) total += f.sub(i).count;
    if (total == 0) total = 1;
    Tile t;
    int lastPct = -1;
    bool capped = false;
    for (int si = 0; si < f.subCount() && !cancel; si++) {
        const Sub &s = f.sub(si);
        for (uint32_t ty = s.ty0; ty <= s.ty1 && !cancel; ty++)
            for (uint32_t tx = s.tx0; tx <= s.tx1; tx++) {
                done++;
                if ((done & 63) == 0) {
                    int pct = int(done * 100 / total);
                    if (pct != lastPct) { lastPct = pct; if (progress) progress(pct); }
                    if (cancel) break;
                }
                if (tx == s.tx0 && ty > s.ty0) f.dropRow(si, ty - 1);
                if (!f.decode(si, tx, ty, s.maxZ, false, true, t)) continue;
                for (const Lab &l : t.labels) {
                    double lon, lat;
                    File::unitToLonLat(s.base, tx, ty, l.x, l.y, lon, lat);
                    const double cell = l.kind == 5 ? 0.002 : 0.02;
                    if (!seen.insert(hashKey(l.name, int(std::floor(lon / cell)), int(std::floor(lat / cell)), l.kind)).second) continue;
                    if (ents.size() >= kMaxNames && l.kind >= 4 && l.kind != 6) { capped = true; continue; }   // places always get in
                    ents.push_back({uint32_t(pool.size()), int32_t(std::lround(lon * 1e7)), int32_t(std::lround(lat * 1e7)), l.kind});
                    pool += l.name; pool += '\0';
                }
            }
    }
    if (cancel) return false;
    if (progress) progress(100);
    seen = std::unordered_set<uint64_t>();
    // records for the whole name and for each later word, sorted by the folded key
    std::string blob;
    std::vector<SearchRec> recs;
    recs.reserve(ents.size() * 2);
    for (const Ent &e : ents) {
        std::string name(pool.c_str() + e.off);
        std::string fo = fold(name);
        if (fo.empty()) continue;
        uint32_t keyOff = uint32_t(blob.size());
        blob += fo; blob += '\0';
        uint32_t nameOff = keyOff;
        if (fo != name) { nameOff = uint32_t(blob.size()); blob += name; blob += '\0'; }
        recs.push_back({keyOff, nameOff, e.lon, e.lat, e.kind, {0, 0, 0}});
        for (size_t i = 1; i + 2 < fo.size(); i++)
            if ((fo[i - 1] == ' ' || fo[i - 1] == '-') && fo[i] != ' ' && fo[i] != '-')
                recs.push_back({keyOff + uint32_t(i), nameOff, e.lon, e.lat, e.kind, {0, 0, 0}});
    }
    std::vector<Ent>().swap(ents);
    std::string().swap(pool);
    const char *b = blob.data();
    std::stable_sort(recs.begin(), recs.end(), [&](const SearchRec &x, const SearchRec &y) { return strcmp(b + x.keyOff, b + y.keyOff) < 0; });
    if (blob.size() >= 0xFFFFFFF0u) return false;
    SearchIndexHeader h;
    memset(&h, 0, sizeof h);
    memcpy(h.magic, "OMS1", 4);
    h.version = 1; h.mapSize = uint64_t(mapSize); h.mapDate = uint64_t(f.dateMs());
    h.recOff = sizeof h; h.recCount = recs.size(); h.blobOff = h.recOff + recs.size() * sizeof(SearchRec); h.blobLen = blob.size();
    std::string tmp = outPath + ".tmp";
    FILE *o = fopen(tmp.c_str(), "wb");
    if (!o) return false;
    bool ok = fwrite(&h, sizeof h, 1, o) == 1 && (recs.empty() || fwrite(recs.data(), sizeof(SearchRec), recs.size(), o) == recs.size())
              && (blob.empty() || fwrite(blob.data(), 1, blob.size(), o) == blob.size());
    ok = (fclose(o) == 0) && ok;
    if (!ok || rename(tmp.c_str(), outPath.c_str()) != 0) { remove(tmp.c_str()); return false; }
    if (summary) {
        char buf[160];
        snprintf(buf, sizeof buf, "%zu records, %zu name bytes%s", recs.size(), blob.size(), capped ? " (street list capped)" : "");
        *summary = buf;
    }
    return true;
}

}  // namespace mapsforge
