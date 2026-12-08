#include "browser.h"
#include "browserparse.h"
#include "live.h"
#include "sys.h"
#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QBuffer>
#include <QImage>
#include <QImageReader>
#include <QJsonDocument>
#include <QNetworkCookieJar>
#include <QRegularExpression>
#include <QUrlQuery>

static const QByteArray kUA = "Mozilla/5.0 (X11; Linux aarch64; rv:128.0) Gecko/20100101 Firefox/128.0";
static const char *kProbeDefault = "http://connectivitycheck.gstatic.com/generate_204";
static const QString kImgDir = "/tmp/rmbrowser";
static const qint64 kMaxBody = 8 * 1024 * 1024;

Browser::Browser(Sys *sys, QObject *parent) : QObject(parent), m_sys(sys) {
    m_nam.setCookieJar(new QNetworkCookieJar(&m_nam));          // session cookies only, in memory
    m_nam.setRedirectPolicy(QNetworkRequest::NoLessSafeRedirectPolicy);
    QDir(kImgDir).removeRecursively();
    QDir().mkpath(kImgDir);
}

QNetworkRequest Browser::makeRequest(const QUrl &u) const {
    QNetworkRequest r(u);
    r.setHeader(QNetworkRequest::UserAgentHeader, kUA);
    r.setRawHeader("Accept", "text/html,application/xhtml+xml,text/plain;q=0.9,*/*;q=0.5");
    r.setRawHeader("Accept-Language", "en-US,en;q=0.8");
    r.setTransferTimeout(15000);
    r.setMaximumRedirectsAllowed(8);
    return r;
}

QString Browser::errorText(QNetworkReply::NetworkError e, const QUrl &u) {
    const QString host = u.host();
    switch (e) {
    case QNetworkReply::HostNotFoundError: return "Can't find " + host + ". Check the address, and that Wi-Fi is on.";
    case QNetworkReply::TimeoutError: return "The page took too long to answer (15 seconds).";
    case QNetworkReply::ConnectionRefusedError: return host + " refused the connection.";
    case QNetworkReply::RemoteHostClosedError: return host + " closed the connection.";
    case QNetworkReply::SslHandshakeFailedError: return "A secure connection to " + host + " could not be made.";
    case QNetworkReply::TooManyRedirectsError: return "The page keeps redirecting.";
    case QNetworkReply::InsecureRedirectError: return "The page tried to move to an insecure address, so it was stopped.";
    case QNetworkReply::ContentNotFoundError: return "That page doesn't exist (404).";
    case QNetworkReply::AuthenticationRequiredError: return "This page needs a login this browser can't give.";
    case QNetworkReply::ContentAccessDenied: return "That page is not allowed (403).";
    case QNetworkReply::TemporaryNetworkFailureError:
    case QNetworkReply::NetworkSessionFailedError:
    case QNetworkReply::UnknownNetworkError: return "No connection. Is Wi-Fi on?";
    default: return "Couldn't load the page (" + host + ").";
    }
}

static bool isPlainHost(const QUrl &u) {            // IP addresses, single-word and local names don't get an https upgrade
    const QString h = u.host();
    return h.isEmpty() || !h.contains('.') || h.endsWith(".local") || QHostAddress().setAddress(h);
}

void Browser::load(const QString &url, bool reader, bool images) {
    m_wantReader = reader; m_wantImages = images;
    QUrl u(url, QUrl::TolerantMode);
    // "localhost:8080" parses with "localhost" as the scheme: only known schemes count as one
    static const QStringList schemes{"http", "https", "file", "data", "about"};
    bool added = false;
    if (u.scheme().isEmpty() || !schemes.contains(u.scheme().toLower())) {
        const QUrl w("https://" + url, QUrl::TolerantMode);
        if (u.scheme().isEmpty() || (w.isValid() && !w.host().isEmpty() && !url.contains("://"))) { u = w; added = true; }
    }
    if (added && (isPlainHost(u) || m_plainHosts.contains(u.host()))) u.setScheme("http");
    const bool up = u.scheme() == "http" && !isPlainHost(u) && !m_plainHosts.contains(u.host());
    if (up) u.setScheme("https");
    start(u, QByteArray(), up);
}

