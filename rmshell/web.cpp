#include "web.h"
#include "fonts.h"
#include "sys.h"
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkInterface>
#include <QRandomGenerator>
#include <QRegularExpression>
#include <QDateTime>
#include <QDir>
#include <QUrl>
#include <QUrlQuery>
#include <QMap>
#include <QBuffer>
#include <QFile>
#include <QFileInfo>
#include <QImage>
#include <QImageReader>
#include <QImageWriter>
#include <QPainter>
#include <QSaveFile>
#include <zlib.h>
#include <QJSEngine>

static const qint64 MAX_UPLOAD = 50LL * 1024 * 1024;
static const qint64 MAX_FORM = 64 * 1024;
static const qint64 MAX_PICTURE = 25LL * 1024 * 1024;
static const qint64 MAX_FONT = 40LL * 1024 * 1024;
static const qint64 MAX_QUOTES = 8LL * 1024 * 1024;
static const int IDLE_MINUTES = 15;
static const int MAX_CONNS = 4;

extern const char *WEB_PAGE;
extern const char *WEB_LOGIN;

static bool looksLikeText(const QString &t) {
    if (t.size() < 200) return false;
    int good = 0, bad = 0;
    for (QChar c : t) { if (c.isSpace()) continue; if (c.isLetterOrNumber() || QString(".,;:'\"!?-()").contains(c)) ++good; else ++bad; }
    return good > 0 && bad * 5 < good;
}

// ── helpers ──────────────────────────────────────────────────────────────────
static QHash<QString, QString> parseForm(const QByteArray &body) {
    QHash<QString, QString> m;
    for (const QByteArray &kv : body.split('&')) {
        const int e = kv.indexOf('=');
        if (e < 0) continue;
        auto dec = [](QByteArray v) { v.replace('+', ' '); return QUrl::fromPercentEncoding(v); };
        m.insert(dec(kv.left(e)), dec(kv.mid(e + 1)));
    }
    return m;
}
static QString clean(const QString &s, int max) {   // no control characters (newlines stay), trimmed, limited
    QString o;
    for (QChar c : s) o += (c.unicode() < 32 && c != '\n') || c == QChar(0x7f) ? QChar(' ') : c;
    return o.trimmed().left(max);
}
static bool sameSecret(const QByteArray &a, const QByteArray &b) {
    if (a.isEmpty() || a.size() != b.size()) return false;
    int d = 0; for (int i = 0; i < a.size(); ++i) d |= a[i] ^ b[i];
    return d == 0;
}

WebServer::WebServer(Sys *sys, QObject *parent) : QObject(parent), m_sys(sys) {
    bool ok = false;
    const int p = qEnvironmentVariableIntValue("RMSHELL_WEB_PORT", &ok);
    if (ok && p > 0 && p < 65536) m_port = quint16(p);
    connect(&m_server, &QTcpServer::newConnection, this, &WebServer::onNewConnection);
    m_idle.setInterval(20000);
    connect(&m_idle, &QTimer::timeout, this, &WebServer::checkIdle);
    connect(sys, &Sys::configChanged, this, &WebServer::sync);
    QDir().mkpath(picturesDir());
    m_picScan.setSingleShot(true); m_picScan.setInterval(700);         // a file arriving over Bluetooth changes many times
    connect(&m_picScan, &QTimer::timeout, this, &WebServer::scanPictures);
    connect(&m_picWatch, &QFileSystemWatcher::directoryChanged, this, [this] { m_picScan.start(); });
    scanPictures();
    // never start a launcher with the page already on: a stale "enabled" means nothing
    if (sys->config().value("web").toMap().value("enabled").toBool()) turnOffSetting();
}

void WebServer::turnOffSetting() { m_sys->setConfig(QVariantMap{{"web", QVariantMap{{"enabled", false}}}}); }

void WebServer::sync() {
    const bool want = m_sys->config().value("web").toMap().value("enabled").toBool();
    if (want && !running()) {
        if (!start()) QTimer::singleShot(0, this, [this] { turnOffSetting(); });
    } else if (!want && running()) stop();
}

QHostAddress WebServer::wifiAddress() const {
    const QNetworkInterface wl = QNetworkInterface::interfaceFromName("wlan0");
    if (wl.isValid() && (wl.flags() & QNetworkInterface::IsUp))
        for (const QNetworkAddressEntry &e : wl.addressEntries())
            if (e.ip().protocol() == QAbstractSocket::IPv4Protocol) return e.ip();
    return {};
}

bool WebServer::start() {
    m_addr = wifiAddress();
    if (m_addr.isNull()) { m_message = "No Wi-Fi connection."; emit changed(); return false; }
    if (!m_server.listen(m_addr, m_port)) { m_message = "Could not listen on port " + QString::number(m_port) + "."; emit changed(); return false; }
    m_pin = QString("%1").arg(QRandomGenerator::system()->bounded(1000000), 6, 10, QChar('0'));
    QByteArray t; for (int i = 0; i < 4; ++i) t += QByteArray::number(QRandomGenerator::system()->generate64(), 16);
    m_token = QString::fromLatin1(t);
    m_url = "http://" + m_addr.toString() + ":" + QString::number(m_port);
    m_message.clear(); m_fails = 0; m_lockUntil = 0; m_lockSecs = 30;
    m_lastRequest = QDateTime::currentMSecsSinceEpoch();
    m_idle.start();
    emit changed();
    return true;
}

void WebServer::stop(const QString &msg) {
    m_server.close();
    m_idle.stop();
    const auto socks = m_conns.keys();
    m_conns.clear();
    for (QTcpSocket *s : socks) { s->abort(); s->deleteLater(); }
    m_pin.clear(); m_url.clear(); m_token.clear();
    m_message = msg;
    emit changed();
}

void WebServer::checkIdle() {
    if (QDateTime::currentMSecsSinceEpoch() - m_lastRequest > IDLE_MINUTES * 60 * 1000LL) {
        stop("Switched off after 15 minutes without use.");
        turnOffSetting();
        return;
    }
    if (wifiAddress() != m_addr) {   // Wi-Fi lost, or back with another address
        stop(wifiAddress().isNull() ? "Wi-Fi connection lost." : "Wi-Fi address changed. Switch it on again.");
        turnOffSetting();
    }
}

void WebServer::onNewConnection() {
    while (QTcpSocket *s = m_server.nextPendingConnection()) {
        if (m_conns.size() >= MAX_CONNS) { s->abort(); s->deleteLater(); continue; }
        Conn c; c.started = QDateTime::currentMSecsSinceEpoch();
        c.timeout = new QTimer(s); c.timeout->setSingleShot(true); c.timeout->setInterval(20000);   // no data for 20 s
        connect(c.timeout, &QTimer::timeout, s, [this, s] { m_conns.remove(s); s->abort(); s->deleteLater(); });
        c.timeout->start();
        m_conns.insert(s, c);
        connect(s, &QTcpSocket::readyRead, this, [this, s] { onReadyRead(s); });
        connect(s, &QTcpSocket::disconnected, this, [this, s] { m_conns.remove(s); s->deleteLater(); });
    }
}

