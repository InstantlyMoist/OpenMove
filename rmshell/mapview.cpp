#include "mapview.h"
#include <QPainter>
#include <QFile>
#include <QTextStream>
#include <QFileInfo>
#include <QFont>
#include <QFontMetricsF>
#include <QPainterPath>
#include <algorithm>
#include <cmath>
#include <cstdlib>

// Map file (map.txt), one feature per line, coordinates as decimal lon lat pairs:
//   OMMAP 1 minlon minlat maxlon maxlat         header (the pack's box)
//   R <cls> lon lat lon lat ...                 road: 0 motorway, 1 trunk/primary, 2 secondary, 3 tertiary, 4 minor, 5 path
//   K <cls> lon lat ...                         railway: 0 main line, 1 other
//   A <kind> lon lat ...                        area: w water, g green (park, wood, meadow), b building
//   P <kind> lon lat name                       place: city, town, village, suburb, street, poi
static const double TILE = 256.0;
static double wx(double lon, double z) { return (lon + 180.0) / 360.0 * TILE * std::pow(2.0, z); }
static double wy(double lat, double z) {
    if (lat > 85.0511) lat = 85.0511;
    if (lat < -85.0511) lat = -85.0511;
    double s = std::sin(lat * M_PI / 180.0);
    return (0.5 - std::log((1 + s) / (1 - s)) / (4 * M_PI)) * TILE * std::pow(2.0, z);
}

static const QColor kWater("#9ccbe8"), kGreen("#bfe3a6"), kBuilding("#c9c9c9"), kEdge("#101010");

// the launcher's data folder (RMSHELL_HOME overrides it for screenshots), as the other add-ons use it
QString MapView::mapsFolder() const {
    const char *home = std::getenv("RMSHELL_HOME");
    return QString(home && *home ? home : "/home/root/rmshell") + "/maps";
}

MapView::MapView(QQuickItem *parent) : QQuickPaintedItem(parent) {
    setOpaquePainting(true);
    setFillColor(Qt::white);
    setAntialiasing(true);
}

void MapView::setPackDir(const QString &d) {
    if (d == m_dir) return;
    m_dir = d;
    load();
    emit packDirChanged();
    update();
}

void MapView::setCenterLon(double v) { if (v != m_lon) { m_lon = v; emit viewChanged(); update(); } }
void MapView::setCenterLat(double v) { if (v != m_lat) { m_lat = v; emit viewChanged(); update(); } }
void MapView::setZoom(double z) { if (z != m_zoom) { m_zoom = z; emit viewChanged(); update(); } }

void MapView::load() {
    m_roads.clear(); m_rails.clear(); m_areas.clear(); m_labels.clear(); m_box.clear();
    m_loaded = false; m_bytes = 0;
    QFile f(m_dir + "/map.txt");
    if (m_dir.isEmpty() || !f.open(QIODevice::ReadOnly | QIODevice::Text)) return;
    m_bytes = f.size();
    QTextStream in(&f);
    in.setEncoding(QStringConverter::Utf8);
    QString line;
    bool header = false;
    while (in.readLineInto(&line)) {
        if (line.isEmpty()) continue;
        QStringList t = line.split(' ', Qt::SkipEmptyParts);
        if (t.isEmpty()) continue;
        if (t[0] == "OMMAP") {
            if (t.size() >= 6) {
                m_box["minLon"] = t[2].toDouble(); m_box["minLat"] = t[3].toDouble();
                m_box["maxLon"] = t[4].toDouble(); m_box["maxLat"] = t[5].toDouble();
                header = true;
            }
        } else if (t[0] == "P" && t.size() >= 5) {
            QString name = line.section(' ', 4).trimmed();
            static const QStringList kinds = {"city", "town", "village", "suburb", "street", "poi"};
            m_labels.append({int(kinds.indexOf(t[1])), t[2].toDouble(), t[3].toDouble(), name});
        } else if ((t[0] == "R" || t[0] == "K" || t[0] == "A") && t.size() >= 4) {
            QVector<double> xy;
            xy.reserve(t.size() - 3);
            for (int i = 3; i + 1 < t.size(); i += 2) { xy.append(t[i].toDouble()); xy.append(t[i + 1].toDouble()); }
            int cls = t[1].toInt();
            if (t[0] == "R") m_roads.append({cls, xy});
            else if (t[0] == "K") m_rails.append({cls, xy});
            else m_areas.append({t[1] == "w" ? 0 : t[1] == "g" ? 1 : 2, xy});
        }
    }
    m_loaded = header;
}

