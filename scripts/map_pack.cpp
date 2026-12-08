// Converter: OpenStreetMap extract (.osm.pbf) -> OpenMove map pack (map.omp + pack.json).
//   map_pack <filtered.osm.pbf> <out-dir> <id> <name>
// Streams the PBF once with libosmium (multipolygons assembled by libosmium), cuts every feature into tiles on a
// fixed lon/lat grid at several detail levels, simplifies it per level (Douglas-Peucker), quantizes coordinates
// to a 16384 grid per tile (varint deltas) and writes zlib-compressed tiles, a tile index and a sorted search
// index. Format: rmshell/mappack.h and docs/maps.md. Build: see scripts/build-map-pack.sh.
// Map data (c) OpenStreetMap contributors, ODbL.
#include <osmium/area/assembler.hpp>
#include <osmium/area/multipolygon_manager.hpp>
#include <osmium/handler/node_locations_for_ways.hpp>
#include <osmium/index/map/flex_mem.hpp>
#include <osmium/io/any_input.hpp>
#include <osmium/relations/manager_util.hpp>
#include <osmium/visitor.hpp>
#include <zlib.h>

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <map>
#include <string>
#include <unordered_set>
#include <vector>

#include "../rmshell/mappack.h"

using namespace mappack;
struct Pt { double x, y; };

// ---- levels
struct Lvl { double tw, th, tol; };            // tile size in degrees, simplification tolerance in metres
static const Lvl LV[NLEVELS] = {{1.0, 0.5, 120.0}, {0.25, 0.125, 15.0}, {0.0625, 0.03125, 0.8}, {0.0625, 0.03125, 0.7}};
static const double PAD = 0.004;               // tiles overlap a little (in tile units) so antialiased seams do not show

struct Label { int x, y, pri; std::string name; };
struct TileBuf {
    std::vector<uint8_t> area[AREA_KINDS], line[LINE_TYPES];
    uint32_t nArea[AREA_KINDS] = {}, nLine[LINE_TYPES] = {};
    std::vector<Label> label[LABEL_KINDS];
};
typedef std::pair<int, uint64_t> TileKey;        // level, (ty << 32 | tx)
static std::map<TileKey, TileBuf> tiles;

static double minLon = 181, minLat = 91, maxLon = -181, maxLat = -91;
static uint64_t nRoads = 0, nAreas = 0, nLabels = 0, nRail = 0;

static TileBuf &tile(int lv, int tx, int ty) { return tiles[TileKey(lv, (uint64_t(ty) << 32) | uint32_t(tx))]; }