void WebServer::onReadyRead(QTcpSocket *s) {
    auto it = m_conns.find(s);
    if (it == m_conns.end()) return;
    Conn &c = *it;
    c.buf += s->readAll();
    c.timeout->start();
    if (QDateTime::currentMSecsSinceEpoch() - c.started > 10 * 60 * 1000LL) { m_conns.remove(s); s->abort(); s->deleteLater(); return; }
    if (!c.headersDone) {
        const int e = c.buf.indexOf("\r\n\r\n");
        if (e < 0) { if (c.buf.size() > 16384) { reply(s, 431, "text/plain", "Headers too large"); m_conns.remove(s); } return; }
        const QList<QByteArray> lines = c.buf.left(e).split('\n');
        const QList<QByteArray> rl = lines.value(0).trimmed().split(' ');
        if (rl.size() != 3 || !rl[2].startsWith("HTTP/1.")) { reply(s, 400, "text/plain", "Bad request"); m_conns.remove(s); return; }
        c.method = QString::fromLatin1(rl[0]); c.path = QString::fromLatin1(rl[1]);
        for (int i = 1; i < lines.size(); ++i) {
            const int k = lines[i].indexOf(':');
            if (k > 0) c.headers.insert(QString::fromLatin1(lines[i].left(k)).trimmed().toLower(), QString::fromUtf8(lines[i].mid(k + 1)).trimmed());
        }
        c.bodyStart = e + 4;
        c.headersDone = true;
        if (c.headers.contains("transfer-encoding")) { reply(s, 411, "text/plain", "Length required"); m_conns.remove(s); return; }
        c.length = c.headers.value("content-length").toLongLong();
        const QString path = c.path.section('?', 0, 0);
        const qint64 limit = path == "/upload" ? MAX_UPLOAD + 64 * 1024 : path == "/pictures" ? MAX_PICTURE + 64 * 1024 : path == "/fonts" ? MAX_FONT + 64 * 1024 : (path == "/quotes" || path == "/flashcards" || path == "/journal") ? MAX_QUOTES + 64 * 1024 : MAX_FORM;
        if (c.length < 0 || c.length > limit) { reply(s, 413, "text/plain", "Too large"); m_conns.remove(s); return; }
        if (c.method == "POST" && !c.headers.contains("content-length")) { reply(s, 411, "text/plain", "Length required"); m_conns.remove(s); return; }
        // unauthenticated posts are refused before any body is read
        if (c.method == "POST" && path != "/login" && !authed(c)) { reply(s, 401, "text/plain", "PIN required"); m_conns.remove(s); return; }
        if (c.headers.value("expect").toLower() == "100-continue" && c.length > 0) { s->write("HTTP/1.1 100 Continue\r\n\r\n"); c.continued = true; }
    }
    if (c.buf.size() - c.bodyStart >= c.length) {
        Conn done = c;
        m_conns.remove(s);
        done.timeout = nullptr;
        handle(s, done);
    }
}

bool WebServer::authed(const Conn &c) const {
    if (m_token.isEmpty()) return false;
    for (const QString &part : c.headers.value("cookie").split(';')) {
        const QString p = part.trimmed();
        if (p.startsWith("sid=") && sameSecret(p.mid(4).toLatin1(), m_token.toLatin1())) return true;
    }
    return false;
}

void WebServer::reply(QTcpSocket *s, int code, const QByteArray &type, const QByteArray &body, const QByteArray &extra) {
    static const QMap<int, const char *> names = {{200, "OK"}, {303, "See Other"}, {400, "Bad Request"}, {401, "Unauthorized"}, {403, "Forbidden"},
        {404, "Not Found"}, {405, "Method Not Allowed"}, {411, "Length Required"}, {413, "Payload Too Large"}, {429, "Too Many Requests"},
        {431, "Request Header Fields Too Large"}, {500, "Internal Server Error"}};
    QByteArray h = "HTTP/1.1 " + QByteArray::number(code) + " " + names.value(code, "OK") + "\r\nContent-Type: " + type +
        "\r\nContent-Length: " + QByteArray::number(body.size()) +
        "\r\nConnection: close\r\nCache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\nReferrer-Policy: no-referrer\r\n"
        "Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; img-src 'self' blob:; connect-src 'self'; form-action 'self'\r\n" + extra + "\r\n";
    s->write(h + body);
    s->disconnectFromHost();
}
void WebServer::json(QTcpSocket *s, int code, const QJsonValue &v) {
    reply(s, code, "application/json; charset=utf-8", QJsonDocument(v.toObject()).toJson(QJsonDocument::Compact));
}

QByteArray WebServer::shoppingJson() const {
    const QJsonObject need = QJsonDocument::fromJson(m_sys->readData("shopping").toUtf8()).object();
    QJsonArray a; for (auto it = need.begin(); it != need.end(); ++it) a << it.key();
    // things the tablet's list knows (kept by the Shopping app) that are not needed right now: tappable on the phone page
    const QJsonObject own = QJsonDocument::fromJson(m_sys->readData("shopping_items").toUtf8()).object();
    QJsonArray known; for (const QJsonValue &v : own.value("extra").toArray()) if (v.isString() && !need.contains(v.toString())) known << v.toString();
    return QJsonDocument(QJsonObject{{"items", a}, {"known", known}}).toJson(QJsonDocument::Compact);
}

QByteArray WebServer::remindersJson() const {
    const QJsonArray a = QJsonDocument::fromJson(m_sys->readData("reminders").toUtf8()).array();
    return QJsonDocument(QJsonObject{{"items", a}}).toJson(QJsonDocument::Compact);
}

void WebServer::reminders(QTcpSocket *s, const QHash<QString, QString> &f) {
    QJsonArray a = QJsonDocument::fromJson(m_sys->readData("reminders").toUtf8()).array();
    const QString add = clean(f.value("add"), 80).replace('\n', ' ').simplified();
    if (!add.isEmpty()) {
        if (a.size() >= 200) { json(s, 400, QJsonObject{{"error", "The list is full."}}); return; }
        int id = 0; for (const QJsonValue &v : a) id = qMax(id, v.toObject().value("id").toInt());
        qint64 due = 0; bool withTime = false;
        const QDate d = QDate::fromString(f.value("date"), "yyyy-MM-dd");
        if (d.isValid()) {
            const QTime t = QTime::fromString(f.value("time"), "HH:mm");
            withTime = t.isValid();
            due = QDateTime(d, withTime ? t : QTime(0, 0)).toMSecsSinceEpoch();
        }
        a.append(QJsonObject{{"id", id + 1}, {"text", add}, {"due", double(due)}, {"time", withTime}, {"done", false}});
    } else if (f.contains("remove")) {
        const int id = f.value("remove").toInt();
        QJsonArray keep; for (const QJsonValue &v : a) if (v.toObject().value("id").toInt() != id) keep << v;
        a = keep;
    } else { json(s, 400, QJsonObject{{"error", "Nothing to add."}}); return; }
    m_sys->writeData("reminders", QString::fromUtf8(QJsonDocument(a).toJson(QJsonDocument::Compact)));
    emit dataChanged("reminders");
    reply(s, 200, "application/json; charset=utf-8", remindersJson());
}

void WebServer::shopping(QTcpSocket *s, const QHash<QString, QString> &f) {
    QJsonObject need = QJsonDocument::fromJson(m_sys->readData("shopping").toUtf8()).object();
    const QString add = clean(f.value("add"), 60).replace('\n', ' '), rem = f.value("remove");
    if (!add.isEmpty()) {
        need.insert(add, true);
        // remember it on the tablet's own list so it stays after it is bought (the Shopping app drops the standard names)
        QJsonObject own = QJsonDocument::fromJson(m_sys->readData("shopping_items").toUtf8()).object();
        QJsonArray extra = own.value("extra").toArray(); bool have = false;
        for (const QJsonValue &v : extra) if (v.toString().compare(add, Qt::CaseInsensitive) == 0) have = true;
        if (!have && extra.size() < 300) { extra << add; own.insert("extra", extra); m_sys->writeData("shopping_items", QString::fromUtf8(QJsonDocument(own).toJson(QJsonDocument::Compact))); }
    }
    else if (!rem.isEmpty()) need.remove(rem);
    else { json(s, 400, QJsonObject{{"error", "Nothing to add."}}); return; }
    if (need.size() > 300) { json(s, 400, QJsonObject{{"error", "The list is full."}}); return; }
    m_sys->writeData("shopping", QString::fromUtf8(QJsonDocument(need).toJson(QJsonDocument::Compact)));
    emit dataChanged("shopping");
    reply(s, 200, "application/json; charset=utf-8", shoppingJson());
}

void WebServer::feeds(QTcpSocket *s, const QHash<QString, QString> &f) {
    QString name = clean(f.value("name"), 60).replace('|', ' ').replace('\n', ' ').simplified();
    const QString url = f.value("url").trimmed();
    const QUrl u(url, QUrl::StrictMode);
    if (!u.isValid() || (u.scheme() != "http" && u.scheme() != "https") || u.host().isEmpty() || url.size() > 500 ||
        url.contains('|') || url.contains(QRegularExpression("[\\s\\x00-\\x1f]"))) {
        json(s, 400, QJsonObject{{"error", "That is not a web address (http:// or https://)."}}); return;
    }
    if (name.isEmpty()) name = u.host();
    QString cur = m_sys->readConfigFile("feeds.conf");
    for (const QString &l : cur.split('\n'))
        if (l.section('|', 1, 1).trimmed() == url) { json(s, 200, QJsonObject{{"ok", true}, {"note", "Already in the list."}}); return; }
    if (!cur.isEmpty() && !cur.endsWith('\n')) cur += '\n';
    cur += name + "|" + url + "|5\n";
    if (!m_sys->writeConfigFile("feeds.conf", cur)) { json(s, 500, QJsonObject{{"error", "Could not save."}}); return; }
    emit dataChanged("feeds");
    json(s, 200, QJsonObject{{"ok", true}, {"note", "Added. Shows up at the next news refresh."}});
}

