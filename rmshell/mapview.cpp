#include "mapview.h"
#include <QPainter>
#include <QPainterPath>
#include <QFileInfo>
#include <QDir>
#include <QDate>
#include <QFont>
#include <QFontMetricsF>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QSet>
#include <QElapsedTimer>
#include <cstdio>
#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <zlib.h>

using namespace mappack;

static const double TILE = 256.0;
static double wx(double lon, double z) { return (lon + 180.0) / 360.0 * TILE * std::pow(2.0, z); }
static double wy(double lat, double z) {
    if (lat > 85.0511) lat = 85.0511;
    if (lat < -85.0511) lat = -85.0511;
    double s = std::sin(lat * M_PI / 180.0);
    return (0.5 - std::log((1 + s) / (1 - s)) / (4 * M_PI)) * TILE * std::pow(2.0, z);
}
static double lonOfX(double x, double z) { return x / (TILE * std::pow(2.0, z)) * 360.0 - 180.0; }
static double latOfY(double y, double z) {
    double n = M_PI - 2 * M_PI * y / (TILE * std::pow(2.0, z));
    return 180.0 / M_PI * std::atan(0.5 * (std::exp(n) - std::exp(-n)));
}

static const QColor kWater("#9ccbe8"), kGreen("#bfe3a6"), kBuilding("#c9c9c9"), kEdge("#101010");
static const int kCacheCost = 6000000;           // decoded points kept (about 24 MB) before the oldest tiles go

// the launcher's data folder (RMSHELL_HOME overrides it for screenshots), as the other add-ons use it
QString MapView::mapsFolder() const {
    const char *home = std::getenv("RMSHELL_HOME");
    return QString(home && *home ? home : "/home/root/rmshell") + "/maps";
}

MapView::MapView(QQuickItem *parent) : QQuickPaintedItem(parent) {
    setOpaquePainting(true);
    setFillColor(Qt::white);
    setAntialiasing(true);
    m_cache.setMaxCost(kCacheCost);
    memset(&m_hd, 0, sizeof m_hd);
}

void MapView::setPackDir(const QString &d) {
    // the same folder is loaded again too: its map file may have been updated or downloaded again
    m_dir = d;
    load();
    emit packDirChanged();
    update();
}

void MapView::setCenterLon(double v) { if (v != m_lon) { m_lon = v; emit viewChanged(); update(); } }
void MapView::setCenterLat(double v) { if (v != m_lat) { m_lat = v; emit viewChanged(); update(); } }
void MapView::setZoom(double z) { if (z != m_zoom) { m_zoom = z; emit viewChanged(); update(); } }

static bool readHeader(const QString &path, Header &h) {
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly) || f.read(reinterpret_cast<char *>(&h), sizeof h) != qint64(sizeof h)) return false;
    return memcmp(h.magic, MAGIC, 4) == 0 && h.version == VERSION && h.nLevels == NLEVELS;
}
static QVariantMap boxOf(const Header &h) {
    QVariantMap b;
    b["minLon"] = h.bbox[0] / 1e7; b["minLat"] = h.bbox[1] / 1e7; b["maxLon"] = h.bbox[2] / 1e7; b["maxLat"] = h.bbox[3] / 1e7;
    return b;
}

void MapView::unmapFile() {
    if (m_map) { m_file.unmap(const_cast<uchar *>(m_map)); m_map = nullptr; }
}

void MapView::load() {
    m_cache.clear();
    m_box.clear();
    m_loaded = false; m_size = 0;
    unmapFile();
    if (m_file.isOpen()) { m_file.close(); }
    if (m_dir.isEmpty()) return;
    m_file.setFileName(m_dir + "/map.omp");
    if (!m_file.open(QIODevice::ReadOnly)) return;
    m_size = m_file.size();
    if (m_size < qint64(sizeof(Header))) { m_file.close(); return; }
    m_map = m_file.map(0, m_size);
    if (!m_map) { m_file.close(); return; }
    memcpy(&m_hd, m_map, sizeof m_hd);
    if (memcmp(m_hd.magic, MAGIC, 4) != 0 || m_hd.version != VERSION || m_hd.nLevels != NLEVELS) { unmapFile(); m_file.close(); return; }
    m_box = boxOf(m_hd);
    m_loaded = true;
}

double MapView::packBytes() const { return double(m_size); }