// ---- geometry helpers
static void toMetres(const std::vector<Pt> &g, std::vector<Pt> &m) {
    double k = 111320.0 * std::cos(g[0].y * M_PI / 180.0);
    m.resize(g.size());
    for (size_t i = 0; i < g.size(); i++) m[i] = {(g[i].x - g[0].x) * k, (g[i].y - g[0].y) * 110574.0};
}
static double segDist(const Pt &p, const Pt &a, const Pt &b) {
    double dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy;
    double t = l > 0 ? ((p.x - a.x) * dx + (p.y - a.y) * dy) / l : 0;
    t = std::max(0.0, std::min(1.0, t));
    double ex = a.x + t * dx - p.x, ey = a.y + t * dy - p.y;
    return std::sqrt(ex * ex + ey * ey);
}
// Douglas-Peucker on an open polyline (ends kept). Returns kept indices.
static void dp(const std::vector<Pt> &m, double tol, std::vector<size_t> &keep) {
    keep.clear();
    size_t n = m.size();
    if (n <= 2 || tol <= 0) { for (size_t i = 0; i < n; i++) keep.push_back(i); return; }
    std::vector<char> k(n, 0);
    k[0] = k[n - 1] = 1;
    std::vector<std::pair<size_t, size_t>> st;
    st.push_back({0, n - 1});
    while (!st.empty()) {
        auto [a, b] = st.back(); st.pop_back();
        double best = -1; size_t bi = 0;
        for (size_t i = a + 1; i < b; i++) { double d = segDist(m[i], m[a], m[b]); if (d > best) { best = d; bi = i; } }
        if (best > tol) { k[bi] = 1; st.push_back({a, bi}); st.push_back({bi, b}); }
    }
    for (size_t i = 0; i < n; i++) if (k[i]) keep.push_back(i);
}
static double lengthM(const std::vector<Pt> &m) {
    double l = 0;
    for (size_t i = 1; i < m.size(); i++) l += std::hypot(m[i].x - m[i - 1].x, m[i].y - m[i - 1].y);
    return l;
}
static double bboxAreaM2(const std::vector<Pt> &m) {
    double a = 1e18, b = 1e18, c = -1e18, d = -1e18;
    for (auto &p : m) { a = std::min(a, p.x); c = std::max(c, p.x); b = std::min(b, p.y); d = std::max(d, p.y); }
    return (c - a) * (d - b);
}
// simplify a line (lon/lat) -> grid coordinates for a level
static void simplifyLine(const std::vector<Pt> &g, double tol, std::vector<Pt> &out) {
    std::vector<Pt> m; toMetres(g, m);
    std::vector<size_t> k; dp(m, tol, k);
    out.clear();
    for (size_t i : k) out.push_back(g[i]);
}
// closed ring (no repeated end point): split at the farthest point from the first, simplify both halves
static bool simplifyRing(const std::vector<Pt> &g, double tol, std::vector<Pt> &out) {
    out.clear();
    if (g.size() < 3) return false;
    std::vector<Pt> m; toMetres(g, m);
    if (tol > 0 && g.size() > 4) {
        size_t far = 1; double best = -1;
        for (size_t i = 1; i < m.size(); i++) { double d = std::hypot(m[i].x, m[i].y); if (d > best) { best = d; far = i; } }
        std::vector<Pt> h1(m.begin(), m.begin() + far + 1), h2(m.begin() + far, m.end());
        h2.push_back(m[0]);
        std::vector<size_t> k1, k2; dp(h1, tol, k1); dp(h2, tol, k2);
        for (size_t i : k1) out.push_back(g[i]);
        for (size_t j = 1; j + 1 < k2.size(); j++) out.push_back(g[far + k2[j]]);
    } else out = g;
    return out.size() >= 3;
}

// ---- clipping against the padded unit cell [-PAD, 1+PAD]
static void clipRing(const std::vector<Pt> &in, double x0, double y0, std::vector<Pt> &out) {
    std::vector<Pt> a = in, b;
    for (int side = 0; side < 4 && !a.empty(); side++) {
        b.clear();
        auto inside = [&](const Pt &p) {
            switch (side) { case 0: return p.x >= x0 - PAD; case 1: return p.x <= x0 + 1 + PAD;
                            case 2: return p.y >= y0 - PAD; default: return p.y <= y0 + 1 + PAD; }
        };
        auto cut = [&](const Pt &p, const Pt &q) {
            double v = side == 0 ? x0 - PAD : side == 1 ? x0 + 1 + PAD : side == 2 ? y0 - PAD : y0 + 1 + PAD;
            if (side < 2) { double t = (v - p.x) / (q.x - p.x); return Pt{v, p.y + t * (q.y - p.y)}; }
            double t = (v - p.y) / (q.y - p.y); return Pt{p.x + t * (q.x - p.x), v};
        };
        for (size_t i = 0; i < a.size(); i++) {
            const Pt &cur = a[i], &prev = a[(i + a.size() - 1) % a.size()];
            bool ci = inside(cur), pi = inside(prev);
            if (ci) { if (!pi) b.push_back(cut(prev, cur)); b.push_back(cur); }
            else if (pi) b.push_back(cut(prev, cur));
        }
        a.swap(b);
    }
    out.swap(a);
}
// Liang-Barsky: pieces of a polyline inside the padded cell
static void clipLine(const std::vector<Pt> &in, double x0, double y0, std::vector<std::vector<Pt>> &out) {
    out.clear();
    const double xa = x0 - PAD, xb = x0 + 1 + PAD, ya = y0 - PAD, yb = y0 + 1 + PAD;
    bool cont = false;
    for (size_t i = 0; i + 1 < in.size(); i++) {
        const Pt &p = in[i], &q = in[i + 1];
        double t0 = 0, t1 = 1, dx = q.x - p.x, dy = q.y - p.y;
        double pp[4] = {-dx, dx, -dy, dy}, qq[4] = {p.x - xa, xb - p.x, p.y - ya, yb - p.y};
        bool vis = true;
        for (int k = 0; k < 4 && vis; k++) {
            if (pp[k] == 0) { if (qq[k] < 0) vis = false; }
            else { double r = qq[k] / pp[k]; if (pp[k] < 0) { if (r > t1) vis = false; else if (r > t0) t0 = r; } else { if (r < t0) vis = false; else if (r < t1) t1 = r; } }
        }
        if (!vis) { cont = false; continue; }
        Pt a{p.x + t0 * dx, p.y + t0 * dy}, b{p.x + t1 * dx, p.y + t1 * dy};
        if (!cont || t0 > 0) { out.emplace_back(); out.back().push_back(a); }
        out.back().push_back(b);
        cont = t1 >= 1;
    }
}

