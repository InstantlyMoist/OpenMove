#pragma once
// MapView: draws an offline map pack (roads, rail, water, parks, buildings, names) with QPainter.
// A pack is a folder with map.omp (our own tiled format) or region.map (a Mapsforge map file from mapsforge.org), plus
// pack.json; the file is memory-mapped. Only the tiles for the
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
#include <atomic>
#include <thread>
#include "mappack.h"
#include "mapsforge.h"

class MapView : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(QString packDir READ packDir WRITE setPackDir NOTIFY packDirChanged)  // folder holding map.omp
    Q_PROPERTY(QString mapsFolder READ mapsFolder CONSTANT)                         // <home>/maps: one folder per pack
    Q_PROPERTY(bool loaded READ loaded NOTIFY packDirChanged)                       // map.omp opened fine
    Q_PROPERTY(QVariantMap box READ box NOTIFY packDirChanged)                      // {minLon, minLat, maxLon, maxLat}
    Q_PROPERTY(double centerLon READ centerLon WRITE setCenterLon NOTIFY viewChanged)
    Q_PROPERTY(double centerLat READ centerLat WRITE setCenterLat NOTIFY viewChanged)
    Q_PROPERTY(double zoom READ zoom WRITE setZoom NOTIFY viewChanged)
    Q_PROPERTY(QString format READ format NOTIFY packDirChanged)                    // "omp" or "mapsforge" ("" when nothing is open)
    Q_PROPERTY(QString searchState READ searchState NOTIFY searchChanged)           // ready | building | none (a Mapsforge pack before its name index exists)
    Q_PROPERTY(int searchProgress READ searchProgress NOTIFY searchChanged)         // 0..100 while building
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
    QString format() const { return !m_loaded ? QString() : m_mf ? QStringLiteral("mapsforge") : QStringLiteral("omp"); }
    QString searchState() const { return m_sstate; }
    int searchProgress() const { return m_sprog; }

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

    // true when path is a complete Mapsforge map file (magic, version, size in the header equals the file size)
    Q_INVOKABLE bool verifyMapsforge(const QString &path) const;
    // write <mapsFolder>/<id>/pack.json for a downloaded region.map: source url, Last-Modified date, size, bbox
    Q_INVOKABLE bool writeMapsforgeInfo(const QString &id, const QString &name, const QString &source, const QString &date) const;

signals:
    void searchChanged();
    void packDirChanged();
    void viewChanged();

private:
    void load();
    void unmapFile();
    const uchar *base() const { return m_map; }
    bool findTile(int level, quint32 tx, quint32 ty, mappack::IndexEntry &e) const;
    const Tile *tile(int level, quint32 tx, quint32 ty);
    const Tile *tileMf(int sub, quint32 tx, quint32 ty, int z, bool buildings);
    struct SearchView { const uchar *recs = nullptr; quint64 n = 0; const char *blob = nullptr; quint64 blobLen = 0; };
    bool searchView(SearchView &v) const;
    bool mapSearchFile();
    void startIndexBuild();
    void stopIndexBuild();
    QString m_dir;
    bool m_loaded = false;
    QVariantMap m_box;
    double m_lon = 6.13, m_lat = 49.61, m_zoom = 13;
    QFile m_file;
    const uchar *m_map = nullptr;
    qint64 m_size = 0;
    mappack::Header m_hd;
    QCache<quint64, Tile> m_cache;
    bool m_mf = false;                                 // the open pack is a Mapsforge file
    mapsforge::File m_mff;
    QFile m_sfile;                                     // search.idx of a Mapsforge pack, mapped
    const uchar *m_sidx = nullptr;
    qint64 m_ssize = 0;
    QString m_sstate = QStringLiteral("ready");
    int m_sprog = 0;
    std::thread m_idxThread;
    std::atomic<bool> m_idxCancel{false};
    int m_gen = 0;                                     // bumped on every load, so a late result of an older build is ignored
};