void WebServer::note(QTcpSocket *s, const QHash<QString, QString> &f) {
    const QString text = clean(f.value("text"), 20000);
    if (text.isEmpty()) { json(s, 400, QJsonObject{{"error", "Nothing to add."}}); return; }
    const QString key = QDate::currentDate().toString("yyyy-MM-dd");   // Journal's date key
    QJsonObject e = QJsonDocument::fromJson(m_sys->readData("journal").toUtf8()).object();
    const QString old = e.value(key).toString();
    e.insert(key, old.isEmpty() ? text : old + "\n\n" + text);
    m_sys->writeData("journal", QString::fromUtf8(QJsonDocument(e).toJson(QJsonDocument::Compact)));
    emit dataChanged("journal");
    json(s, 200, QJsonObject{{"ok", true}, {"note", "Added to today's Journal entry."}});
}

// The first file of a multipart/form-data body. False if there is none (or it is not multipart).
static bool multipartFile(const QString &ct, const QByteArray &body, QByteArray *fileData, QString *filename) {
    const auto bm = QRegularExpression("boundary=\"?([^\";]+)\"?").match(ct);
    if (!ct.startsWith("multipart/form-data") || !bm.hasMatch() || bm.captured(1).size() > 200) return false;
    const QByteArray delim = "--" + bm.captured(1).toLatin1();
    int p = body.indexOf(delim);
    while (p >= 0) {
        int hs = p + delim.size();
        if (body.mid(hs, 2) == "--") break;
        hs += 2;                                                   // CRLF after the boundary
        const int he = body.indexOf("\r\n\r\n", hs);
        if (he < 0) break;
        const QByteArray head = body.mid(hs, he - hs);
        const int next = body.indexOf("\r\n" + delim, he + 4);
        if (next < 0) break;
        const auto fm = QRegularExpression("filename=\"([^\"]*)\"").match(QString::fromUtf8(head));
        if (fm.hasMatch()) { *filename = fm.captured(1); *fileData = body.mid(he + 4, next - (he + 4)); return !fileData->isEmpty(); }
        p = next + 2;
    }
    return false;
}

void WebServer::upload(QTcpSocket *s, const Conn &c) {
    QByteArray fileData; QString filename;
    const bool found = multipartFile(c.headers.value("content-type"), QByteArray::fromRawData(c.buf.constData() + c.bodyStart, int(c.length)), &fileData, &filename);
    if (!found || fileData.isEmpty()) { json(s, 400, QJsonObject{{"error", "No file received."}}); return; }
    // The client's file name only gives the title and the type; no file is ever created under it.
    const QString base = filename.section('/', -1).section('\\', -1);
    const QString ext = base.section('.', -1).toLower();
    const int dot = base.lastIndexOf('.');
    QString stem = base.left(dot > 0 ? dot : base.size());
    QString title = clean(stem.replace('_', ' ').replace('-', ' '), 100).simplified();
    QString author = "Uploaded";
    QString text;
    if (ext == "txt") {
        text = webTxtText(QString::fromUtf8(fileData));
    } else if (ext == "epub") {
        QString t, a;
        text = webEpubText(fileData, &t, &a);
        if (!t.isEmpty()) title = clean(t, 120).simplified();
        if (!a.isEmpty()) author = clean(a, 80).simplified();
    } else if (ext == "pdf") {
        if (!fileData.startsWith("%PDF")) { json(s, 400, QJsonObject{{"error", "That is not a PDF."}}); return; }
        text = webPdfText(fileData);
        if (!looksLikeText(text)) { json(s, 400, QJsonObject{{"error", "No readable text in that PDF (scanned, or unusual fonts). EPUB or txt works better."}}); return; }
    } else { json(s, 400, QJsonObject{{"error", "Only .epub, .pdf and .txt files."}}); return; }
    if (text.size() < 200) { json(s, 400, QJsonObject{{"error", "Could not find any text in that file."}}); return; }
    if (title.isEmpty()) title = "Untitled";
    // the same book again (same title and author) replaces the old copy and keeps its place, instead of a duplicate
    const QJsonArray lib = QJsonDocument::fromJson(m_sys->readData("books_lib").toUtf8()).array();
    QString id; int page = 0;
    for (const QJsonValue &v : lib) {
        const QJsonObject o = v.toObject();
        if (o.value("title").toString().compare(title, Qt::CaseInsensitive) == 0 && o.value("author").toString().compare(author, Qt::CaseInsensitive) == 0) {
            id = o.value("id").toVariant().toString(); page = o.value("page").toInt(); break;
        }
    }
    const bool again = !id.isEmpty();
    if (!again) id = "u" + QString::number(QDateTime::currentMSecsSinceEpoch());
    m_sys->writeData("book_" + id, text);
    QJsonArray out; out << QJsonObject{{"id", id}, {"title", title}, {"author", author}, {"pages", int(text.size() / 1100) + 1}, {"page", page}};
    for (const QJsonValue &v : lib) if (v.toObject().value("id").toVariant().toString() != id) out << v;
    m_sys->writeData("books_lib", QString::fromUtf8(QJsonDocument(out).toJson(QJsonDocument::Compact)));
    emit dataChanged("books_lib");
    json(s, 200, QJsonObject{{"ok", true}, {"note", (again ? "Already in Books, updated: " : "Added to Books: ") + title}});
}