QVariantList MapView::installedPacks() const {
    QVariantList out;
    QDir d(mapsFolder());
    for (const QString &id : d.entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name)) {
        QString dir = d.filePath(id);
        QFileInfo mf(dir + "/map.omp");
        if (!mf.exists()) continue;
        Header h;
        if (!readHeader(mf.filePath(), h)) continue;
        QVariantMap m;
        m["id"] = id; m["name"] = id; m["date"] = QString(); m["box"] = boxOf(h);
        QFile jf(dir + "/pack.json");
        if (jf.open(QIODevice::ReadOnly)) {
            QJsonObject o = QJsonDocument::fromJson(jf.readAll()).object();
            if (!o["name"].toString().isEmpty()) m["name"] = o["name"].toString();
            m["date"] = o["date"].toString();
            QJsonArray bb = o["bbox"].toArray();
            if (bb.size() == 4) {
                QVariantMap b;
                b["minLon"] = bb[0].toDouble(); b["minLat"] = bb[1].toDouble(); b["maxLon"] = bb[2].toDouble(); b["maxLat"] = bb[3].toDouble();
                m["box"] = b;
            }
        }
        m["bytes"] = double(mf.size());
        out.append(m);
    }
    return out;
}

bool MapView::writePackInfo(const QString &id, const QString &name, const QString &date) const {
    QString dir = mapsFolder() + "/" + id;
    Header h;
    if (!readHeader(dir + "/map.omp", h)) return false;
    QJsonObject o;
    o["id"] = id; o["name"] = name; o["format"] = int(VERSION); o["file"] = "map.omp";
    o["bbox"] = QJsonArray{h.bbox[0] / 1e7, h.bbox[1] / 1e7, h.bbox[2] / 1e7, h.bbox[3] / 1e7};
    o["size"] = double(QFileInfo(dir + "/map.omp").size());
    o["date"] = date.isEmpty() ? QDate::currentDate().toString(Qt::ISODate) : date;
    QFile f(dir + "/pack.json");
    if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate)) return false;
    f.write(QJsonDocument(o).toJson(QJsonDocument::Compact));
    return true;
}

// ---- tiles
bool MapView::findTile(int level, quint32 tx, quint32 ty, IndexEntry &e) const {
    const LevelInfo &li = m_hd.level[level];
    if (li.indexOff + li.indexCount * sizeof(IndexEntry) > quint64(m_size)) return false;
    const uchar *idx = m_map + li.indexOff;
    qint64 lo = 0, hi = qint64(li.indexCount) - 1;
    while (lo <= hi) {
        qint64 mid = (lo + hi) / 2;
        memcpy(&e, idx + mid * sizeof(IndexEntry), sizeof e);
        if (e.ty == ty && e.tx == tx) return e.off + e.len <= quint64(m_size);
        if (e.ty < ty || (e.ty == ty && e.tx < tx)) lo = mid + 1; else hi = mid - 1;
    }
    return false;
}

const MapView::Tile *MapView::tile(int level, quint32 tx, quint32 ty) {
    quint64 key = (quint64(level) << 60) | (quint64(ty) << 30) | tx;
    if (Tile *t = m_cache.object(key)) return t;
    IndexEntry e;
    if (!findTile(level, tx, ty, e)) return nullptr;
    QByteArray raw(int(e.rawLen), Qt::Uninitialized);
    uLongf n = e.rawLen;
    if (uncompress(reinterpret_cast<Bytef *>(raw.data()), &n, m_map + e.off, e.len) != Z_OK) return nullptr;
    auto *t = new Tile;
    const uchar *p = reinterpret_cast<const uchar *>(raw.constData()), *end = p + n;
    auto points = [&](int cnt) {
        int off = t->xy.size();
        t->xy.resize(off + cnt * 2);
        qint16 *o = t->xy.data() + off;
        int x = 0, y = 0;
        for (int i = 0; i < cnt; i++) {
            x += int(unzig(getVar(p, end))); y += int(unzig(getVar(p, end)));
            *o++ = qint16(x); *o++ = qint16(y);
        }
        return off;
    };
    for (int k = 0; k < AREA_KINDS && p < end; k++) {
        quint64 cnt = getVar(p, end);
        for (quint64 i = 0; i < cnt && p < end; i++) {
            int nr = int(getVar(p, end));
            Area a{quint8(k), int(t->rings.size()), nr};
            for (int r = 0; r < nr; r++) { int np = int(getVar(p, end)); int off = points(np); t->rings.append({off, np}); }
            t->areas.append(a);
        }
    }
    for (int ty2 = 0; ty2 < LINE_TYPES && p < end; ty2++) {
        quint64 cnt = getVar(p, end);
        for (quint64 i = 0; i < cnt && p < end; i++) { int np = int(getVar(p, end)); int off = points(np); t->lines.append({quint8(ty2), off, np}); }
    }
    for (int k = 0; k < LABEL_KINDS && p < end; k++) {
        quint64 cnt = getVar(p, end);
        for (quint64 i = 0; i < cnt && p < end; i++) {
            int x = int(getVar(p, end)), y = int(getVar(p, end)), len = int(getVar(p, end));
            if (p + len > end) break;
            t->labels.append({quint8(k), x, y, QString::fromUtf8(reinterpret_cast<const char *>(p), len)});
            p += len;
        }
    }
    int cost = t->xy.size() / 2 + t->labels.size() * 8 + 16;
    m_cache.insert(key, t, cost);
    return t;
}

