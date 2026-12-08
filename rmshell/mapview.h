#pragma once
// MapView: draws an offline map pack (roads, rail, water, parks, buildings, names) with QPainter.
// A pack is a folder with map.omp (+ pack.json): a tiled binary file, memory-mapped. Only the tiles for the
// visible area at the right detail level are decoded (bounded LRU cache), so a whole country stays usable.
// Format: mappack.h and docs/maps.md. The QML side owns the view (centre and zoom); this item only draws it,
// so it repaints once per change, never on a timer.
#include <QQuickPaintedItem>
#include <QCache>
#include <QFile>
#include <QVector>
#include <QVariantList>
#include <QVariantMap>
#include <QString>
#include "mappack.h"

class MapView : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(QString packDir READ packDir WRITE setPackDir NOTIFY packDirChanged)  // folder holding map.omp
    Q_PROPERTY(QString mapsFolder READ mapsFolder CONSTANT)                         // <home>/maps: one folder per pack
    Q_PROPERTY(bool loaded READ loaded NOTIFY packDirChanged)                       // map.omp opened fine
    Q_PROPERTY(QVariantMap box READ box NOTIFY packDirChanged)                      // {minLon, minLat, maxLon, maxLat}
    Q_PROPERTY(double centerLon READ centerLon WRITE setCenterLon NOTIFY viewChanged)
    Q_PROPERTY(double centerLat READ centerLat WRITE setCenterLat NOTIFY viewChanged)
    Q_PROPERTY(double zoom READ zoom WRITE setZoom NOTIFY viewChanged)
public:
    struct Ring { int off, n; };                       // points (x,y int16 pairs) in Tile::xy
    struct Area { quint8 kind; int ring0, nRings; };
    struct Line { quint8 type; int off, n; };
    struct Lab { quint8 kind; int x, y; QString name; };
    struct Tile {
        QVector<qint16> xy;
        QVector<Ring> rings;
        QVector<Area> areas;
        QVector<Line> lines;
        QVector<Lab> labels;
    };

    explicit MapView(QQuickItem *parent = nullptr);
    ~MapView() override { unmapFile(); }
    void paint(QPainter *p) override;

    QString packDir() const { return m_dir; }
    void setPackDir(const QString &d);
    QString mapsFolder() const;
    bool loaded() const { return m_loaded; }
    QVariantMap box() const { return m_box; }
    double centerLon() const { return m_lon; }
    void setCenterLon(double v);
    double centerLat() const { return m_lat; }
    void setCenterLat(double v);
    double zoom() const { return m_zoom; }
    void setZoom(double z);

    // Search the open pack by name (accents and case ignored): matches the start of the name or of any word in it.
    // Best first: exact, then bigger places, then nearest to (nearLon, nearLat). [{name, kind, lon, lat}]
    Q_INVOKABLE QVariantList search(const QString &query, int limit, double nearLon, double nearLat) const;
    // name of the closest city/town/village/suburb within 5 km of a point, or "" (for naming a saved spot)
    Q_INVOKABLE QString nearestName(double lon, double lat);
    // the size of the open pack's map file in bytes (for "installed, 95 MB")
    Q_INVOKABLE double packBytes() const;
    // packs on the tablet: [{id, name, bytes, date, box{...}}] from <mapsFolder>/*/pack.json (map.omp alone also counts)
    Q_INVOKABLE QVariantList installedPacks() const;
    // write <mapsFolder>/<id>/pack.json for a freshly downloaded map.omp (bbox and size come from the file)
    Q_INVOKABLE bool writePackInfo(const QString &id, const QString &name, const QString &date) const;

signals:
    void packDirChanged();
    void viewChanged();

private:
    void load();
    void unmapFile();
    const uchar *base() const { return m_map; }
    bool findTile(int level, quint32 tx, quint32 ty, mappack::IndexEntry &e) const;
    const Tile *tile(int level, quint32 tx, quint32 ty);
    QString m_dir;
    bool m_loaded = false;
    QVariantMap m_box;
    double m_lon = 6.13, m_lat = 49.61, m_zoom = 13;
    QFile m_file;
    const uchar *m_map = nullptr;
    qint64 m_size = 0;
    mappack::Header m_hd;
    QCache<quint64, Tile> m_cache;
};
