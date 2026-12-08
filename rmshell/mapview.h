#pragma once
// MapView: draws an offline map pack (vector roads, water, parks, buildings and place names) with QPainter.
// The pack is a folder with map.txt (format in docs/maps.md). The QML side owns the view (centre and zoom);
// this item only draws it, so it repaints once per change, never on a timer.
#include <QQuickPaintedItem>
#include <QVector>
#include <QVariantList>
#include <QVariantMap>
#include <QString>

class MapView : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(QString packDir READ packDir WRITE setPackDir NOTIFY packDirChanged)  // folder holding map.txt
    Q_PROPERTY(QString mapsFolder READ mapsFolder CONSTANT)                         // <home>/maps: one folder per pack
    Q_PROPERTY(bool loaded READ loaded NOTIFY packDirChanged)                       // map.txt read fine
    Q_PROPERTY(QVariantMap box READ box NOTIFY packDirChanged)                      // {minLon, minLat, maxLon, maxLat}
    Q_PROPERTY(double centerLon READ centerLon WRITE setCenterLon NOTIFY viewChanged)
    Q_PROPERTY(double centerLat READ centerLat WRITE setCenterLat NOTIFY viewChanged)
    Q_PROPERTY(double zoom READ zoom WRITE setZoom NOTIFY viewChanged)
public:
    struct Line { int cls; QVector<double> xy; };       // lon, lat pairs
    struct Poly { int kind; QVector<double> xy; };
    struct Label { int kind; double lon, lat; QString name; };

    explicit MapView(QQuickItem *parent = nullptr);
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

    // every named place in the pack: [{name, kind, lon, lat}], for the search box
    Q_INVOKABLE QVariantList places() const;
    // the size of the pack's map file in bytes (for "installed, 95 MB")
    Q_INVOKABLE double packBytes() const;

signals:
    void packDirChanged();
    void viewChanged();

private:
    void load();
    QString m_dir;
    bool m_loaded = false;
    QVariantMap m_box;
    double m_lon = 6.13, m_lat = 49.61, m_zoom = 13;
    QVector<Line> m_roads, m_rails;
    QVector<Poly> m_areas;
    QVector<Label> m_labels;
    double m_bytes = 0;
};