// ---- search
QVariantList MapView::search(const QString &query, int limit, double nearLon, double nearLat) const {
    QVariantList out;
    if (!m_loaded) return out;
    std::string q = fold(query.toUtf8().toStdString());
    if (q.empty()) return out;
    const quint64 n = m_hd.searchCount;
    if (m_hd.searchOff + n * sizeof(SearchRec) > quint64(m_size) || m_hd.blobOff + m_hd.blobLen > quint64(m_size)) return out;
    const uchar *recs = m_map + m_hd.searchOff;
    const char *blob = reinterpret_cast<const char *>(m_map + m_hd.blobOff);
    auto rec = [&](quint64 i) { SearchRec r; memcpy(&r, recs + i * sizeof(SearchRec), sizeof r); return r; };
    auto key = [&](const SearchRec &r) { return r.keyOff < m_hd.blobLen ? blob + r.keyOff : ""; };
    quint64 lo = 0, hi = n;                                     // first record whose key >= q
    while (lo < hi) { quint64 mid = (lo + hi) / 2; if (strcmp(key(rec(mid)), q.c_str()) < 0) lo = mid + 1; else hi = mid; }
    struct Hit { SearchRec r; int exact; double d; };
    std::vector<Hit> hits;
    const double cl = std::cos(nearLat * M_PI / 180.0);
    auto cmp = [](const Hit &a, const Hit &b) {
        if (a.exact != b.exact) return a.exact < b.exact;
        int ka = a.r.kind == 6 ? 2 : a.r.kind, kb = b.r.kind == 6 ? 2 : b.r.kind;
        if (ka != kb) return ka < kb;
        return a.d < b.d;
    };
    for (quint64 i = lo; i < n; i++) {
        SearchRec r = rec(i);
        const char *k = key(r);
        if (strncmp(k, q.c_str(), q.size()) != 0) break;
        double dx = (r.lon / 1e7 - nearLon) * cl, dy = r.lat / 1e7 - nearLat;
        hits.push_back({r, (k == blob || (k > blob && k[-1] == '\0')) ? 0 : 1, dx * dx + dy * dy});
        if (hits.size() >= 40000) {                              // keep the best 20000, not the first
            std::nth_element(hits.begin(), hits.begin() + 20000, hits.end(), cmp);
            hits.resize(20000);
        }
    }
    std::stable_sort(hits.begin(), hits.end(), cmp);
    QSet<QString> seen;
    for (const Hit &h : hits) {
        if (out.size() >= limit) break;
        QString name = QString::fromUtf8(h.r.nameOff < m_hd.blobLen ? blob + h.r.nameOff : "");
        QString id = name + "|" + QString::number(h.r.lon) + "|" + QString::number(h.r.lat);
        if (seen.contains(id)) continue;
        seen.insert(id);
        QVariantMap m;
        m["name"] = name; m["kind"] = QString(kindNames[std::min<int>(h.r.kind, LABEL_KINDS - 1)]);
        m["lon"] = h.r.lon / 1e7; m["lat"] = h.r.lat / 1e7;
        out.append(m);
    }
    return out;
}