// ── pictures (sleep screen) ──────────────────────────────────────────────────
// <RMSHELL_HOME>/pictures holds .jpg/.jpeg/.png files. The phone page writes there, and so does Bluetooth
// (another part of the launcher), so anything with a picture extension counts, whoever wrote it.
// The tablet's Qt decodes JPEG, PNG and GIF only; the phone page turns HEIC/WebP into JPEG before sending.
static const QStringList PIC_EXT = {"jpg", "jpeg", "png"};
QString WebServer::picturesDir() {
    static const QString dir = (qEnvironmentVariableIsEmpty("RMSHELL_HOME") ? QString("/home/root/rmshell")
                                                                             : QString::fromLocal8Bit(qgetenv("RMSHELL_HOME"))) + "/pictures";
    return dir;
}
static bool isPictureName(const QString &n) {
    return !n.isEmpty() && n.size() <= 200 && !n.startsWith('.') && !n.contains('/') && !n.contains('\\') &&
           PIC_EXT.contains(QFileInfo(n).suffix().toLower());
}
void WebServer::scanPictures() {
    QStringList out;
    const QFileInfoList files = QDir(picturesDir()).entryInfoList(QDir::Files | QDir::Readable, QDir::Time);   // newest first
    for (const QFileInfo &f : files)
        if (isPictureName(f.fileName()) && f.size() > 0) out << f.fileName();
    if (m_picWatch.directories().isEmpty() && QFileInfo(picturesDir()).isDir()) m_picWatch.addPath(picturesDir());
    if (out != m_pictures) { m_pictures = out; emit picturesChanged(); }
}
QUrl WebServer::pictureUrl(const QString &name) const {
    return isPictureName(name) && m_pictures.contains(name) ? QUrl::fromLocalFile(picturesDir() + "/" + name) : QUrl();
}
bool WebServer::removePicture(const QString &name) {
    if (!isPictureName(name) || !QFile::exists(picturesDir() + "/" + name)) return false;
    const bool ok = QFile::remove(picturesDir() + "/" + name);
    scanPictures();
    return ok;
}
// A file name of our own: letters, digits, space, dot, dash and underscore; never an existing one (photo-1.jpg, -2 ...)
static QString freePictureName(const QString &clientName, const QString &ext) {
    QString stem = clientName.section('/', -1).section('\\', -1);
    const int dot = stem.lastIndexOf('.');
    if (dot > 0) stem = stem.left(dot);
    QString safe;
    for (QChar ch : stem) safe += (ch.isLetterOrNumber() && ch.unicode() < 128) || ch == '-' || ch == '_' || ch == ' ' ? ch : QChar('_');
    safe = safe.simplified().left(60);
    while (safe.startsWith('.') || safe.startsWith('-')) safe.remove(0, 1);
    if (safe.isEmpty()) safe = "picture";
    const QDir dir(WebServer::picturesDir());
    QString name = safe + "." + ext;
    for (int i = 1; dir.exists(name) || dir.exists(name.toLower()); ++i) name = safe + "-" + QString::number(i) + "." + ext;
    return name;
}
void WebServer::uploadPicture(QTcpSocket *s, const Conn &c) {
    QByteArray data; QString filename;
    if (!multipartFile(c.headers.value("content-type"), QByteArray::fromRawData(c.buf.constData() + c.bodyStart, int(c.length)), &data, &filename)) { json(s, 400, QJsonObject{{"error", "No file received."}}); return; }
    if (data.size() > MAX_PICTURE) { json(s, 413, QJsonObject{{"error", "That picture is over 25 MB."}}); return; }
    QBuffer in(&data); in.open(QIODevice::ReadOnly);
    QImageReader r(&in);
    r.setAutoTransform(true);
    const QByteArray fmt = r.format();
    QSize sz = r.size();
    if ((fmt != "jpeg" && fmt != "png" && fmt != "gif") || !sz.isValid() || sz.isEmpty()) { json(s, 400, QJsonObject{{"error", "Not a picture the tablet can show (JPEG or PNG)."}}); return; }
    const bool turned = r.transformation() & QImageIOHandler::TransformationRotate90;
    const QSize shown = turned ? sz.transposed() : sz;
    // just big enough to cover the 954 x 1696 screen, never more than 4096 on a side
    double f = qMin(1.0, qMax(954.0 / shown.width(), 1696.0 / shown.height()));
    f = qMin(f, 4096.0 / qMax(shown.width(), shown.height()));
    const bool resize = f < 0.999, rotate = r.transformation() != QImageIOHandler::TransformationNone;
    QString name; QByteArray out;
    if (!resize && !rotate && fmt != "gif" && data.size() <= 3 * 1024 * 1024) {   // already fine: keep the bytes as they are
        name = freePictureName(filename, fmt == "png" ? "png" : "jpg");
        out = data;
    } else {
        if (resize) r.setScaledSize(QSize(qMax(1, qRound(sz.width() * f)), qMax(1, qRound(sz.height() * f))));
        QImage img = r.read();
        if (img.isNull()) { json(s, 400, QJsonObject{{"error", "Could not read that picture."}}); return; }
        if (img.hasAlphaChannel()) {                                     // JPEG has no transparency: put it on white
            QImage flat(img.size(), QImage::Format_RGB32); flat.fill(Qt::white);
            QPainter(&flat).drawImage(0, 0, img);
            img = flat;
        }
        QBuffer ob(&out); ob.open(QIODevice::WriteOnly);
        QImageWriter w(&ob, "jpeg"); w.setQuality(90);
        if (!w.write(img)) { json(s, 500, QJsonObject{{"error", "Could not convert that picture."}}); return; }
        name = freePictureName(filename, "jpg");
    }
    QDir().mkpath(picturesDir());
    QSaveFile f2(picturesDir() + "/" + name);
    if (!f2.open(QIODevice::WriteOnly) || f2.write(out) != out.size() || !f2.commit()) { json(s, 500, QJsonObject{{"error", "Could not save (is the tablet full?)."}}); return; }
    scanPictures();
    json(s, 200, QJsonObject{{"ok", true}, {"name", name}, {"note", "Saved " + name}});
}
QByteArray WebServer::picturesJson() const {
    QJsonArray a;
    for (const QString &n : m_pictures) a << QJsonObject{{"name", n}, {"size", QFileInfo(picturesDir() + "/" + n).size()}};
    return QJsonDocument(QJsonObject{{"items", a}}).toJson(QJsonDocument::Compact);
}
void WebServer::servePicture(QTcpSocket *s, const QString &query) {
    QString name;
    for (const QString &kv : query.split('&'))
        if (kv.startsWith("name=")) { QByteArray v = kv.mid(5).toUtf8(); v.replace('+', ' '); name = QUrl::fromPercentEncoding(v); }
    if (!isPictureName(name) || !m_pictures.contains(name)) { reply(s, 404, "text/plain", "Not found"); return; }
    QFile f(picturesDir() + "/" + name);
    if (f.size() > 40LL * 1024 * 1024 || !f.open(QIODevice::ReadOnly)) { reply(s, 404, "text/plain", "Not found"); return; }
    reply(s, 200, QFileInfo(name).suffix().toLower() == "png" ? "image/png" : "image/jpeg", f.readAll());
}

// ── fonts (Settings › Fonts) ─────────────────────────────────────────────────
// Saved in <RMSHELL_HOME>/fonts/user under a safe name; Fonts loads it and the reply says which family it adds.
void WebServer::uploadFont(QTcpSocket *s, const Conn &c) {
    if (!m_fonts) { json(s, 503, QJsonObject{{"error", "Fonts are not available."}}); return; }
    QByteArray data; QString filename;
    if (!multipartFile(c.headers.value("content-type"), QByteArray::fromRawData(c.buf.constData() + c.bodyStart, int(c.length)), &data, &filename)) { json(s, 400, QJsonObject{{"error", "No file received."}}); return; }
    if (data.size() > MAX_FONT) { json(s, 413, QJsonObject{{"error", "That font is over 40 MB."}}); return; }
    const QString ext = Fonts::sniffExtension(data.left(4));
    if (ext.isEmpty()) {
        const bool woff = data.startsWith("wOFF") || data.startsWith("wOF2");
        json(s, 400, QJsonObject{{"error", woff ? "That's a WOFF web font: the tablet needs the .ttf or .otf version." : "Not a TrueType or OpenType font (.ttf or .otf)."}});
        return;
    }
    QString stem = filename.section('/', -1).section('\\', -1);
    if (stem.lastIndexOf('.') > 0) stem = stem.left(stem.lastIndexOf('.'));
    QString safe;
    for (QChar ch : stem) safe += (ch.isLetterOrNumber() && ch.unicode() < 128) || ch == '-' || ch == '_' ? ch : QChar('_');
    safe = safe.left(60);
    while (safe.startsWith('.') || safe.startsWith('-')) safe.remove(0, 1);
    if (safe.isEmpty()) safe = "font";
    const QDir dir(m_fonts->dir());
    QDir().mkpath(m_fonts->dir());
    QString name = safe + "." + ext;
    for (int i = 1; dir.exists(name); ++i) name = safe + "-" + QString::number(i) + "." + ext;
    QSaveFile f(dir.filePath(name));
    if (!f.open(QIODevice::WriteOnly) || f.write(data) != data.size() || !f.commit()) { json(s, 500, QJsonObject{{"error", "Could not save (is the tablet full?)."}}); return; }
    m_fonts->rescan();
    const QStringList fam = m_fonts->familiesOf(name);
    if (fam.isEmpty()) { m_fonts->remove(name); json(s, 400, QJsonObject{{"error", "The tablet could not read that font."}}); return; }
    json(s, 200, QJsonObject{{"ok", true}, {"name", name}, {"note", "Added " + fam.join(", ") + ". Pick it in Settings, Fonts on the tablet (bold weights show after the next restart)."}});
}
QByteArray WebServer::fontsJson() const {
    QJsonArray a;
    if (m_fonts) for (const QVariant &v : m_fonts->uploaded()) a << QJsonObject::fromVariantMap(v.toMap());
    return QJsonDocument(QJsonObject{{"items", a}}).toJson(QJsonDocument::Compact);
}

