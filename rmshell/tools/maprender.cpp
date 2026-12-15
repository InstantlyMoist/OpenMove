// Offline renderer test for MapView: draws views of a pack to PNG files with the launcher's own drawing code.
//   QT_QPA_PLATFORM=offscreen maprender <pack-dir> <out-prefix> <lon> <lat> <zoom> [<zoom> ...]
// Prints the time of the first (cold, tiles decoded) and second (warm) paint of each view. See scripts/render-map-test.sh.
#include "../mapview.h"
#include <QGuiApplication>
#include <QImage>
#include <QPainter>
#include <QElapsedTimer>
#include <QCoreApplication>
#include <QFile>
#include <QFileInfo>
#include <cstdio>

int main(int argc, char **argv) {
    QGuiApplication app(argc, argv);
    if (argc < 6) { fprintf(stderr, "usage: maprender <pack-dir> <out-prefix> <lon> <lat> <zoom>...\n"); return 2; }
    MapView mv;
    mv.setWidth(858); mv.setHeight(1060);
    mv.setPackDir(argv[1]);
    if (!mv.loaded()) { fprintf(stderr, "pack not loaded\n"); return 1; }
    mv.setCenterLon(atof(argv[3])); mv.setCenterLat(atof(argv[4]));
    for (int i = 5; i < argc; i++) {
        mv.setZoom(atof(argv[i]));
        QImage img(858, 1060, QImage::Format_ARGB32_Premultiplied);
        double ms[2];
        for (int pass = 0; pass < 2; pass++) {
            QElapsedTimer t; t.start();
            QPainter p(&img);
            mv.paint(&p);
            p.end();
            ms[pass] = t.nsecsElapsed() / 1e6;
        }
        QString out = QString("%1-z%2.png").arg(argv[2]).arg(argv[i]);
        img.save(out);
        printf("zoom %s: first paint %.0f ms, repeat %.0f ms -> %s\n", argv[i], ms[0], ms[1], qPrintable(out));
    }
    // a Mapsforge pack builds its name index in the background: wait for it (the map is usable meanwhile)
    if (mv.format() == "mapsforge") {
        QElapsedTimer t; t.start();
        while (mv.searchState() == "building") { QCoreApplication::processEvents(QEventLoop::AllEvents, 50); }
        printf("search index: %s after %.1f s, search.idx %lld bytes\n", qPrintable(mv.searchState()), t.elapsed() / 1000.0,
               (long long)QFileInfo(QString(argv[1]) + "/search.idx").size());
    }
    // queries: MAPRENDER_QUERY="amster,damrak" (default amster)
    const QStringList qs = QString(getenv("MAPRENDER_QUERY") && *getenv("MAPRENDER_QUERY") ? getenv("MAPRENDER_QUERY") : "amster").split(',');
    if (argc > 5) {
        for (const QString &q : qs) {
            QElapsedTimer t; t.start();
            QVariantList r = mv.search(q, 5, atof(argv[3]), atof(argv[4]));
            printf("search \"%s\": %zu hits in %.1f ms\n", qPrintable(q), size_t(r.size()), t.nsecsElapsed() / 1e6);
            for (const QVariant &v : r) { QVariantMap m = v.toMap(); printf("  %s (%s) %.4f %.4f\n", qPrintable(m["name"].toString()), qPrintable(m["kind"].toString()), m["lon"].toDouble(), m["lat"].toDouble()); }
        }
        printf("nearest: %s\n", qPrintable(mv.nearestName(atof(argv[3]), atof(argv[4]))));
    }
    return 0;
}
