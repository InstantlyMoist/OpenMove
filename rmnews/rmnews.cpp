// rmnews — a self-updating "News" document for reMarkable OS (Paper Pro Move).
//
// Fetches RSS/Atom feeds listed in feeds.conf, lays them out as a small newspaper
// sized for the 954x1696 panel, and atomically replaces the PDF of a document in
// xochitl's library. The page count is fixed (PAGES) so xochitl's page list for
// the document never goes stale. If no feed could be fetched, the previous
// edition is kept.
//
// usage: rmnews <feeds.conf> <output.pdf> [headlines.json]
//   (the optional JSON is read by the rmshell launcher)
#include <QGuiApplication>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QXmlStreamReader>
#include <QTextDocument>
#include <QTextDocumentFragment>
#include <QAbstractTextDocumentLayout>
#include <QPdfWriter>
#include <QPainter>
#include <QFontDatabase>
#include <QDateTime>
#include <QLocale>
#include <QFile>
#include <QDir>
#include <QTimer>
#include <QEventLoop>
#include <QThread>
#include <QJsonArray>
#include <QJsonObject>
#include <QJsonDocument>
#include <cstdio>
#include <cstdlib>

static constexpr int PAGES = 4;
// 954x1696 px at 264 ppi, in PDF points
static constexpr double PAGE_W = 954.0 / 264 * 72, PAGE_H = 1696.0 / 264 * 72, MARGIN = 13;

struct Item { QString title, summary, link; QDateTime when; };
struct Feed { QString name, url; int count = 6; QList<Item> items; bool ok = false; };

static QString clean(const QString &htmlish, int maxLen) {
    QString t = QTextDocumentFragment::fromHtml(htmlish).toPlainText().simplified();
    if (t.size() > maxLen) {
        t.truncate(maxLen);
        int sp = t.lastIndexOf(' ');
        if (sp > maxLen * 2 / 3) t.truncate(sp);
        t += QStringLiteral("…");
    }
    return t;
}

static QDateTime parseDate(const QString &s) {
    QDateTime d = QDateTime::fromString(s.trimmed(), Qt::RFC2822Date);
    if (!d.isValid()) d = QDateTime::fromString(s.trimmed(), Qt::ISODate);
    if (!d.isValid()) d = QDateTime::fromString(s.trimmed(), Qt::ISODateWithMs);
    return d;
}

// RSS 2.0 (<item>) and Atom (<entry>)
static QList<Item> parseFeed(const QByteArray &xml) {
    QList<Item> out;
    QXmlStreamReader x(xml);
    Item cur; bool in = false;
    while (!x.atEnd()) {
        x.readNext();
        if (x.isStartElement()) {
            const QString n = x.name().toString();
            if (n == "item" || n == "entry") { cur = Item(); in = true; }
            else if (in && n == "title") cur.title = clean(x.readElementText(QXmlStreamReader::IncludeChildElements), 160);
            else if (in && (n == "description" || n == "summary" || (n == "content" && cur.summary.isEmpty())))
                cur.summary = clean(x.readElementText(QXmlStreamReader::IncludeChildElements), 230);
            else if (in && n == "link" && cur.link.isEmpty()) {
                const QString href = x.attributes().value("href").toString();   // Atom
                const QString rel = x.attributes().value("rel").toString();
                if (!href.isEmpty()) { if (rel.isEmpty() || rel == "alternate") cur.link = href; }
                else cur.link = x.readElementText().trimmed();                 // RSS
            }
            else if (in && (n == "pubDate" || n == "updated" || n == "published" || n == "date") && !cur.when.isValid())
                cur.when = parseDate(x.readElementText());
        } else if (x.isEndElement() && (x.name() == u"item" || x.name() == u"entry")) {
            if (!cur.title.isEmpty()) out << cur;
            in = false;
        }
    }
    return out;
}

static QList<Feed> loadFeeds(const QString &path) {
    QList<Feed> feeds;
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) return feeds;
    for (const QByteArray &raw : f.readAll().split('\n')) {
        QString l = QString::fromUtf8(raw).trimmed();
        if (l.isEmpty() || l.startsWith('#')) continue;
        QStringList p = l.split('|');
        if (p.size() < 2) continue;
        Feed fd; fd.name = p[0].trimmed(); fd.url = p[1].trimmed();
        if (p.size() > 2) fd.count = qBound(1, p[2].trimmed().toInt(), 30);
        feeds << fd;
    }
    return feeds;
}