void Browser::submit(const QString &url, const QString &body, bool reader, bool images) {
    m_wantReader = reader; m_wantImages = images;
    start(QUrl(url, QUrl::TolerantMode), body.toUtf8(), false);
}

void Browser::loadPortal(bool reader) {
    const QString p = m_sys->config().value("browser").toMap().value("portalProbe", kProbeDefault).toString();
    const QUrl u(p.startsWith("http://") ? p : QString(kProbeDefault));
    m_plainHosts << u.host();
    m_wantReader = reader; m_wantImages = false;
    start(u, QByteArray(), false);
}

void Browser::dropImages() {
    ++m_imgGen; m_imgQueue.clear();
    const auto act = m_imgReplies;
    for (QNetworkReply *r : act) r->abort();
}

void Browser::stop() {
    ++m_gen;
    dropImages();
    if (m_reply) { QNetworkReply *r = m_reply; m_reply = nullptr; r->abort(); r->deleteLater(); emit busyChanged(); }
}

void Browser::start(const QUrl &url, const QByteArray &post, bool upgraded) {
    ++m_gen;
    const bool wasBusy = m_reply != nullptr;
    if (m_reply) { QNetworkReply *o = m_reply; m_reply = nullptr; o->abort(); o->deleteLater(); }
    dropImages();
    const auto old = QDir(kImgDir).entryList(QStringList() << "*.png", QDir::Files);        // tmpfs: don't let page images pile up
    for (const QString &f : old) QFile::remove(kImgDir + "/" + f);
    if (!url.isValid() || (url.scheme() != "http" && url.scheme() != "https" && url.scheme() != "file")) {
        if (wasBusy) emit busyChanged();
        emit pageFailed(url.toString(), "That address doesn't look right.");
        return;
    }
    QNetworkRequest r = makeRequest(url);
    QNetworkReply *rep;
    if (post.isNull()) rep = m_nam.get(r);
    else {
        r.setHeader(QNetworkRequest::ContentTypeHeader, "application/x-www-form-urlencoded");
        rep = m_nam.post(r, post);
    }
    m_reply = rep;
    emit busyChanged();
    const int gen = m_gen;
    connect(rep, &QNetworkReply::downloadProgress, this, [rep](qint64 got, qint64) { if (got > kMaxBody) rep->abort(); });
    connect(rep, &QNetworkReply::finished, this, [this, rep, url, upgraded, post, gen]() {
        rep->deleteLater();
        if (gen != m_gen) return;
        m_reply = nullptr;
        emit busyChanged();
        finished(rep, url, upgraded, post);
    });
}

void Browser::finished(QNetworkReply *r, const QUrl &asked, bool upgraded, const QByteArray &post) {
    const int status = r->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    const QUrl finalUrl = r->url();
    const QByteArray body = r->readAll();
    const QString ctype = r->header(QNetworkRequest::ContentTypeHeader).toString();
    if (r->error() != QNetworkReply::NoError && status == 0) {
        if (upgraded) {                     // no https here: try the address as typed, and remember
            QUrl plain = asked; plain.setScheme("http");
            m_plainHosts << plain.host();
            start(plain, post, false);
            return;
        }
        emit pageFailed(asked.toString(), errorText(r->error(), asked));
        return;
    }
    if (r->error() == QNetworkReply::OperationCanceledError) { emit pageFailed(asked.toString(), "That page is too big to show."); return; }
    deliver(QVariantMap{{"status", status}}, finalUrl, body, ctype);
}