// ---- encoding
static void encPoints(std::vector<uint8_t> &buf, const std::vector<Pt> &g, double x0, double y0, bool ring, int &count) {
    std::vector<std::pair<int, int>> q;
    for (const Pt &p : g) {
        int x = (int)std::lround((p.x - x0) * EXT), y = (int)std::lround((p.y - y0) * EXT);
        if (!q.empty() && q.back().first == x && q.back().second == y) continue;
        q.push_back({x, y});
    }
    if (ring && q.size() > 1 && q.front() == q.back()) q.pop_back();
    count = (int)q.size();
    if (count < (ring ? 3 : 2)) { count = 0; return; }
    putVar(buf, q.size());
    int px = 0, py = 0;
    for (auto &p : q) { putVar(buf, zig(p.first - px)); putVar(buf, zig(p.second - py)); px = p.first; py = p.second; }
}
static Pt grid(double lon, double lat, int lv) { return {(lon + 180.0) / LV[lv].tw, (90.0 - lat) / LV[lv].th}; }
static void grow(double lon, double lat) {
    minLon = std::min(minLon, lon); maxLon = std::max(maxLon, lon); minLat = std::min(minLat, lat); maxLat = std::max(maxLat, lat);
}
static void tileRange(const std::vector<Pt> &g, int &tx0, int &tx1, int &ty0, int &ty1) {
    double a = 1e18, b = 1e18, c = -1e18, d = -1e18;
    for (auto &p : g) { a = std::min(a, p.x); c = std::max(c, p.x); b = std::min(b, p.y); d = std::max(d, p.y); }
    tx0 = std::max(0, (int)std::ceil(a - 1 - PAD)); tx1 = (int)std::floor(c + PAD);
    ty0 = std::max(0, (int)std::ceil(b - 1 - PAD)); ty1 = (int)std::floor(d + PAD);
}