QString MapView::nearestName(double lon, double lat) {
    if (!m_loaded) return QString();
    const LevelInfo &li = m_hd.level[1];
    double tw = li.tileW / 1e7, th = li.tileH / 1e7;
    int tx = int(std::floor((lon + 180.0) / tw)), ty = int(std::floor((90.0 - lat) / th));
    m_cache.setMaxCost(1 << 30);
    QString best; double bd = 5000.0;
    for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++) {
        if (tx + dx < 0 || ty + dy < 0) continue;
        const Tile *t = tile(1, quint32(tx + dx), quint32(ty + dy));
        if (!t) continue;
        for (const Lab &l : t->labels) {
            if (l.kind > 3 && l.kind != 6) continue;
            double plon = -180.0 + (tx + dx + double(l.x) / EXT) * tw, plat = 90.0 - (ty + dy + double(l.y) / EXT) * th;
            double mx = (plon - lon) * 111320.0 * std::cos(lat * M_PI / 180.0), my = (plat - lat) * 110574.0;
            double d = std::sqrt(mx * mx + my * my);
            if (d < bd) { bd = d; best = l.name; }
        }
    }
    m_cache.setMaxCost(kCacheCost);
    return best;
}

// ---- drawing
namespace {
struct TV { const MapView::Tile *t; double x0, y0, sx, sy; };      // tile pixel (x, y) -> screen (x0 + x * sx, y0 + y * sy)
}