// ── quotes (Quotes app, home screen) ─────────────────────────────────────────
// A Kindle "My Clippings.txt" or a plain list. Parsed and merged by qml/QuoteImport.js (one parser, shared with the tablet's tests),
// into data/quotes_user.json: [{t: text, a: author, b: book}].
static QString qmlJsPath(const QString &file) {
    const QByteArray q = qgetenv("RMSHELL_QML");
    const QString dir = !q.isEmpty() ? QFileInfo(QString::fromLocal8Bit(q)).absolutePath()
                                     : (qEnvironmentVariableIsEmpty("RMSHELL_HOME") ? QString("/home/root/rmshell") : QString::fromLocal8Bit(qgetenv("RMSHELL_HOME"))) + "/qml";
    return dir + "/" + file;
}
static QString quoteJsPath() { return qmlJsPath("QuoteImport.js"); }
void WebServer::uploadQuotes(QTcpSocket *s, const Conn &c) {
    QByteArray data; QString filename;
    if (!multipartFile(c.headers.value("content-type"), QByteArray::fromRawData(c.buf.constData() + c.bodyStart, int(c.length)), &data, &filename) || data.isEmpty()) { json(s, 400, QJsonObject{{"error", "No file received."}}); return; }
    if (data.size() > MAX_QUOTES) { json(s, 413, QJsonObject{{"error", "That file is over 8 MB."}}); return; }
    QFile jf(quoteJsPath());
    if (!jf.open(QIODevice::ReadOnly)) { json(s, 500, QJsonObject{{"error", "The tablet cannot import quotes (QuoteImport.js missing)."}}); return; }
    QJSEngine e;
    QString src = QString::fromUtf8(jf.readAll());
    src.remove(QRegularExpression("^\\s*\\.pragma library[^\n]*\n"));
    if (e.evaluate(src, "QuoteImport.js").isError()) { json(s, 500, QJsonObject{{"error", "The tablet cannot import quotes."}}); return; }
    const QJSValue r = e.globalObject().property("mergeJson").call({m_sys->readData("quotes_user"), QString::fromUtf8(data)});
    const QJsonObject o = QJsonDocument::fromJson(r.toString().toUtf8()).object();
    if (r.isError() || !o.contains("list")) { json(s, 500, QJsonObject{{"error", "Could not read that file."}}); return; }
    const int added = o.value("added").toInt(), total = o.value("list").toArray().size();
    if (added > 0) {
        m_sys->writeData("quotes_user", QString::fromUtf8(QJsonDocument(o.value("list").toArray()).toJson(QJsonDocument::Compact)));
        emit dataChanged("quotes_user");
    }
    json(s, 200, QJsonObject{{"ok", true}, {"added", added}, {"total", total},
        {"note", added == 0 ? "No new quotes (all were already on the tablet, or none were found)." : QString("Added %1 quote%2 (%3 on the tablet).").arg(added).arg(added == 1 ? "" : "s").arg(total)}});
}

// ── flashcards (Flashcards app) ──────────────────────────────────────────────
// Journal backup: data/journal.json is { "yyyy-MM-dd": "text" }. GET /journal?format=txt|json downloads it; the text
// form is one "## yyyy-MM-dd" line per day followed by its text, oldest first, and can be uploaded again.
static const QRegularExpression JOURNAL_DAY("^## (\\d{4}-\\d{2}-\\d{2})\\s*$");
static QString journalText(const QJsonObject &e) {
    QStringList keys = e.keys(); keys.sort();
    QString out;
    for (const QString &k : keys) {
        const QString t = e.value(k).toString().trimmed();
        if (!t.isEmpty()) out += "## " + k + "\n" + t + "\n\n";
    }
    return out;
}
void WebServer::serveJournal(QTcpSocket *s, const QString &query) {
    const QString fmt = QUrlQuery(query).queryItemValue("format");
    const QJsonObject e = QJsonDocument::fromJson(m_sys->readData("journal").toUtf8()).object();
    const QByteArray name = "journal-" + QDate::currentDate().toString("yyyy-MM-dd").toLatin1();
    if (fmt == "txt") reply(s, 200, "text/plain; charset=utf-8", journalText(e).toUtf8(), "Content-Disposition: attachment; filename=\"" + name + ".txt\"\r\n");
    else if (fmt == "json") reply(s, 200, "application/json; charset=utf-8", QJsonDocument(e).toJson(QJsonDocument::Indented), "Content-Disposition: attachment; filename=\"" + name + ".json\"\r\n");
    else reply(s, 404, "text/plain", "Not found");
}
// POST /journal (multipart file, a .json or .txt backup from above). Nothing on the tablet is ever removed: a day that
// is missing is added; a day whose text differs keeps the tablet's text with the backup's text below it.
void WebServer::uploadJournal(QTcpSocket *s, const Conn &c) {
    QByteArray data; QString filename;
    if (!multipartFile(c.headers.value("content-type"), QByteArray::fromRawData(c.buf.constData() + c.bodyStart, int(c.length)), &data, &filename) || data.isEmpty()) { json(s, 400, QJsonObject{{"error", "No file received."}}); return; }
    if (data.size() > MAX_QUOTES) { json(s, 413, QJsonObject{{"error", "That file is over 8 MB."}}); return; }
    QJsonObject in;
    const QJsonDocument d = QJsonDocument::fromJson(data);
    if (d.isObject()) in = d.object();
    else {
        QString day, text;
        const auto flush = [&]() { if (!day.isEmpty() && !text.trimmed().isEmpty()) in.insert(day, text.trimmed()); text.clear(); };
        for (const QString &l : QString::fromUtf8(data).remove('\r').split('\n')) {
            const auto m = JOURNAL_DAY.match(l);
            if (m.hasMatch()) { flush(); day = m.captured(1); } else if (!day.isEmpty()) text += l + "\n";
        }
        flush();
    }
    static const QRegularExpression dateKey("^\\d{4}-\\d{2}-\\d{2}$");
    QJsonObject e = QJsonDocument::fromJson(m_sys->readData("journal").toUtf8()).object();
    int added = 0, merged = 0, same = 0;
    for (auto it = in.begin(); it != in.end(); ++it) {
        const QString t = clean(it.value().toString(), 200000).trimmed();
        if (!dateKey.match(it.key()).hasMatch() || t.isEmpty()) continue;
        const QString old = e.value(it.key()).toString();
        if (old.trimmed().isEmpty()) { e.insert(it.key(), t); added++; }
        else if (old.contains(t)) same++;
        else { e.insert(it.key(), old + "\n\n" + t); merged++; }
    }
    if (!added && !merged && !same) { json(s, 400, QJsonObject{{"error", "No journal days found in that file. Upload a journal .txt or .json from this page."}}); return; }
    if (added || merged) {
        m_sys->writeData("journal", QString::fromUtf8(QJsonDocument(e).toJson(QJsonDocument::Compact)));
        emit dataChanged("journal");
    }
    json(s, 200, QJsonObject{{"ok", true}, {"note", QString("Journal restored. New days: %1. Merged: %2. Already there: %3.").arg(added).arg(merged).arg(same)}});
}

// Import of Quizlet-style text or our own JSON, and export, both through qml/FlashcardsImport.js into data/flashcards.json
// (cards {k, f, b, s?, w?, x?}, sets, review progress; see the header of that file). Progress is never touched by an import.
static bool loadFlashcardsJs(QJSEngine &e) {
    QFile jf(qmlJsPath("FlashcardsImport.js"));
    if (!jf.open(QIODevice::ReadOnly)) return false;
    QString src = QString::fromUtf8(jf.readAll());
    src.remove(QRegularExpression("^\\s*\\.pragma library[^\n]*\n"));
    return !e.evaluate(src, "FlashcardsImport.js").isError();
}
// GET /flashcards?format=sets|txt|json[&set=ID]  (no set = all sets)
void WebServer::serveFlashcards(QTcpSocket *s, const QString &query) {
    QJSEngine e;
    if (!loadFlashcardsJs(e)) { json(s, 500, QJsonObject{{"error", "The tablet cannot read flashcards (FlashcardsImport.js missing)."}}); return; }
    const QUrlQuery q(query);
    const QString fmt = q.queryItemValue("format");
    const QString saved = m_sys->readData("flashcards");
    if (fmt == "sets") { reply(s, 200, "application/json; charset=utf-8", e.globalObject().property("setsJson").call({saved}).toString().toUtf8()); return; }
    if (fmt != "txt" && fmt != "json") { reply(s, 404, "text/plain", "Not found"); return; }
    const QJSValue set = q.hasQueryItem("set") ? QJSValue(q.queryItemValue("set")) : QJSValue(QStringLiteral("*"));
    const QJSValue r = e.globalObject().property(fmt == "txt" ? "exportText" : "exportJson").call({saved, set});
    if (r.isError()) { json(s, 500, QJsonObject{{"error", "Could not export the flashcards."}}); return; }
    const QString base = e.globalObject().property("fileBase").call({saved, set}).toString();
    reply(s, 200, fmt == "txt" ? "text/plain; charset=utf-8" : "application/json; charset=utf-8", r.toString().toUtf8(),
          "Content-Disposition: attachment; filename=\"" + base.toLatin1() + (fmt == "txt" ? ".txt" : ".json") + "\"\r\n");
}
// POST /flashcards?set=NAME  (multipart file). Cards without a "# set" line go into the set NAME (blank = the default set).
void WebServer::uploadFlashcards(QTcpSocket *s, const Conn &c) {
    QByteArray data; QString filename;
    if (!multipartFile(c.headers.value("content-type"), QByteArray::fromRawData(c.buf.constData() + c.bodyStart, int(c.length)), &data, &filename) || data.isEmpty()) { json(s, 400, QJsonObject{{"error", "No file received."}}); return; }
    if (data.size() > MAX_QUOTES) { json(s, 413, QJsonObject{{"error", "That file is over 8 MB."}}); return; }
    QJSEngine e;
    if (!loadFlashcardsJs(e)) { json(s, 500, QJsonObject{{"error", "The tablet cannot import flashcards (FlashcardsImport.js missing)."}}); return; }
    const QString setName = QUrlQuery(c.path.section('?', 1)).queryItemValue("set", QUrl::FullyDecoded).trimmed().left(100);
    const QJSValue r = e.globalObject().property("importJson").call({m_sys->readData("flashcards"), QString::fromUtf8(data), setName});
    const QJsonObject o = QJsonDocument::fromJson(r.toString().toUtf8()).object();
    if (r.isError() || !o.contains("data")) { json(s, 500, QJsonObject{{"error", "Could not read that file."}}); return; }
    const int added = o.value("added").toInt(), skipped = o.value("skipped").toInt(), total = o.value("total").toInt();
    if (added > 0) {
        m_sys->writeData("flashcards", QString::fromUtf8(QJsonDocument(o.value("data").toObject()).toJson(QJsonDocument::Compact)));
        emit dataChanged("flashcards");
    }
    QStringList names; for (const QJsonValue &v : o.value("sets").toArray()) names << v.toString();
    QString note = added == 0 ? "No new cards (they were already on the tablet, or none were found)."
        : QString("Added %1 card%2 to %3 (%4 cards on the tablet).").arg(added).arg(added == 1 ? "" : "s").arg(names.join(", ")).arg(total);
    if (skipped > 0 && added > 0) note += QString(" Skipped %1 duplicate or unreadable line%2.").arg(skipped).arg(skipped == 1 ? "" : "s");
    json(s, 200, QJsonObject{{"ok", true}, {"added", added}, {"skipped", skipped}, {"total", total}, {"note", note}});
}