// a line feature at the levels in [l0, l1] (type = line type)
static void addLine(int type, int l0, int l1, const std::vector<Pt> &lonlat) {
    if (lonlat.size() < 2) return;
    for (int lv = l0; lv <= l1; lv++) {
        std::vector<Pt> s, g;
        simplifyLine(lonlat, LV[lv].tol, s);
        if (s.size() < 2) continue;
        for (auto &p : s) g.push_back(grid(p.x, p.y, lv));
        int tx0, tx1, ty0, ty1; tileRange(g, tx0, tx1, ty0, ty1);
        std::vector<std::vector<Pt>> pieces;
        for (int ty = ty0; ty <= ty1; ty++) for (int tx = tx0; tx <= tx1; tx++) {
            clipLine(g, tx, ty, pieces);
            for (auto &pc : pieces) {
                TileBuf *tb = nullptr;
                std::vector<uint8_t> tmp; int cnt;
                encPoints(tmp, pc, tx, ty, false, cnt);
                if (!cnt) continue;
                tb = &tile(lv, tx, ty);
                tb->line[type].insert(tb->line[type].end(), tmp.begin(), tmp.end());
                tb->nLine[type]++;
            }
        }
    }
}
// a polygon (rings[0] outer, then holes; lon/lat, no repeated end point) at the levels in [l0, l1]
static void addPolygon(int kind, int l0, int l1, const std::vector<std::vector<Pt>> &rings, const double minArea[NLEVELS]) {
    std::vector<Pt> m; toMetres(rings[0], m);
    double area = bboxAreaM2(m);
    for (int lv = l0; lv <= l1; lv++) {
        if (area < minArea[lv]) continue;
        std::vector<std::vector<Pt>> g;
        for (size_t r = 0; r < rings.size(); r++) {
            std::vector<Pt> s;
            if (!simplifyRing(rings[r], LV[lv].tol, s)) { if (r == 0) break; continue; }
            if (r > 0) { std::vector<Pt> mm; toMetres(s, mm); if (bboxAreaM2(mm) < LV[lv].tol * LV[lv].tol * 4) continue; }
            std::vector<Pt> gg;
            for (auto &p : s) gg.push_back(grid(p.x, p.y, lv));
            g.push_back(gg);
        }
        if (g.empty()) continue;
        int tx0, tx1, ty0, ty1; tileRange(g[0], tx0, tx1, ty0, ty1);
        for (int ty = ty0; ty <= ty1; ty++) for (int tx = tx0; tx <= tx1; tx++) {
            std::vector<uint8_t> rec; int nr = 0;
            std::vector<Pt> c;
            for (size_t r = 0; r < g.size(); r++) {
                clipRing(g[r], tx, ty, c);
                if (c.size() < 3) { if (r == 0) { nr = -1; break; } continue; }
                std::vector<uint8_t> tmp; int cnt;
                encPoints(tmp, c, tx, ty, true, cnt);
                if (!cnt) { if (r == 0) { nr = -1; break; } continue; }
                rec.insert(rec.end(), tmp.begin(), tmp.end()); nr++;
            }
            if (nr <= 0) continue;
            TileBuf &tb = tile(lv, tx, ty);
            putVar(tb.area[kind], nr);
            tb.area[kind].insert(tb.area[kind].end(), rec.begin(), rec.end());
            tb.nArea[kind]++;
        }
    }
}
static void addLabel(int kind, int l0, int l1, double lon, double lat, const std::string &name, int pri) {
    for (int lv = l0; lv <= l1; lv++) {
        Pt g = grid(lon, lat, lv);
        int tx = (int)std::floor(g.x), ty = (int)std::floor(g.y);
        if (tx < 0 || ty < 0) continue;
        tile(lv, tx, ty).label[kind].push_back({(int)std::lround((g.x - tx) * EXT), (int)std::lround((g.y - ty) * EXT), pri, name});
    }
}

// ---- search entries
struct Entry { std::string name; int32_t lon, lat; uint8_t kind; };
static std::vector<Entry> entries;
static std::unordered_set<uint64_t> seenSearch, seenLabel;
static uint64_t hashKey(const std::string &s, int cx, int cy, int kind) {
    uint64_t h = 1469598103934665603ULL;
    for (unsigned char c : s) { h ^= c; h *= 1099511628211ULL; }
    h ^= uint64_t(uint32_t(cx)) * 0x9E3779B97F4A7C15ULL; h *= 1099511628211ULL;
    h ^= uint64_t(uint32_t(cy)) * 0xC2B2AE3D27D4EB4FULL; h *= 1099511628211ULL;
    h ^= uint64_t(kind); h *= 1099511628211ULL;
    return h;
}
static void addSearch(const std::string &name, double lon, double lat, int kind, double cell) {
    if (!seenSearch.insert(hashKey(name, (int)std::floor(lon / cell), (int)std::floor(lat / cell), kind)).second) return;
    entries.push_back({name, (int32_t)std::lround(lon * 1e7), (int32_t)std::lround(lat * 1e7), (uint8_t)kind});
}

