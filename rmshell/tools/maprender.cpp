// Offline renderer test for MapView: draws views of a pack to PNG files with the launcher's own drawing code.
//   QT_QPA_PLATFORM=offscreen maprender <pack-dir> <out-prefix> <lon> <lat> <zoom> [<zoom> ...]
// Prints the time of the first (cold, tiles decoded) and second (warm) paint of each view. See scripts/render-map-test.sh.
#include "../mapview.h"
#include <QGuiApplication>
#include <QImage>
#include <QPainter>
#include <QElapsedTimer>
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
    if (argc > 5) {
        QVariantList r = mv.search("amster", 5, atof(argv[3]), atof(argv[4]));
        for (const QVariant &v : r) { QVariantMap m = v.toMap(); printf("search amster: %s (%s) %.4f %.4f\n", qPrintable(m["name"].toString()), qPrintable(m["kind"].toString()), m["lon"].toDouble(), m["lat"].toDouble()); }
        printf("nearest: %s\n", qPrintable(mv.nearestName(atof(argv[3]), atof(argv[4]))));
    }
    return 0;
}