static void fetchAll(QList<Feed> &feeds) {
    QNetworkAccessManager nam;
    QEventLoop loop;
    int pending = feeds.size();
    for (Feed &fd : feeds) {
        QNetworkRequest rq{QUrl(fd.url)};
        rq.setHeader(QNetworkRequest::UserAgentHeader, "rmnews/1.0");
        rq.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
        rq.setTransferTimeout(20000);
        QNetworkReply *r = nam.get(rq);
        QObject::connect(r, &QNetworkReply::finished, [&, r, f = &fd]() {
            if (r->error() == QNetworkReply::NoError) {
                f->items = parseFeed(r->readAll());
                f->ok = !f->items.isEmpty();
            }
            if (!f->ok) fprintf(stderr, "rmnews: %s: %s\n", qPrintable(f->name), qPrintable(r->errorString()));
            r->deleteLater();
            if (--pending == 0) loop.quit();
        });
    }
    if (pending) { QTimer::singleShot(45000, &loop, &QEventLoop::quit); loop.exec(); }
}

static QString ago(const QDateTime &d, const QDateTime &now) {
    if (!d.isValid()) return QString();
    qint64 m = d.secsTo(now) / 60;
    if (m < 1) return "just now";
    if (m < 60) return QString("%1 min ago").arg(m);
    if (m < 48 * 60) return QString("%1 h ago").arg(m / 60);
    return QString("%1 days ago").arg(m / 1440);
}

static QString buildHtml(const QList<Feed> &feeds, const QList<int> &take, const QDateTime &now) {
    QLocale en(QLocale::English);
    QString h;
    h += "<html><body style=\"font-family:'Noto Sans'; color:#000;\">";
    h += "<p style=\"font-family:'EB Garamond'; font-size:26pt; font-weight:600; margin:0;\">The Daily Move</p>";
    h += QString("<p style=\"font-size:7pt; color:#444; margin-top:1px; margin-bottom:6px;\">%1 &middot; updated %2</p>")
             .arg(en.toString(now.date(), "dddd d MMMM yyyy"), now.toString("HH:mm"));
    h += "<hr/>";
    for (int i = 0; i < feeds.size(); ++i) {
        const Feed &fd = feeds[i];
        if (!fd.ok || take[i] == 0) continue;
        h += QString("<p style=\"font-size:7.5pt; font-weight:700; letter-spacing:1px; color:#555; margin-top:9px; margin-bottom:2px;\">%1</p>")
                 .arg(fd.name.toUpper().toHtmlEscaped());
        for (int k = 0; k < take[i] && k < fd.items.size(); ++k) {
            const Item &it = fd.items[k];
            h += QString("<p style=\"font-family:'EB Garamond'; font-size:12.5pt; font-weight:600; margin-top:5px; margin-bottom:0;\">%1</p>")
                     .arg(it.title.toHtmlEscaped());
            if (!it.summary.isEmpty() && it.summary != it.title)
                h += QString("<p style=\"font-size:7.5pt; color:#222; margin-top:1px; margin-bottom:0;\">%1</p>").arg(it.summary.toHtmlEscaped());
            QString a = ago(it.when, now);
            if (!a.isEmpty()) h += QString("<p style=\"font-size:6pt; color:#666; margin-top:1px; margin-bottom:0;\">%1</p>").arg(a);
        }
    }
    h += "</body></html>";
    return h;
}