// ---- OSM handler
static int roadClass(const char *hw) {
    static const std::map<std::string, int> R = {
        {"motorway", 0}, {"motorway_link", 0}, {"trunk", 1}, {"trunk_link", 1}, {"primary", 1}, {"primary_link", 1},
        {"secondary", 2}, {"secondary_link", 2}, {"tertiary", 3}, {"tertiary_link", 3},
        {"residential", 4}, {"unclassified", 4}, {"living_street", 4}, {"road", 4},
        {"service", 5}, {"footway", 5}, {"path", 5}, {"cycleway", 5}, {"pedestrian", 5}, {"track", 5}, {"steps", 5}};
    auto it = R.find(hw);
    return it == R.end() ? -1 : it->second;
}
static bool in(const char *v, std::initializer_list<const char *> l) { if (!v) return false; for (auto s : l) if (!strcmp(v, s)) return true; return false; }
static std::string clean(const char *s) {
    std::string o;
    for (const char *p = s; *p; p++) { unsigned char c = *p; if (c < 32) c = ' '; if (c == ' ' && (o.empty() || o.back() == ' ')) continue; o += char(c); }
    while (!o.empty() && o.back() == ' ') o.pop_back();
    return o;
}
static int priFromPop(const char *pop, int dflt) {
    if (!pop) return dflt;
    long n = atol(pop);
    if (n <= 0) return dflt;
    return std::min(255, (int)(std::log2((double)n) * 12));
}