void WebServer::handle(QTcpSocket *s, Conn &c) {
    m_lastRequest = QDateTime::currentMSecsSinceEpoch();
    const QString path = c.path.section('?', 0, 0);
    // the upload routes read the raw buffer themselves: no copy of a 50 MB body here
    const QByteArray body = (path == "/upload" || path == "/pictures" || path == "/fonts" || path == "/quotes" || path == "/flashcards" || path == "/journal") ? QByteArray() : c.buf.mid(c.bodyStart, int(c.length));
    // cross-site posts are refused. The PIN login is exempt: the PIN guards it, and browsers disagree on what they
    // send there (Chrome's "send anyway" resends with Origin: null, Chrome on iPhone sent an origin that did not
    // match the Host). Elsewhere: the browser's own Sec-Fetch-Site wins; without it, Origin's host must be ours.
    const QString origin = c.headers.value("origin");
    const QString site = c.headers.value("sec-fetch-site");
    auto hostOnly = [](QString h) { h = h.section("//", -1).section('/', 0, 0).toLower(); return h.startsWith('[') ? h.section(']', 0, 0) + "]" : h.section(':', 0, 0); };
    const bool sameSite = site.isEmpty() ? origin.isEmpty() || hostOnly(origin) == hostOnly(c.headers.value("host"))
                                         : site == "same-origin" || site == "none";
    if (c.method == "POST" && path != "/login" && !sameSite) {
        fprintf(stderr, "[web] refused POST %s: origin '%s' host '%s' sec-fetch-site '%s'\n", qPrintable(path), qPrintable(origin),
                qPrintable(c.headers.value("host")), qPrintable(site));
        reply(s, 403, "text/plain", "Forbidden: this page has to be opened from the tablet's own address"); return;
    }

    if (path == "/login") {
        if (c.method != "POST") { reply(s, 303, "text/plain", "", "Location: /\r\n"); return; }   // a reload or back: the PIN page
        if (m_lastRequest < m_lockUntil) { reply(s, 429, "text/html; charset=utf-8", QByteArray(WEB_LOGIN).replace("@ERR@", "Too many wrong PINs. Wait a bit.")); return; }
        if (sameSecret(parseForm(body).value("pin").trimmed().toLatin1(), m_pin.toLatin1())) {
            m_fails = 0;
            reply(s, 303, "text/plain", "", "Location: /\r\nSet-Cookie: sid=" + m_token.toLatin1() + "; Path=/; HttpOnly; SameSite=Lax\r\n");
        } else {
            if (++m_fails >= 5) { m_fails = 0; m_lockUntil = m_lastRequest + m_lockSecs * 1000; m_lockSecs = qMin<qint64>(m_lockSecs * 2, 3600); }
            reply(s, 403, "text/html; charset=utf-8", QByteArray(WEB_LOGIN).replace("@ERR@", "Wrong PIN."));
        }
        return;
    }
    if (!authed(c)) {
        if (c.method == "GET" && path == "/") reply(s, 200, "text/html; charset=utf-8", QByteArray(WEB_LOGIN).replace("@ERR@", ""));
        else reply(s, c.method == "GET" ? 404 : 401, "text/plain", c.method == "GET" ? "Not found" : "PIN required");
        return;
    }
    if (path == "/" && c.method == "GET") { reply(s, 200, "text/html; charset=utf-8", WEB_PAGE); return; }
    if (path == "/shopping") {
        if (c.method == "GET") reply(s, 200, "application/json; charset=utf-8", shoppingJson());
        else if (c.method == "POST") shopping(s, parseForm(body));
        else reply(s, 405, "text/plain", "Method not allowed");
        return;
    }
    if (path == "/reminders") {
        if (c.method == "GET") reply(s, 200, "application/json; charset=utf-8", remindersJson());
        else if (c.method == "POST") reminders(s, parseForm(body));
        else reply(s, 405, "text/plain", "Method not allowed");
        return;
    }
    if (path == "/pictures" && c.method == "GET") { reply(s, 200, "application/json; charset=utf-8", picturesJson()); return; }
    if (path == "/picture" && c.method == "GET") { servePicture(s, c.path.section('?', 1)); return; }
    if (path == "/flashcards" && c.method == "GET") { serveFlashcards(s, c.path.section('?', 1)); return; }
    if (path == "/journal" && c.method == "GET") { serveJournal(s, c.path.section('?', 1)); return; }
    if (path == "/fonts" && c.method == "GET") { reply(s, 200, "application/json; charset=utf-8", fontsJson()); return; }
    if (c.method != "POST") { reply(s, path == "/feeds" || path == "/note" || path == "/upload" || path == "/pictures/delete" ? 405 : 404, "text/plain", "Not found"); return; }
    if (path == "/feeds") feeds(s, parseForm(body));
    else if (path == "/note") note(s, parseForm(body));
    else if (path == "/upload") upload(s, c);
    else if (path == "/pictures") uploadPicture(s, c);
    else if (path == "/fonts") uploadFont(s, c);
    else if (path == "/quotes") uploadQuotes(s, c);
    else if (path == "/flashcards") uploadFlashcards(s, c);
    else if (path == "/journal") uploadJournal(s, c);
    else if (path == "/fonts/delete") {
        if (m_fonts && m_fonts->remove(parseForm(body).value("name"))) reply(s, 200, "application/json; charset=utf-8", fontsJson());
        else json(s, 404, QJsonObject{{"error", "No such font."}});
    }
    else if (path == "/pictures/delete") {
        if (removePicture(parseForm(body).value("name"))) reply(s, 200, "application/json; charset=utf-8", picturesJson());
        else json(s, 404, QJsonObject{{"error", "No such picture."}});
    }
    else reply(s, 404, "text/plain", "Not found");
}