int main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: rmnews <feeds.conf> <output.pdf> [headlines.json]\n"); return 2; }
    qputenv("QT_QPA_PLATFORM", "offscreen");
    QGuiApplication app(argc, argv);
    for (const char *f : {"/usr/share/fonts/ttf/noto/NotoSans-VariableFont_wdth,wght.ttf",
                          "/usr/share/fonts/ttf/ebgaramond/EBGaramond-VariableFont_wght.ttf"})
        QFontDatabase::addApplicationFont(f);

    const QString confPath = argv[1], outPath = argv[2];
    QList<Feed> feeds = loadFeeds(confPath);
    if (feeds.isEmpty()) { fprintf(stderr, "rmnews: no feeds in %s\n", qPrintable(confPath)); return 1; }

    // after wake-up Wi-Fi needs a moment: retry for up to ~1 min
    bool any = false;
    for (int attempt = 0; attempt < 6 && !any; ++attempt) {
        if (attempt) QThread::sleep(10);
        for (Feed &fd : feeds) { fd.items.clear(); fd.ok = false; }
        fetchAll(feeds);
        for (const Feed &fd : feeds) any |= fd.ok;
    }
    if (!any) { fprintf(stderr, "rmnews: no feed reachable, keeping previous edition\n"); return 1; }

    const QDateTime now = QDateTime::currentDateTime();
    QList<int> take;
    for (const Feed &fd : feeds) take << (fd.ok ? std::min<int>(fd.count, fd.items.size()) : 0);

    const QSizeF body(PAGE_W - 2 * MARGIN, PAGE_H - 2 * MARGIN);
    const QString tmp = outPath + ".tmp";
    QPdfWriter pdf(tmp);
    pdf.setResolution(72);                       // 1 device unit = 1 pt
    pdf.setPageSize(QPageSize(QSizeF(PAGE_W, PAGE_H), QPageSize::Point, "Move"));
    pdf.setPageMargins(QMarginsF(0, 0, 0, 0));
    pdf.setTitle("The Daily Move");
    pdf.setCreator("rmnews");
    QTextDocument doc;
    doc.setDocumentMargin(0);
    doc.documentLayout()->setPaintDevice(&pdf);  // lay out with the PDF's metrics, not the screen's
    auto layout = [&]() {
        doc.setHtml(buildHtml(feeds, take, now));
        doc.setPageSize(body);
        return doc.pageCount();
    };
    // trim stories (from the feed with the most) until everything fits on PAGES pages
    while (layout() > PAGES) {
        int big = -1;
        for (int i = 0; i < take.size(); ++i) if (take[i] > 1 && (big < 0 || take[i] > take[big])) big = i;
        if (big < 0) break;
        take[big]--;
    }

    {
        QPainter p(&pdf);
        for (int pg = 0; pg < PAGES; ++pg) {
            if (pg) pdf.newPage();
            p.save();
            p.translate(MARGIN, MARGIN - pg * body.height());
            doc.drawContents(&p, QRectF(0, pg * body.height(), body.width(), body.height()));
            p.restore();
            p.setPen(QColor("#888"));
            QFont f("Noto Sans"); f.setPointSizeF(6); p.setFont(f);
            p.drawText(QRectF(0, PAGE_H - MARGIN + 2, PAGE_W, MARGIN - 4), Qt::AlignCenter,
                       QString("%1 / %2").arg(pg + 1).arg(PAGES));
        }
    }
    // painter has ended → file is complete; atomic replace
    if (::rename(QFile::encodeName(tmp).constData(), QFile::encodeName(outPath).constData()) != 0) {
        perror("rmnews: rename"); return 1;
    }
    if (argc > 3) {                              // headlines for the launcher, atomically
        // each feed gives at most its "max stories", one from each feed in turn: a feed with a long list cannot push the others off the screen
        QJsonArray arr;
        for (int k = 0; k < 30; ++k)
            for (const Feed &fd : feeds) {
                if (!fd.ok || k >= fd.count || k >= fd.items.size()) continue;
                const Item &it = fd.items[k];
                QJsonObject o{{"feed", fd.name}, {"title", it.title}, {"summary", it.summary}, {"link", it.link}};
                if (it.when.isValid()) o["when"] = it.when.toUTC().toString(Qt::ISODate);
                arr.append(o);
            }
        QJsonObject root{{"updated", now.toUTC().toString(Qt::ISODate)}, {"items", arr}};
        const QString jp = argv[3], jt = jp + ".tmp";
        QFile jf(jt);
        if (jf.open(QIODevice::WriteOnly) && jf.write(QJsonDocument(root).toJson(QJsonDocument::Compact)) > 0) {
            jf.close();
            ::rename(QFile::encodeName(jt).constData(), QFile::encodeName(jp).constData());
        }
    }
    int stories = 0; for (int t : take) stories += t;
    printf("rmnews: wrote %s (%d stories, %d pages)\n", qPrintable(outPath), stories, PAGES);
    return 0;
}