struct Handler : public osmium::handler::Handler {
    void node(const osmium::Node &n) {
        if (!n.location().valid()) return;
        const osmium::TagList &t = n.tags();
        const char *name = t.get_value_by_key("name");
        if (!name || !*name) return;
        double lon = n.location().lon(), lat = n.location().lat();
        const char *place = t.get_value_by_key("place");
        const char *amenity = t.get_value_by_key("amenity");
        const char *tourism = t.get_value_by_key("tourism");
        const char *rail = t.get_value_by_key("railway");
        std::string nm = clean(name);
        if (nm.empty()) return;
        if (place) {
            int kind = !strcmp(place, "city") ? 0 : !strcmp(place, "town") ? 1 : !strcmp(place, "village") ? 2
                     : (!strcmp(place, "suburb") || !strcmp(place, "quarter") || !strcmp(place, "neighbourhood")) ? 3
                     : !strcmp(place, "hamlet") ? 6 : -1;
            if (kind < 0) return;
            int dflt = kind == 0 ? 130 : kind == 1 ? 100 : kind == 2 ? 70 : 40;
            int pri = priFromPop(t.get_value_by_key("population"), dflt);
            int l0 = kind <= 1 ? 0 : kind <= 3 ? 1 : 2;
            grow(lon, lat);
            addLabel(kind, l0, 2, lon, lat, nm, pri);
            addSearch(nm, lon, lat, kind, 0.02);
            nLabels++;
        } else if (in(amenity, {"cafe", "restaurant", "pharmacy", "hospital", "school", "bus_station", "fuel", "library", "post_office",
                                "police", "fire_station", "theatre", "cinema", "place_of_worship", "university", "townhall"})
                   || in(tourism, {"hotel", "museum", "attraction", "viewpoint", "castle", "information"}) || in(rail, {"station"})) {
            grow(lon, lat);
            int pri = in(rail, {"station"}) ? 90 : in(amenity, {"hospital", "university", "townhall"}) ? 70 : 40;
            addLabel(5, 2, 2, lon, lat, nm, pri);
            addSearch(nm, lon, lat, 5, 0.002);
            nLabels++;
        }
    }
    void way(const osmium::Way &w) {
        const osmium::TagList &t = w.tags();
        const char *hw = t.get_value_by_key("highway");
        const char *rail = t.get_value_by_key("railway");
        const char *nat = t.get_value_by_key("natural");
        int type = -1, l0 = 0, l1 = 2;
        if (hw) {
            int c = roadClass(hw);
            if (c < 0) return;
            type = c; l0 = c <= 1 ? 0 : c <= 3 ? 1 : 2;
        } else if (rail && !strcmp(rail, "rail")) {
            if (t.get_value_by_key("service")) return;
            const char *usage = t.get_value_by_key("usage");
            bool main = in(usage, {"main"}) || !usage;
            type = main ? 6 : 7; l0 = (usage && !strcmp(usage, "main")) ? 0 : 1;
        } else if (nat && !strcmp(nat, "coastline")) { type = 8; }
        else return;
        std::vector<Pt> pts;
        for (const auto &nr : w.nodes()) if (nr.location().valid()) pts.push_back({nr.location().lon(), nr.location().lat()});
        if (pts.size() < 2) return;
        for (auto &p : pts) grow(p.x, p.y);
        addLine(type, l0, l1, pts);
        if (type <= 5) nRoads++; else nRail++;
        const char *name = t.get_value_by_key("name");
        if (hw && name && *name && type <= 4) {
            std::vector<Pt> m; toMetres(pts, m);
            double len = lengthM(m);
            if (len < 60) return;
            std::string nm = clean(name);
            if (nm.empty()) return;
            // anchor: the point half way along the way
            double half = len / 2, acc = 0; size_t i = 1;
            for (; i < m.size(); i++) { double d = std::hypot(m[i].x - m[i - 1].x, m[i].y - m[i - 1].y); if (acc + d >= half) break; acc += d; }
            if (i >= pts.size()) i = pts.size() - 1;
            double lon = pts[i].x, lat = pts[i].y;
            addSearch(nm, lon, lat, 4, 0.02);
            if (seenLabel.insert(hashKey(nm, (int)std::floor(lon / 0.006), (int)std::floor(lat / 0.004), 4)).second)
                addLabel(4, 2, 2, lon, lat, nm, 50 - type * 8 + (int)std::min(40.0, len / 50));
        }
    }
    void area(const osmium::Area &a) {
        const osmium::TagList &t = a.tags();
        const char *nat = t.get_value_by_key("natural");
        const char *lu = t.get_value_by_key("landuse");
        const char *leis = t.get_value_by_key("leisure");
        int kind = -1;
        if ((nat && !strcmp(nat, "water")) || in(lu, {"reservoir", "basin"}) || t.get_value_by_key("water")
            || in(t.get_value_by_key("waterway"), {"riverbank"})) kind = 0;
        else if (in(leis, {"park", "garden", "playground", "pitch", "golf_course"})
                 || in(lu, {"forest", "meadow", "grass", "recreation_ground", "village_green", "orchard", "vineyard", "allotments"})
                 || in(nat, {"wood", "scrub"})) kind = 1;
        else if (t.get_value_by_key("building")) kind = 2;
        if (kind < 0) return;
        static const double minA[3][NLEVELS] = {{3e6, 5e4, 20, 0}, {2e7, 3e5, 300, 0}, {0, 0, 0, 12}};
        for (const auto &outer : a.outer_rings()) {
            std::vector<std::vector<Pt>> rings;
            auto conv = [&](const osmium::NodeRefList &l) {
                std::vector<Pt> r;
                for (const auto &nr : l) if (nr.location().valid()) r.push_back({nr.location().lon(), nr.location().lat()});
                if (r.size() > 1 && r.front().x == r.back().x && r.front().y == r.back().y) r.pop_back();
                return r;
            };
            std::vector<Pt> o = conv(outer);
            if (o.size() < 3) continue;
            rings.push_back(o);
            for (const auto &inner : a.inner_rings(outer)) { std::vector<Pt> r = conv(inner); if (r.size() >= 3) rings.push_back(r); }
            for (auto &p : o) grow(p.x, p.y);
            if (kind == 2) addPolygon(2, 3, 3, rings, minA[2]);
            else addPolygon(kind, 0, 2, rings, minA[kind]);
            nAreas++;
        }
    }
};