// ── the pages ────────────────────────────────────────────────────────────────
const char *WEB_LOGIN = R"HTML(<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>OpenMove</title><style>
body{font-family:Georgia,serif;margin:0;padding:24px;max-width:480px;margin:auto;color:#111}
h1{font-size:28px}input,button{font:inherit;font-size:22px;padding:12px;width:100%;box-sizing:border-box;margin-top:12px}
button{background:#111;color:#fff;border:0;border-radius:8px}.e{color:#b00}
</style></head><body><h1>OpenMove</h1><p>Enter the PIN shown on the tablet (Settings, Phone page).</p>
<form method="post" action="/login"><input name="pin" inputmode="numeric" autocomplete="off" maxlength="6" placeholder="PIN" autofocus>
<button>Open</button></form><p class="e">@ERR@</p></body></html>)HTML";

const char *WEB_PAGE = R"HTML(<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>OpenMove</title><style>
body{font-family:Georgia,serif;margin:0 auto;padding:16px;max-width:560px;color:#111;background:#fafafa}
h1{font-size:28px;margin:8px 0}h2{font-size:20px;margin:0 0 8px}
section{background:#fff;border:1px solid #ccc;border-radius:10px;padding:14px;margin:14px 0}
input,textarea,button,select{font:inherit;font-size:18px;padding:10px;width:100%;box-sizing:border-box;margin-top:8px;border:1px solid #888;border-radius:8px;background:#fff}
button,a.b{background:#111;color:#fff;border:0}a.b{display:block;text-align:center;text-decoration:none;font-size:18px;padding:10px;margin-top:8px;border-radius:8px}ul{list-style:none;padding:0;margin:0}
li{display:flex;justify-content:space-between;align-items:center;border-bottom:1px solid #eee;padding:6px 0}
li button{width:auto;margin:0;padding:6px 12px;background:#eee;color:#111}.m{color:#555;min-height:1.2em;margin:6px 0 0}
#pl li{gap:10px}#pl img{width:64px;height:96px;object-fit:cover;border:1px solid #ccc;border-radius:4px;flex:none}
#pl span{flex:1;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
</style></head><body><h1>OpenMove</h1>
<section><h2>Shopping list</h2><ul id="sl"></ul>
<p class="m" id="sk"></p>
<input id="si" placeholder="Add an item" maxlength="60"><button id="sb">Add</button><p class="m" id="sm"></p></section>
<section><h2>Reminders</h2><ul id="rl"></ul>
<input id="ri" placeholder="Remind me to..." maxlength="80"><input id="rd" type="date"><input id="rt" type="time"><button id="rb">Add reminder</button><p class="m" id="rm"></p></section>
<section><h2>News feed</h2><input id="fn" placeholder="Name" maxlength="60"><input id="fu" placeholder="https://example.com/feed.xml" inputmode="url">
<button id="fb">Add feed</button><p class="m" id="fm"></p></section>
<section><h2>Note</h2><textarea id="nt" rows="4" placeholder="Added to today's Journal entry"></textarea>
<button id="nb">Add note</button><p class="m" id="nm"></p></section>
<section><h2>Journal backup</h2><p class="m">Download your whole Journal: as text to read or keep, or as a JSON backup. To restore, upload either file. Days that are missing come back; a day that is different keeps the tablet's text and adds the backup's below it, so nothing is lost.</p>
<a class="b" href="/journal?format=txt" download>Download .txt</a><a class="b" href="/journal?format=json" download>Download .json</a>
<input id="jf" type="file" accept=".txt,.json,text/plain,application/json"><button id="jb">Restore journal (max 8 MB)</button><p class="m" id="jm"></p></section>
<section><h2>Book</h2><input id="bf" type="file" accept=".epub,.pdf,.txt" multiple><button id="bb">Upload books (epub, pdf, txt, max 50 MB each)</button><p class="m" id="bm"></p></section>
<section><h2>Pictures</h2><p class="m">For the sleep screen (Settings, Home screen, Sleep on the tablet).</p>
<input id="pf" type="file" accept="image/*" multiple><button id="pb">Upload pictures (max 25 MB each)</button><p class="m" id="pm"></p>
<ul id="pl"></ul></section>
<section><h2>Fonts</h2><p class="m">Your own .ttf or .otf fonts. Pick them on the tablet in Settings, Fonts.</p>
<input id="ff" type="file" accept=".ttf,.otf,.ttc" multiple><button id="fob">Upload fonts (max 40 MB each)</button><p class="m" id="fom"></p>
<ul id="fol"></ul></section>
<section><h2>Quotes</h2><p class="m">Your own quotes for the Quotes app and the home screen. Upload a Kindle "My Clippings.txt", or a .txt with quotes separated by a blank line and an optional last line like "&mdash; Author, Book". Quotes already on the tablet are skipped.</p>
<input id="qf" type="file" accept=".txt,text/plain"><button id="qb">Upload quotes (max 8 MB)</button><p class="m" id="qm"></p></section>
<section><h2>Flashcards</h2><p class="m">Back up your flashcards or move them to another tablet. Download one set or all of them as text (a term, a tab, the definition per line, like a Quizlet export) or as JSON. To import, upload a Quizlet export (tab or comma separated), a .txt in the format below, or a JSON backup. Cards that are already in the set are skipped.</p>
<select id="cs"></select><a id="ct" class="b" href="/flashcards?format=txt" download>Download .txt</a><a id="cj" class="b" href="/flashcards?format=json" download>Download .json</a>
<p class="m">Import into set: <input id="cn" placeholder="Set name (empty = My cards)" maxlength="100"></p>
<input id="cf" type="file" accept=".txt,.csv,.tsv,.json,text/plain"><button id="cb">Upload flashcards (max 8 MB)</button><p class="m" id="cm"></p>
<p class="m">Multiple choice questions: a line "? Question", then "* the right answer", "- a wrong answer" (1 to 5 of them) and optionally "! explanation". A line "# Set name" starts a new set. Separate cards with a blank line.</p></section>
<script>
function $(i){return document.getElementById(i)}
function enc(o){return Object.keys(o).map(function(k){return encodeURIComponent(k)+"="+encodeURIComponent(o[k])}).join("&")}
function post(url,o,cb){var x=new XMLHttpRequest();x.open("POST",url);x.setRequestHeader("Content-Type","application/x-www-form-urlencoded");
x.onload=function(){var j={};try{j=JSON.parse(x.responseText)}catch(e){}cb(x.status,j)};x.onerror=function(){cb(0,{error:"No connection"})};x.send(enc(o))}
function list(j){var k=$("sk");k.textContent="";(j.known||[]).forEach(function(n){var b=document.createElement("button");b.textContent="+ "+n;b.style.cssText="width:auto;margin:3px 6px 3px 0;padding:6px 12px;background:#eee;color:#111";b.onclick=function(){post("/shopping",{add:n},function(c,r){list(r)})};k.appendChild(b)});
var u=$("sl");u.textContent="";(j.items||[]).forEach(function(n){var l=document.createElement("li"),s=document.createElement("span"),b=document.createElement("button");
s.textContent=n;b.textContent="Remove";b.onclick=function(){post("/shopping",{remove:n},function(c,r){list(r)})};l.appendChild(s);l.appendChild(b);u.appendChild(l)})}
function load(){var x=new XMLHttpRequest();x.open("GET","/shopping");x.onload=function(){if(x.status==200)list(JSON.parse(x.responseText));else location.reload()};x.send();
var y=new XMLHttpRequest();y.open("GET","/reminders");y.onload=function(){if(y.status==200)rlist(JSON.parse(y.responseText))};y.send()}
function rlist(j){var u=$("rl");u.textContent="";(j.items||[]).forEach(function(r){var l=document.createElement("li"),s=document.createElement("span"),b=document.createElement("button"),w="";
if(r.due>0){var d=new Date(r.due);w=" ("+d.toLocaleDateString()+(r.time?" "+d.toLocaleTimeString([],{hour:"2-digit",minute:"2-digit"}):"")+")"}
s.textContent=(r.done?"\u2713 ":"")+r.text+w;b.textContent="Remove";b.onclick=function(){post("/reminders",{remove:r.id},function(c,q){rlist(q)})};l.appendChild(s);l.appendChild(b);u.appendChild(l)})}
$("rb").onclick=function(){post("/reminders",{add:$("ri").value,date:$("rd").value,time:$("rt").value},function(c,j){if(c==200){rlist(j);$("ri").value="";$("rd").value="";$("rt").value="";$("rm").textContent=""}else say("rm",c,j)})};
function say(id,c,j){$(id).textContent=j.error||j.note||(c==200?"Done.":"Failed.")}
$("sb").onclick=function(){var v=$("si").value;post("/shopping",{add:v},function(c,j){if(c==200){list(j);$("si").value="";$("sm").textContent=""}else say("sm",c,j)})};
$("fb").onclick=function(){post("/feeds",{name:$("fn").value,url:$("fu").value},function(c,j){say("fm",c,j);if(c==200){$("fn").value="";$("fu").value=""}})};
$("nb").onclick=function(){post("/note",{text:$("nt").value},function(c,j){say("nm",c,j);if(c==200)$("nt").value=""})};
// Books: one request per file, one after another, so a whole library can be picked at once.
function bup(fs,i,done,msgs){if(i>=fs.length){$("bm").textContent=(fs.length>1?done+" of "+fs.length+" added to Books. ":"")+msgs.join(" ");$("bf").value="";return}
var f=fs[i],pre=(fs.length>1?(i+1)+"/"+fs.length+": ":"");
if(f.size>50*1024*1024){bup(fs,i+1,done,msgs.concat([f.name+" is over 50 MB."]));return}
var d=new FormData();d.append("file",f);var x=new XMLHttpRequest();x.open("POST","/upload");
x.upload.onprogress=function(e){if(e.lengthComputable)$("bm").textContent=pre+"Uploading "+Math.round(e.loaded/e.total*100)+"%"};
x.onload=function(){var j={};try{j=JSON.parse(x.responseText)}catch(e){}if(x.status==200)bup(fs,i+1,done+1,fs.length==1&&j.note?[j.note]:msgs);else bup(fs,i+1,done,msgs.concat([f.name+": "+(j.error||"failed")]))};
x.onerror=function(){$("bm").textContent=pre+"Upload failed."};x.send(d)}
$("bb").onclick=function(){var fs=$("bf").files;if(!fs.length){$("bm").textContent="Pick a file first.";return}bup(fs,0,0,[])};
// Pictures: one request per file. Anything the tablet can't decode (HEIC, WebP) or that is big is turned into a
// JPEG here first, at most 1696 px tall, so uploads are quick; the tablet checks and shrinks again anyway.
function plist(j){var u=$("pl");u.textContent="";(j.items||[]).forEach(function(p){var l=document.createElement("li"),i=document.createElement("img"),s=document.createElement("span"),b=document.createElement("button");
i.src="/picture?name="+encodeURIComponent(p.name);i.loading="lazy";i.alt="";s.textContent=p.name;b.textContent="Delete";
b.onclick=function(){if(confirm("Delete "+p.name+"?"))post("/pictures/delete",{name:p.name},function(c,r){if(c==200)plist(r);else say("pm",c,r)})};
l.appendChild(i);l.appendChild(s);l.appendChild(b);u.appendChild(l)});if(!(j.items||[]).length)u.innerHTML="<li><span>No pictures yet.</span></li>"}
function pload(){var x=new XMLHttpRequest();x.open("GET","/pictures");x.onload=function(){if(x.status==200)plist(JSON.parse(x.responseText))};x.send()}
function shrink(f,cb){var ok=/^image\/(jpeg|png)$/.test(f.type);if(ok&&f.size<3*1024*1024||!window.createImageBitmap){cb(f);return}
createImageBitmap(f).then(function(b){var k=Math.min(1,Math.max(954/b.width,1696/b.height)),c=document.createElement("canvas");c.width=Math.round(b.width*k);c.height=Math.round(b.height*k);
var g=c.getContext("2d");g.fillStyle="#fff";g.fillRect(0,0,c.width,c.height);g.drawImage(b,0,0,c.width,c.height);c.toBlob(function(o){cb(o||f)},"image/jpeg",0.9)},function(){cb(f)})}
function pup(fs,i,done){if(i>=fs.length){$("pm").textContent=done+" of "+fs.length+" saved.";pload();$("pf").value="";return}
var f=fs[i],pre=(fs.length>1?(i+1)+"/"+fs.length+": ":"");$("pm").textContent=pre+"Preparing "+f.name;
shrink(f,function(b){if(b.size>25*1024*1024){$("pm").textContent=pre+f.name+" is over 25 MB.";setTimeout(function(){pup(fs,i+1,done)},1200);return}
var n=b===f?f.name:f.name.replace(/\.[^.]*$/,"")+".jpg",d=new FormData();d.append("file",b,n);
var x=new XMLHttpRequest();x.open("POST","/pictures");x.upload.onprogress=function(e){if(e.lengthComputable)$("pm").textContent=pre+"Uploading "+Math.round(e.loaded/e.total*100)+"%"};
x.onload=function(){var j={};try{j=JSON.parse(x.responseText)}catch(e){}if(x.status==200){pup(fs,i+1,done+1)}else{$("pm").textContent=pre+f.name+": "+(j.error||"failed");setTimeout(function(){pup(fs,i+1,done)},1500)}};
x.onerror=function(){$("pm").textContent="Upload failed.";pload()};x.send(d)})}
$("pb").onclick=function(){var fs=$("pf").files;if(!fs.length){$("pm").textContent="Pick pictures first.";return}pup(fs,0,0)};
function flist(j){var u=$("fol");u.textContent="";(j.items||[]).forEach(function(p){var l=document.createElement("li"),s=document.createElement("span"),b=document.createElement("button");
s.textContent=(p.family||"(unreadable)")+" \u00b7 "+p.file;b.textContent="Delete";
b.onclick=function(){if(confirm("Delete "+p.file+"?"))post("/fonts/delete",{name:p.file},function(c,r){if(c==200)flist(r);else say("fom",c,r)})};
l.appendChild(s);l.appendChild(b);u.appendChild(l)});if(!(j.items||[]).length)u.innerHTML="<li><span>No fonts yet.</span></li>"}
function fload(){var x=new XMLHttpRequest();x.open("GET","/fonts");x.onload=function(){if(x.status==200)flist(JSON.parse(x.responseText))};x.send()}
function fup(fs,i,msgs){if(i>=fs.length){$("fom").textContent=msgs.join(" ");fload();$("ff").value="";return}
var f=fs[i];if(f.size>40*1024*1024){fup(fs,i+1,msgs.concat([f.name+" is over 40 MB."]));return}
var d=new FormData();d.append("file",f,f.name);var x=new XMLHttpRequest();x.open("POST","/fonts");
x.upload.onprogress=function(e){if(e.lengthComputable)$("fom").textContent=f.name+": "+Math.round(e.loaded/e.total*100)+"%"};
x.onload=function(){var j={};try{j=JSON.parse(x.responseText)}catch(e){}fup(fs,i+1,msgs.concat([x.status==200?j.note:f.name+": "+(j.error||"failed")]))};
x.onerror=function(){$("fom").textContent="Upload failed.";fload()};x.send(d)}
$("fob").onclick=function(){var fs=$("ff").files;if(!fs.length){$("fom").textContent="Pick fonts first.";return}fup(fs,0,[])};
$("qb").onclick=function(){var f=$("qf").files[0];if(!f){$("qm").textContent="Pick a file first.";return}
if(f.size>8*1024*1024){$("qm").textContent="That file is over 8 MB.";return}
var d=new FormData();d.append("file",f,f.name);var x=new XMLHttpRequest();x.open("POST","/quotes");
x.onload=function(){var j={};try{j=JSON.parse(x.responseText)}catch(e){}say("qm",x.status,j);if(x.status==200)$("qf").value=""};
x.onerror=function(){$("qm").textContent="Upload failed."};x.send(d)};
function cload(){var x=new XMLHttpRequest();x.open("GET","/flashcards?format=sets");x.onload=function(){if(x.status!=200)return;var l=JSON.parse(x.responseText),s=$("cs");s.textContent="";
var a=document.createElement("option");a.value="*";a.textContent="All sets";s.appendChild(a);l.forEach(function(t){var o=document.createElement("option");o.value=t.id;o.textContent=t.name+" ("+t.n+")";s.appendChild(o)});cset()};x.send()}
function cset(){var v=$("cs").value,q=v=="*"?"":"&set="+encodeURIComponent(v);$("ct").href="/flashcards?format=txt"+q;$("cj").href="/flashcards?format=json"+q}
$("cs").onchange=cset;
$("cb").onclick=function(){var f=$("cf").files[0];if(!f){$("cm").textContent="Pick a file first.";return}
if(f.size>8*1024*1024){$("cm").textContent="That file is over 8 MB.";return}
var d=new FormData();d.append("file",f,f.name);var x=new XMLHttpRequest();x.open("POST","/flashcards?set="+encodeURIComponent($("cn").value));
x.onload=function(){var j={};try{j=JSON.parse(x.responseText)}catch(e){}say("cm",x.status,j);if(x.status==200){$("cf").value="";cload()}};
x.onerror=function(){$("cm").textContent="Upload failed."};x.send(d)};
$("jb").onclick=function(){var f=$("jf").files[0];if(!f){$("jm").textContent="Pick a file first.";return}
if(f.size>8*1024*1024){$("jm").textContent="That file is over 8 MB.";return}
var d=new FormData();d.append("file",f,f.name);var x=new XMLHttpRequest();x.open("POST","/journal");
x.onload=function(){var j={};try{j=JSON.parse(x.responseText)}catch(e){}say("jm",x.status,j);if(x.status==200)$("jf").value=""};
x.onerror=function(){$("jm").textContent="Upload failed."};x.send(d)};
load();pload();fload();cload();
</script></body></html>)HTML";