QVariantList MapView::places() const {
    QVariantList out;
    static const QStringList kinds = {"city", "town", "village", "suburb", "street", "poi"};
    for (const Label &l : m_labels) {
        QVariantMap m;
        m["name"] = l.name;
        m["kind"] = l.kind >= 0 ? kinds[l.kind] : QString("poi");
        m["lon"] = l.lon;
        m["lat"] = l.lat;
        out.append(m);
    }
    return out;
}

double MapView::packBytes() const { return m_bytes; }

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
    // screen pixel = world pixel - origin
    const double ox = wx(m_lon, m_zoom) - w / 2, oy = wy(m_lat, m_zoom) - h / 2;
    auto sx = [&](double lon) { return wx(lon, m_zoom) - ox; };
    auto sy = [&](double lat) { return wy(lat, m_zoom) - oy; };
    const double margin = 40;
    auto offscreen = [&](const QVector<double> &xy) {
        double minx = 1e18, maxx = -1e18, miny = 1e18, maxy = -1e18;
        for (int i = 0; i + 1 < xy.size(); i += 2) {
            double x = sx(xy[i]), y = sy(xy[i + 1]);
            minx = std::min(minx, x); maxx = std::max(maxx, x); miny = std::min(miny, y); maxy = std::max(maxy, y);
        }
        return maxx < -margin || minx > w + margin || maxy < -margin || miny > h + margin;
    };
    auto path = [&](const QVector<double> &xy, bool closed) {
        QPainterPath pp;
        for (int i = 0; i + 1 < xy.size(); i += 2) {
            QPointF pt(sx(xy[i]), sy(xy[i + 1]));
            if (i == 0) pp.moveTo(pt); else pp.lineTo(pt);
        }
        if (closed) pp.closeSubpath();
        return pp;
    };
    const int z = (int)std::floor(m_zoom + 0.5);

    // 1. land use: water and parks on the colour screen, buildings from zoom 15 on
    p->setPen(Qt::NoPen);
    for (const Poly &a : m_areas) {
        if (a.kind == 2 && z < 15) continue;
        if (offscreen(a.xy)) continue;
        p->setBrush(a.kind == 0 ? kWater : a.kind == 1 ? kGreen : kBuilding);
        p->drawPath(path(a.xy, true));
    }
    // 2. railways: dashed black
    for (const Line &r : m_rails) {
        if (z < 10 && r.cls != 0) continue;
        if (offscreen(r.xy)) continue;
        QPen pen(kEdge, r.cls == 0 ? 3 : 2, Qt::DashLine);
        p->setPen(pen); p->setBrush(Qt::NoBrush);
        p->drawPath(path(r.xy, false));
    }
    // 3. roads: an edge line and a white inside, so the wide roads read as roads on e-ink
    static const double outer[6] = {12, 10, 8, 6, 4, 2};
    static const double inner[6] = {8, 7, 5, 4, 2, 0};
    static const int minZoom[6] = {5, 7, 9, 11, 13, 15};
    for (int pass = 0; pass < 2; pass++) {
        for (const Line &r : m_roads) {
            int c = r.cls < 0 ? 0 : r.cls > 5 ? 5 : r.cls;
            if (z < minZoom[c] || offscreen(r.xy)) continue;
            if (pass == 0) p->setPen(QPen(kEdge, outer[c], c == 5 ? Qt::DashLine : Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
            else if (inner[c] > 0) p->setPen(QPen(Qt::white, inner[c], c == 5 ? Qt::DashLine : Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
            else continue;
            p->setBrush(Qt::NoBrush);
            p->drawPath(path(r.xy, false));
        }
    }
    // 4. place names with a white halo, bigger places first
    p->setBrush(Qt::NoBrush);
    static const int size[6] = {44, 36, 30, 26, 24, 22};
    static const int minLabelZoom[6] = {5, 8, 10, 12, 14, 16};
    for (const Label &l : m_labels) {
        int k = l.kind < 0 ? 5 : l.kind;
        if (z < minLabelZoom[k]) continue;
        double x = sx(l.lon), y = sy(l.lat);
        if (x < -200 || x > w + 200 || y < -100 || y > h + 100) continue;
        QFont f("Noto Sans");
        f.setPixelSize(size[k]);
        f.setBold(k <= 1);
        p->setFont(f);
        QRectF r = QFontMetricsF(f).boundingRect(l.name);
        QRectF at(x - r.width() / 2, y - r.height(), r.width() + 8, r.height() + 4);
        p->setPen(Qt::white);                       // halo: the name drawn around, then the black text on top
        for (int dx = -2; dx <= 2; dx += 2)
            for (int dy = -2; dy <= 2; dy += 2) p->drawText(at.translated(dx, dy), Qt::AlignCenter, l.name);
        p->setPen(QColor("#101010"));
        p->drawText(at, Qt::AlignCenter, l.name);
    }
}