// ---- output
static std::vector<uint8_t> serialize(TileBuf &tb) {
    std::vector<uint8_t> out;
    for (int k = 0; k < AREA_KINDS; k++) { putVar(out, tb.nArea[k]); out.insert(out.end(), tb.area[k].begin(), tb.area[k].end()); }
    for (int t = 0; t < LINE_TYPES; t++) { putVar(out, tb.nLine[t]); out.insert(out.end(), tb.line[t].begin(), tb.line[t].end()); }
    for (int k = 0; k < LABEL_KINDS; k++) {
        auto &v = tb.label[k];
        std::stable_sort(v.begin(), v.end(), [](const Label &a, const Label &b) { return a.pri > b.pri; });
        putVar(out, v.size());
        for (auto &l : v) { putVar(out, l.x); putVar(out, l.y); putVar(out, l.name.size()); out.insert(out.end(), l.name.begin(), l.name.end()); }
    }
    return out;
}
static void wr(FILE *f, const void *p, size_t n) { if (fwrite(p, 1, n, f) != n) { perror("write"); exit(1); } }

int main(int argc, char **argv) {
    if (argc < 5) { fprintf(stderr, "usage: map_pack <filtered.osm.pbf> <out-dir> <id> <name>\n"); return 2; }
    std::string in = argv[1], dir = argv[2], id = argv[3], name = argv[4];
    time_t t0 = time(nullptr);
    {
        osmium::io::File input_file{in};
        osmium::area::Assembler::config_type cfg;
        osmium::area::MultipolygonManager<osmium::area::Assembler> mp{cfg};
        fprintf(stderr, "pass 1: relations\n");
        osmium::relations::read_relations(input_file, mp);
        typedef osmium::index::map::FlexMem<osmium::unsigned_object_id_type, osmium::Location> Index;
        Index index;
        osmium::handler::NodeLocationsForWays<Index> loc{index};
        loc.ignore_errors();
        Handler h;
        fprintf(stderr, "pass 2: features\n");
        osmium::io::Reader reader{input_file, osmium::osm_entity_bits::node | osmium::osm_entity_bits::way | osmium::osm_entity_bits::relation};
        osmium::apply(reader, loc, h, mp.handler([&](osmium::memory::Buffer &&b) { osmium::apply(b, h); }));
        reader.close();
    }
    fprintf(stderr, "features read in %lds: %llu roads, %llu rails/coast, %llu areas, %llu labels, %zu tiles\n", (long)(time(nullptr) - t0),
            (unsigned long long)nRoads, (unsigned long long)nRail, (unsigned long long)nAreas, (unsigned long long)nLabels, tiles.size());
    std::string path = dir + "/map.omp";
    FILE *f = fopen(path.c_str(), "wb");
    if (!f) { perror(path.c_str()); return 1; }
    Header hd; memset(&hd, 0, sizeof hd);
    memcpy(hd.magic, MAGIC, 4); hd.version = VERSION; hd.nLevels = NLEVELS;
    wr(f, &hd, sizeof hd);
    uint64_t pos = sizeof hd;
    std::vector<IndexEntry> idx[NLEVELS];
    std::vector<uint8_t> z;
    for (auto it = tiles.begin(); it != tiles.end();) {       // map order: level, then row, then column
        TileKey key = it->first;
        std::vector<uint8_t> raw = serialize(it->second);
        z.resize(compressBound(raw.size()));
        uLongf zl = z.size();
        compress2(z.data(), &zl, raw.data(), raw.size(), 6);
        wr(f, z.data(), zl);
        idx[key.first].push_back({uint32_t(key.second & 0xffffffff), uint32_t(key.second >> 32), pos, uint32_t(zl), uint32_t(raw.size())});
        pos += zl;
        it = tiles.erase(it);
    }
    for (int lv = 0; lv < NLEVELS; lv++) {
        hd.level[lv] = {uint32_t(std::lround(LV[lv].tw * 1e7)), uint32_t(std::lround(LV[lv].th * 1e7)), EXT, 0, pos, idx[lv].size()};
        wr(f, idx[lv].data(), idx[lv].size() * sizeof(IndexEntry));
        pos += idx[lv].size() * sizeof(IndexEntry);
    }
    uint64_t tilesEnd = pos;
    // search index: blob "folded\0display\0" per entry; records for the whole name and for each later word
    std::string blob;
    std::vector<SearchRec> recs;
    recs.reserve(entries.size() * 2);
    for (const Entry &e : entries) {
        std::string fo = fold(e.name);
        if (fo.empty()) continue;
        uint32_t keyOff = (uint32_t)blob.size();
        blob += fo; blob += '\0';
        uint32_t nameOff = keyOff;
        if (fo != e.name) { nameOff = (uint32_t)blob.size(); blob += e.name; blob += '\0'; }
        recs.push_back({keyOff, nameOff, e.lon, e.lat, e.kind, {0, 0, 0}});
        for (size_t i = 1; i + 2 < fo.size(); i++)
            if ((fo[i - 1] == ' ' || fo[i - 1] == '-') && fo[i] != ' ' && fo[i] != '-')
                recs.push_back({keyOff + (uint32_t)i, nameOff, e.lon, e.lat, e.kind, {0, 0, 0}});
    }
    std::vector<Entry>().swap(entries);
    const char *b = blob.data();
    std::stable_sort(recs.begin(), recs.end(), [&](const SearchRec &x, const SearchRec &y) { return strcmp(b + x.keyOff, b + y.keyOff) < 0; });
    hd.searchOff = pos; hd.searchCount = recs.size();
    wr(f, recs.data(), recs.size() * sizeof(SearchRec)); pos += recs.size() * sizeof(SearchRec);
    hd.blobOff = pos; hd.blobLen = blob.size();
    wr(f, blob.data(), blob.size()); pos += blob.size();
    hd.bbox[0] = (int32_t)std::lround(minLon * 1e7); hd.bbox[1] = (int32_t)std::lround(minLat * 1e7);
    hd.bbox[2] = (int32_t)std::lround(maxLon * 1e7); hd.bbox[3] = (int32_t)std::lround(maxLat * 1e7);
    fseek(f, 0, SEEK_SET); wr(f, &hd, sizeof hd);
    fclose(f);
    fprintf(stderr, "wrote %s: %llu bytes (tiles %llu, search %zu records / %zu name bytes)\n", path.c_str(), (unsigned long long)pos,
            (unsigned long long)tilesEnd, recs.size(), blob.size());
    for (int lv = 0; lv < NLEVELS; lv++) fprintf(stderr, "  level %d: %zu tiles\n", lv, idx[lv].size());
    // pack.json: what the app reads to list installed packs without the online index
    char date[16]; time_t now = time(nullptr); strftime(date, sizeof date, "%Y-%m-%d", gmtime(&now));
    std::string js = dir + "/pack.json";
    FILE *j = fopen(js.c_str(), "w");
    if (!j) { perror(js.c_str()); return 1; }
    fprintf(j, "{\"id\":\"%s\",\"name\":\"%s\",\"format\":%d,\"file\":\"map.omp\",\"bbox\":[%.5f,%.5f,%.5f,%.5f],\"size\":%llu,\"date\":\"%s\"}\n",
            id.c_str(), name.c_str(), (int)VERSION, minLon, minLat, maxLon, maxLat, (unsigned long long)pos, date);
    fclose(j);
    fprintf(stderr, "done in %lds\n", (long)(time(nullptr) - t0));
    return 0;
}