void Browser::deliver(QVariantMap meta, const QUrl &finalUrl, const QByteArray &body, const QString &ctype) {
    const int status = meta.value("status").toInt();
    const QString ct = ctype.toLower();
    const QString path = finalUrl.path();
    QVariantMap doc;
    QString kind = "html";
    if (finalUrl.host() == "html.duckduckgo.com" && path.startsWith("/html")) {
        doc = BrowserParse::ddgResults(BrowserParse::decodeBody(body, ctype, false)); kind = "search";
    } else if (path.endsWith("/api.php") && QUrlQuery(finalUrl).queryItemValue("list") == "search") {
        doc = BrowserParse::wikiResults(body, finalUrl.host()); kind = "search";
    } else if (ct.contains("json")) {
        const QJsonDocument j = QJsonDocument::fromJson(body);
        doc = BrowserParse::textDoc(j.isNull() || body.size() > 1000000 ? BrowserParse::decodeBody(body, ctype, false) : QString::fromUtf8(j.toJson(QJsonDocument::Indented)));
        kind = "text";
    } else if (ct.startsWith("text/plain") || ct.contains("markdown") || ct.contains("xml") || ct.startsWith("text/css") || ct.contains("javascript")) {
        if (ct.contains("xhtml")) goto html;
        doc = BrowserParse::textDoc(BrowserParse::decodeBody(body, ctype, false)); kind = "text";
    } else if (ct.isEmpty() || ct.contains("html") || ct.startsWith("text/")) {
    html:
        const QString html = BrowserParse::decodeBody(body, ctype, true);
        doc = BrowserParse::htmlToDoc(html, finalUrl, m_wantReader);
        bool usedReader = m_wantReader;
        if (m_wantReader && doc.value("chars").toInt() < 150) {          // reader mode found nothing: show the whole page
            const QVariantMap full = BrowserParse::htmlToDoc(html, finalUrl, false);
            if (full.value("chars").toInt() > doc.value("chars").toInt() + 100) { doc = full; usedReader = false; }
        }
        if (doc.value("chars").toInt() < 300 && doc.value("forms").toList().isEmpty()) {        // script-built news pages: schema.org article text
            const QString art = extractArticle(body, ctype.toUtf8());
            if (art.size() > 300) {
                QVariantList blocks;
                for (const QString &p : art.split("\n\n", Qt::SkipEmptyParts)) {
                    const bool h = p.startsWith(QStringLiteral("▍"));
                    QString t = h ? p.mid(1) : p;
                    t.replace('&', "&amp;").replace('<', "&lt;").replace('>', "&gt;");
                    blocks << QVariantMap{{"type", h ? "h2" : "p"}, {"text", t}};
                }
                doc.insert("blocks", blocks); doc.insert("chars", int(art.size())); doc.insert("images", QVariantList()); doc.insert("links", QStringList());
            }
        }
        doc.insert("usedReader", usedReader);
    } else {
        QString what = ct.section(';', 0, 0).trimmed();
        if (ct.contains("pdf")) what = "PDF";
        else if (ct.contains("epub")) what = "EPUB";
        doc = BrowserParse::noteDoc("Can't show this file type (" + what + ").");
        kind = "unsupported";
    }
    if (status >= 400 && doc.value("chars").toInt() < 100 && doc.value("forms").toList().isEmpty()) {
        emit pageFailed(finalUrl.toString(), status == 404 ? "That page doesn't exist (404)." : status == 403 ? "That page is not allowed (403)."
                        : status >= 500 ? "The site has a problem (error " + QString::number(status) + "). Try again later." : "The site answered with error " + QString::number(status) + ".");
        return;
    }
    doc.insert("url", finalUrl.toString(QUrl::FullyEncoded));
    doc.insert("kind", kind);
    doc.insert("status", status);
    if (doc.value("title").toString().isEmpty()) doc.insert("title", finalUrl.host());
    if (!m_wantImages) doc.insert("images", QVariantList());
    emit pageReady(doc);
    if (m_wantImages) fetchImages(doc.value("images").toList());
}

void Browser::loadFile(const QString &fileUrl, const QString &pretendUrl, bool reader, bool images, const QString &kind) {
    QString p = fileUrl; if (p.startsWith("file://")) p = p.mid(7);
    QFile f(p);
    if (!f.open(QIODevice::ReadOnly)) { emit pageFailed(pretendUrl, "Can't read " + p); return; }
    const QByteArray body = f.readAll();
    m_wantReader = reader; m_wantImages = images;
    QUrl u(pretendUrl);
    QString ct = "text/html; charset=utf-8";
    if (kind == "search") ct = "text/html";
    deliver(QVariantMap{{"status", 200}}, u, body, ct);
}

// ── images: first few of a page, grey, page width ───────────────────────────
void Browser::fetchImages(const QVariantList &imgs) {
    ++m_imgGen; m_imgQueue.clear();
    int n = 0;
    for (const QVariant &v : imgs) { if (n++ >= 10) break; m_imgQueue << qMakePair(v.toMap().value("src").toString(), m_imgGen); }
    for (int i = 0; i < 3; i++) nextImage();
}