void MapView::paint(QPainter *p) {
    const double w = width(), h = height();
    p->fillRect(QRectF(0, 0, w, h), Qt::white);
    if (!m_loaded) {
        p->setPen(QColor("#303030"));
        QFont f("Noto Sans"); f.setPixelSize(36); p->setFont(f);
        p->drawText(QRectF(40, h / 2 - 60, w - 80, 120), Qt::AlignCenter | Qt::TextWordWrap,
                    QStringLiteral("No map here yet.\nInstall a map pack to see it."));
        return;
    }
    p->setRenderHint(QPainter::Antialiasing, true);
    const double z0 = m_zoom;
    const int z = (int)std::floor(m_zoom + 0.5);
    const int level = z <= 9 ? 0 : z <= 12 ? 1 : 2;
    const bool buildings = z >= 15;
    const double ox = wx(m_lon, z0) - w / 2, oy = wy(m_lat, z0) - h / 2;
    const double mg = 150;                                           // load a margin so labels at the edge stay whole

    // the tiles in view (and in the pack's box), decoded now and kept for this paint
    m_cache.setMaxCost(1 << 30);
    std::vector<TV> base, bld;
    {
        const LevelInfo &li = m_hd.level[level];
        const double tw = li.tileW / 1e7, th = li.tileH / 1e7;
        double lonW = std::max(lonOfX(ox - mg, z0), m_hd.bbox[0] / 1e7 - tw), lonE = std::min(lonOfX(ox + w + mg, z0), m_hd.bbox[2] / 1e7 + tw);
        double latN = std::min(latOfY(oy - mg, z0), m_hd.bbox[3] / 1e7 + th), latS = std::max(latOfY(oy + h + mg, z0), m_hd.bbox[1] / 1e7 - th);
        int tx0 = int(std::floor((lonW + 180.0) / tw)), tx1 = int(std::floor((lonE + 180.0) / tw));
        int ty0 = int(std::floor((90.0 - latN) / th)), ty1 = int(std::floor((90.0 - latS) / th));
        for (int ty = std::max(0, ty0); ty <= ty1; ty++) for (int tx = std::max(0, tx0); tx <= tx1; tx++) {
            double sx0 = wx(-180.0 + tx * tw, z0) - ox, sx1 = wx(-180.0 + (tx + 1) * tw, z0) - ox;
            double sy0 = wy(90.0 - ty * th, z0) - oy, sy1 = wy(90.0 - (ty + 1) * th, z0) - oy;
            TV tv{nullptr, sx0, sy0, (sx1 - sx0) / EXT, (sy1 - sy0) / EXT};
            if (const Tile *t = tile(level, quint32(tx), quint32(ty))) { tv.t = t; base.push_back(tv); }
            if (buildings && level == 2)
                if (const Tile *t = tile(3, quint32(tx), quint32(ty))) { tv.t = t; bld.push_back(tv); }
        }
    }
    auto visible = [&](double a, double b, double c, double d) { return !(c < -40 || a > w + 40 || d < -40 || b > h + 40); };
    // draw a ring or line of a tile into a path, dropping points closer than minStep pixels; false if off screen
    QVector<QPointF> pts;
    auto build = [&](const TV &tv, int off, int n, bool ring, double minStep) {
        pts.clear();
        const qint16 *xy = tv.t->xy.constData() + off;
        double minx = 1e18, maxx = -1e18, miny = 1e18, maxy = -1e18, lx = -1e18, ly = -1e18;
        for (int i = 0; i < n; i++) {
            double x = tv.x0 + xy[2 * i] * tv.sx, y = tv.y0 + xy[2 * i + 1] * tv.sy;
            minx = std::min(minx, x); maxx = std::max(maxx, x); miny = std::min(miny, y); maxy = std::max(maxy, y);
            if (i > 0 && i < n - 1 && std::abs(x - lx) + std::abs(y - ly) < minStep) continue;
            pts.append(QPointF(x, y)); lx = x; ly = y;
        }
        (void)ring;
        return visible(minx, miny, maxx, maxy) && (maxx - minx > 1.0 || maxy - miny > 1.0);
    };

    QElapsedTimer tm; tm.start(); const char *pe = std::getenv("MAPVIEW_PROFILE"); const bool prof = pe && *pe;
    auto lap = [&](const char *what) { if (prof) { fprintf(stderr, "  %s %lld ms\n", what, (long long)tm.restart()); } };
    lap("tiles");
    // 1. land use: water and parks, buildings from zoom 15 on
    p->setPen(Qt::NoPen);
    static const int areaOrder[3] = {1, 0, 2};          // parks first, then water on top (reserves often cover lakes), buildings last
    for (int ai = 0; ai < 3; ai++) {
        const int kind = areaOrder[ai];
        const std::vector<TV> &src = kind == 2 ? bld : base;
        p->setBrush(kind == 0 ? kWater : kind == 1 ? kGreen : kBuilding);
        for (const TV &tv : src) {
            for (const Area &a : tv.t->areas) {
                if (a.kind != kind) continue;
                QPainterPath path;
                path.setFillRule(Qt::OddEvenFill);
                bool any = false;
                for (int r = 0; r < a.nRings; r++) {
                    const Ring &rg = tv.t->rings[a.ring0 + r];
                    if (!build(tv, rg.off, rg.n, true, 0.6)) { if (r == 0) break; continue; }
                    if (pts.size() < 3) continue;
                    path.addPolygon(QPolygonF(pts)); path.closeSubpath();
                    any = true;
                }
                if (any) p->drawPath(path);
            }
        }
    }
    lap("areas");
    // 2. lines: one path per type across all tiles, drawn in one stroke
    QPainterPath lp[LINE_TYPES];
    for (const TV &tv : base)
        for (const Line &l : tv.t->lines) {
            if (build(tv, l.off, l.n, false, 0.7) && pts.size() >= 2) lp[l.type].addPolygon(QPolygonF(pts));
        }
    lap("line paths");
    p->setBrush(Qt::NoBrush);
    if (!lp[8].isEmpty()) { p->setPen(QPen(kEdge, 3, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin)); p->drawPath(lp[8]); }
    if (z >= 10 && !lp[7].isEmpty()) { p->setPen(QPen(kEdge, 2, Qt::DashLine)); p->drawPath(lp[7]); }
    if (!lp[6].isEmpty()) { p->setPen(QPen(kEdge, 3, Qt::DashLine)); p->drawPath(lp[6]); }
    // roads. Minor roads and paths are one thin line (cheap to draw); the others get an edge line and a white
    // inside, so the wide roads read as roads on e-ink. Widths shrink a little when zoomed out.
    static const double outer[4] = {12, 10, 8, 6};
    static const double inner[4] = {8, 7, 5, 4};
    static const int minZoom[6] = {5, 7, 10, 12, 13, 15};
    const double sc = z <= 9 ? 0.55 : z <= 11 ? 0.7 : z <= 13 ? 0.85 : 1.0;
    const bool cased4 = z >= 16;
    auto tm2 = [&](const char *w){ if (prof) fprintf(stderr, "    %s %lld ms\n", w, (long long)tm.restart()); };
    tm.restart();
    // minor roads: one thin line, drawn without antialiasing (antialiased strokes of tens of thousands of short
    // segments are 30 times slower on the raster engine)
    p->setRenderHint(QPainter::Antialiasing, false);
    if (z >= minZoom[5] && !lp[5].isEmpty()) { p->setPen(QPen(QColor("#606060"), 1.5, Qt::SolidLine, Qt::FlatCap, Qt::BevelJoin)); p->drawPath(lp[5]); }
    if (z >= minZoom[4] && !cased4 && !lp[4].isEmpty()) { p->setPen(QPen(QColor("#202020"), 2.5, Qt::SolidLine, Qt::FlatCap, Qt::BevelJoin)); p->drawPath(lp[4]); }
    p->setRenderHint(QPainter::Antialiasing, true);
    tm2("cls4-5");
    for (int pass = 0; pass < 2; pass++)
        for (int c = (cased4 ? 4 : 3); c >= 0; c--) {
            if (z < minZoom[c] || lp[c].isEmpty()) continue;
            double o = c == 4 ? 7 : std::max(3.0, outer[c] * sc), in = c == 4 ? 5 : std::max(1.5, inner[c] * sc);
            if (pass == 0) p->setPen(QPen(kEdge, o, Qt::SolidLine, Qt::FlatCap, Qt::BevelJoin));
            else p->setPen(QPen(Qt::white, in, Qt::SolidLine, Qt::FlatCap, Qt::BevelJoin));
            p->drawPath(lp[c]);
            tm2(c == 0 ? "c0" : c == 1 ? "c1" : c == 2 ? "c2" : c == 3 ? "c3" : "c4");
        }
    lap("strokes");
    // 3. names: bigger places first, a label is skipped when it would cover an earlier one
    struct L { int rank, pri; double x, y; const Lab *l; };
    static const int rankOf[LABEL_KINDS] = {0, 1, 2, 3, 6, 5, 4};          // city, town, village, suburb, hamlet, poi, street
    static const int size[LABEL_KINDS] = {44, 36, 30, 26, 24, 22, 26};
    static const int minLabelZoom[LABEL_KINDS] = {5, 7, 10, 12, 14, 16, 13};
    std::vector<L> labs;
    for (const TV &tv : base)
        for (const Lab &l : tv.t->labels) {
            if (z < minLabelZoom[l.kind]) continue;
            double x = tv.x0 + l.x * tv.sx, y = tv.y0 + l.y * tv.sy;
            if (x < -150 || x > w + 150 || y < -60 || y > h + 60) continue;
            labs.push_back({rankOf[l.kind], 0, x, y, &l});
        }
    std::stable_sort(labs.begin(), labs.end(), [](const L &a, const L &b) { return a.rank < b.rank; });
    QFont fonts[LABEL_KINDS];
    for (int k = 0; k < LABEL_KINDS; k++) { fonts[k] = QFont("Noto Sans"); fonts[k].setPixelSize(size[k]); fonts[k].setBold(k <= 1); }
    std::vector<QFontMetricsF> fms;
    for (int k = 0; k < LABEL_KINDS; k++) fms.emplace_back(fonts[k]);
    std::vector<QRectF> placed;
    int shown = 0, tried = 0;
    p->setRenderHint(QPainter::Antialiasing, true);
    for (const L &lb : labs) {
        if (shown >= 300 || ++tried > 1500) break;
        const QFont &f = fonts[lb.l->kind];
        const QFontMetricsF &fm = fms[lb.l->kind];
                double tw = fm.horizontalAdvance(lb.l->name), th = fm.height();
        QRectF box(lb.x - tw / 2 - 3, lb.y - th - 2, tw + 6, th + 4);
        if (box.right() < 0 || box.left() > w || box.bottom() < 0 || box.top() > h) continue;
        bool clash = false;
        for (const QRectF &r : placed) if (r.intersects(box)) { clash = true; break; }
        if (clash) continue;
        placed.push_back(box);
        shown++;
        QPainterPath tp;
        tp.addText(QPointF(lb.x - tw / 2, lb.y - th * 0.25), f, lb.l->name);
        p->strokePath(tp, QPen(Qt::white, 5, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));   // halo
        p->fillPath(tp, QColor("#101010"));
    }
    lap("labels");
    m_cache.setMaxCost(kCacheCost);                                         // trims the cache back to its bound
}