void Browser::nextImage() {
    if (m_imgQueue.isEmpty() || m_imgActive >= 3) return;
    const auto job = m_imgQueue.takeFirst();
    const QString src = job.first;
    const QString file = kImgDir + "/" + QString::fromLatin1(QCryptographicHash::hash(src.toUtf8(), QCryptographicHash::Md5).toHex()) + ".png";
    if (QFile::exists(file)) {
        const QImage im(file); emit imageReady(src, file, im.width(), im.height()); nextImage(); return;
    }
    m_imgActive++;
    QNetworkReply *rep = m_nam.get(makeRequest(QUrl(src)));
    m_imgReplies << rep;
    connect(rep, &QNetworkReply::downloadProgress, this, [rep](qint64 got, qint64) { if (got > 3 * 1024 * 1024) rep->abort(); });
    connect(rep, &QNetworkReply::finished, this, [this, rep, src, file, job]() {
        rep->deleteLater();
        m_imgReplies.removeOne(rep);
        m_imgActive--;
        if (job.second == m_imgGen) {
            QImage im;
            if (rep->error() == QNetworkReply::NoError) {
                QByteArray data = rep->readAll();
                QBuffer buf(&data); buf.open(QIODevice::ReadOnly);
                QImageReader rd(&buf);
                const QSize sz = rd.size();
                if (sz.isValid() && sz.width() <= 4000 && sz.height() <= 4000) {
                    if (sz.width() > 858) rd.setScaledSize(QSize(858, qMax(1, int(qint64(sz.height()) * 858 / sz.width()))));
                    rd.read(&im);
                }
            }
            if (im.isNull()) emit imageReady(src, QString(), 0, 0);
            else {
                im = im.convertToFormat(QImage::Format_Grayscale8);
                if (im.width() > 858) im = im.scaledToWidth(858, Qt::SmoothTransformation);
                if (im.save(file, "PNG")) emit imageReady(src, file, im.width(), im.height());
                else emit imageReady(src, QString(), 0, 0);
            }
        }
        nextImage();
    });
}

// ── captive portal check ────────────────────────────────────────────────────
void Browser::setInternet(const QString &state, const QString &url) {
    if (state == m_internet && url == m_portalUrl) return;
    m_internet = state; m_portalUrl = url;
    emit portalChanged();
}

void Browser::checkPortal(bool force) {
    const QVariantMap cfg = m_sys->config().value("browser").toMap();
    if (!force && !cfg.value("portalCheck", true).toBool()) return;
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (m_probing || (!force && now - m_lastProbe < 60000)) return;
    m_lastProbe = now;
    QString probe = cfg.value("portalProbe", kProbeDefault).toString();
    if (!probe.startsWith("http://")) probe = kProbeDefault;          // plain HTTP on purpose: a portal can only hijack that
    const bool is204 = probe.endsWith("/generate_204");
    QNetworkRequest r{QUrl(probe)};
    r.setHeader(QNetworkRequest::UserAgentHeader, "Mozilla/5.0 (X11; Linux aarch64; rv:128.0) Gecko/20100101 Firefox/128.0");
    r.setRawHeader("Cache-Control", "no-cache");
    r.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);
    r.setTransferTimeout(6000);
    m_probing = true;
    QNetworkReply *rep = m_probe.get(r);
    connect(rep, &QNetworkReply::finished, this, [this, rep, probe, is204]() {
        rep->deleteLater();
        m_probing = false;
        const int st = rep->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QByteArray body = rep->readAll();
        if (st == 0) { setInternet("offline", QString()); return; }
        if (st == 204) { setInternet("online", QString()); return; }
        if (st >= 300 && st < 400) {
            const QUrl loc = QUrl(probe).resolved(QUrl(QString::fromLatin1(rep->rawHeader("Location"))));
            setInternet("portal", loc.isValid() && !loc.isEmpty() ? loc.toString() : probe);
            return;
        }
        if (st == 200) {
            const bool ok = !is204 ? (body.contains("success") || body.contains("captive-portal")) : body.trimmed().isEmpty();
            setInternet(ok ? "online" : "portal", ok ? QString() : probe);
            return;
        }
        setInternet("unknown", QString());
    });
}
