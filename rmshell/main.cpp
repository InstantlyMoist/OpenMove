#include <algorithm>
#include <ctime>
#include <cstdlib>
// rmshell — a small launcher for reMarkable OS (Paper Pro Move).
//
// Runs on the stock e-ink engine through the vendor epaper QPA/scenegraph (the
// same stack xochitl uses), so QML renders with the proper waveforms and touch
// works out of the box. Starting "Notebooks" hands the screen to xochitl
// (rmshell.service and xochitl.service conflict); a three-finger hold, watched
// by rmreturn, brings the launcher back.
#include "sys.h"
#include "live.h"
#include "browser.h"
#include "cdp.h"
#include "browserparse.h"
#include "ink.h"
#include "pen.h"
#include "doom.h"
#include "gb.h"
#include "emuview.h"
#include "docpaths.h"
#include "mapview.h"
#include "proc.h"
#include "lan.h"
#include "tabletfiles.h"
#include "llm.h"
#include "engine.h"
#include "web.h"
#include "fonts.h"
#include "i18n.h"
#include "epfb.h"
#include "fastrefresh.h"
#include <QtQml>
#include <QGuiApplication>
#include <QQuickView>
#include <QQuickItem>
#include <functional>
#include <QQmlContext>
#include <QQmlEngine>
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QSaveFile>
#include <QUrl>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QCryptographicHash>
#include <QVersionNumber>
#include <QNetworkRequest>
#include <memory>
#include <QTimer>
#include <QStorageInfo>
#include <QNetworkInterface>
#include <QNetworkProxy>
#include <QSysInfo>
#include <QDateTime>
#include <QImage>
#include <QFontDatabase>
#include <QTimeZone>
#include <QRegularExpression>
#include <QMouseEvent>
#include <csignal>
#include <cstdio>
#include <fcntl.h>
#include <unistd.h>
#include <linux/input.h>
#include "bt.h"
#include "keys.h"
#include "player.h"
#include <sys/ioctl.h>

#ifndef OPENMOVE_VERSION
#define OPENMOVE_VERSION "dev"
#endif
// RMSHELL_HOME / RMNEWS_HOME point the launcher at another data folder (testing); the defaults are the real ones
static const char *HOME = qEnvironmentVariableIsEmpty("RMSHELL_HOME") ? "/home/root/rmshell" : strdup(qgetenv("RMSHELL_HOME").constData());
static const QString NEWS_HOME = qEnvironmentVariableIsEmpty("RMNEWS_HOME") ? QString("/home/root/rmnews") : QString::fromLocal8Bit(qgetenv("RMNEWS_HOME"));
#define NEWS_JSON (NEWS_HOME + "/headlines.json")

static QByteArray readAll(const QString &p) {
    QFile f(p);
    return f.open(QIODevice::ReadOnly) ? f.readAll().trimmed() : QByteArray();
}
static bool writeStr(const QString &p, const QByteArray &v) {
    QFile f(p);
    return f.open(QIODevice::WriteOnly) && f.write(v) == v.size();
}

Sys::Sys(QObject *parent) : QObject(parent) {
    // front light: first backlight device
    for (const QString &d : QDir("/sys/class/backlight").entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        m_lightDir = "/sys/class/backlight/" + d;
        m_lightMax = readAll(m_lightDir + "/max_brightness").toInt();
        break;
    }
    refresh();
    {   // last known Marker level, then poll the pen holder every 5 s (a sysfs read; nothing talks to the NFC chip)
        const QJsonObject o = QJsonDocument::fromJson(readAll(QString(HOME) + "/data/marker.json")).object();
        m_marker = o.value("pct").toInt(-1);
        m_markerWhen = QDateTime::fromString(o.value("when").toString(), Qt::ISODate);
        readMarker();
        m_markerTimer = new QTimer(this); m_markerTimer->setInterval(5000);       // slows to 60 s while the pen is away and nothing changes
        connect(m_markerTimer, &QTimer::timeout, this, &Sys::readMarker); m_markerTimer->start();
    }
    watchPowerKey();
    applyWakeSources();
    applyTelemetry();
}

int Sys::light() const {
    if (m_lightMax <= 0) return -1;
    if (readAll(m_lightDir + "/bl_power").toInt() != 0) return 0;      // powered down
    return qRound(readAll(m_lightDir + "/brightness").toInt() * 100.0 / m_lightMax);
}

void Sys::setLight(int pct) {
    if (m_lightMax <= 0) return;
    pct = qBound(0, pct, 100);
    // the frontlight stays dark while bl_power is 4 (powerdown), whatever the brightness
    if (pct > 0) writeStr(m_lightDir + "/bl_power", "0");
    writeStr(m_lightDir + "/brightness", QByteArray::number(qMax(pct > 0 ? 1 : 0, qRound(pct * m_lightMax / 100.0))));
    if (pct == 0) writeStr(m_lightDir + "/bl_power", "4");
    emit lightChanged();
}

void Sys::readMarker() {
    const QString p = "/sys/class/power_supply/nfc-marker-battery";
    const bool docked = readAll(p + "/present").trimmed() == "1" || readAll(p + "/online").trimmed() == "1";
    int pct = m_marker; bool chg = false;
    auto seen = [&](int v) {             // a fresh reading: remember it with the time
        pct = v; m_markerWhen = QDateTime::currentDateTime();
        if (pct == m_marker) return;
        QDir().mkpath(QString(HOME) + "/data");
        QSaveFile f(QString(HOME) + "/data/marker.json");
        if (f.open(QIODevice::WriteOnly)) {
            f.write(QJsonDocument(QJsonObject{{"pct", pct}, {"when", m_markerWhen.toString(Qt::ISODate)}}).toJson(QJsonDocument::Compact));
            f.commit();
        }
    };
    if (docked) {
        const int c = readAll(p + "/capacity").trimmed().toInt();
        const QByteArray st = readAll(p + "/status").trimmed();
        chg = st == "Charging";
        // the holder's capacity can lag behind while the pen tops up (80 shown, full on the stock screen):
        // its own "Full" status is the truth
        if (c > 0 || st == "Full") seen(st == "Full" ? 100 : c);
    } else {                             // off the holder: the pen controller reports the level while the pen is in use
        const QString e = "/sys/class/power_supply/elants-marker-battery";
        const int c = readAll(e + "/capacity").trimmed().toInt();
        if (readAll(e + "/present").trimmed() == "1" && c > 0 && c <= 100) seen(c);
    }
    const bool same = docked == m_markerDocked && pct == m_marker && chg == m_markerCharging;
    if (!same) m_markerFastUntil = QDateTime::currentSecsSinceEpoch() + 30;
    if (m_markerTimer) m_markerTimer->setInterval(docked || QDateTime::currentSecsSinceEpoch() < m_markerFastUntil ? 5000 : 60000);
    if (same) return;
    m_markerDocked = docked; m_marker = pct; m_markerCharging = chg;
    emit markerChanged();
}

QString Sys::markerSeen() const {
    if (!m_markerWhen.isValid()) return QString();
    return m_markerWhen.date() == QDate::currentDate() ? m_markerWhen.toString("HH:mm") : m_markerWhen.toString("d MMM");
}

// battery level and charger state from sysfs. RMSHELL_FAKE_BATTERY=<percent>[,charging] (or a file holding that) stands in
// for the hardware in the VM and in screenshots.
void Sys::readBattery() {
    m_battery = -1; m_charging = false;
    QByteArray fake = qgetenv("RMSHELL_FAKE_BATTERY");
    if (fake.startsWith('/')) fake = readAll(QString::fromLocal8Bit(fake));
    if (!fake.isEmpty()) {
        const QList<QByteArray> parts = fake.trimmed().split(',');
        m_battery = parts.value(0).toInt();
        m_charging = parts.value(1) == "charging";
        return;
    }
    // battery: first power_supply of type Battery
    for (const QString &d : QDir("/sys/class/power_supply").entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        const QString p = "/sys/class/power_supply/" + d;
        if (readAll(p + "/type") != "Battery" || d.startsWith("nfc-marker")) continue;   // the Marker's own battery is read separately
        bool ok = false; const int c = readAll(p + "/capacity").trimmed().toInt(&ok);
        m_battery = ok ? c : -1;         // an unreadable gauge is unknown, not empty (0 would trigger the low-battery sleep)
        const QByteArray st = readAll(p + "/status");
        m_charging = st == "Charging" || st == "Full";
        break;
    }
    // plugged in: a full battery reports "Not charging" (or "Discharging") while the charger is still connected,
    // so also ask the charger itself (type USB or Mains, online = 1)
    for (const QString &d : QDir("/sys/class/power_supply").entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        const QString p = "/sys/class/power_supply/" + d;
        const QByteArray t = readAll(p + "/type");
        if ((t == "USB" || t == "Mains") && readAll(p + "/online") == "1") { m_charging = true; break; }
    }
}

// cheap battery-only check (no network or headline work): the low-battery warning uses it where refresh() doesn't run
void Sys::pollBattery() {
    const int b = m_battery; const bool c = m_charging;
    readBattery();
    if (b != m_battery || c != m_charging) emit statusChanged();
}

void Sys::refresh() {
    readBattery();
    // network: wlan0 address, if any
    m_network = "Wi-Fi off";
    const QNetworkInterface wl = QNetworkInterface::interfaceFromName("wlan0");
    if (wl.isValid() && (wl.flags() & QNetworkInterface::IsUp)) {
        m_network = "Wi-Fi: no connection";
        for (const QNetworkAddressEntry &e : wl.addressEntries())
            if (e.ip().protocol() == QAbstractSocket::IPv4Protocol) { m_network = "Wi-Fi " + e.ip().toString(); break; }
    }
    // the network's name, from NetworkManager (async, ~50 ms): the connection is named after the network
    if (!m_network.startsWith("Wi-Fi ") || m_network.startsWith("Wi-Fi off") || m_network.startsWith("Wi-Fi:")) m_wifiName.clear();
    else {
        auto *p = new QProcess(this);
        connect(p, &QProcess::finished, this, [this, p]() {
            const QString n = QString::fromUtf8(p->readAllStandardOutput()).trimmed();
            p->deleteLater();
            if (n != m_wifiName) { m_wifiName = n; emit statusChanged(); }
        });
        connect(p, &QProcess::errorOccurred, p, &QObject::deleteLater);
        p->start("nmcli", {"-t", "-g", "GENERAL.CONNECTION", "device", "show", "wlan0"});
    }
    emit statusChanged();
    emit lightChanged();
    readHeadlines();
}

// ── settings: config.json (location, time zone, home panels, regional extras) ──
static QVariantMap mergeMaps(QVariantMap base, const QVariantMap &over) {
    for (auto it = over.begin(); it != over.end(); ++it) {
        if (it.value().typeId() == QMetaType::QVariantMap && base.value(it.key()).typeId() == QMetaType::QVariantMap)
            base[it.key()] = mergeMaps(base.value(it.key()).toMap(), it.value().toMap());
        else base[it.key()] = it.value();
    }
    return base;
}
QVariantMap Sys::loadConfig() {
    const QVariantMap defaults = QJsonDocument::fromJson(R"({
        "location": {"name": "", "lat": 0, "lon": 0},
        "timezone": "UTC",
        "home": {"top": "headlines", "bottom": "today"},
        "currency": "eur",
        "holidays": "none",
        "nl112": false,
        "power": {"autoSleep": 15, "coverSleep": true, "coverWake": true}
    })").object().toVariantMap();
    const QJsonDocument d = QJsonDocument::fromJson(readAll(QString(HOME) + "/config.json"));
    return mergeMaps(defaults, d.object().toVariantMap());
}
void Sys::setConfig(const QVariantMap &c) {
    m_config = mergeMaps(loadConfig(), c);
    const QString p = QString(HOME) + "/config.json";
    if (writeStr(p + ".tmp", QJsonDocument(QJsonObject::fromVariantMap(m_config)).toJson()))
        ::rename(QFile::encodeName(p + ".tmp").constData(), QFile::encodeName(p).constData());
    // time zone: env is read by the systemd units (launcher, news) at their next start
    QStringList env = QString::fromUtf8(readAll(QString(HOME) + "/env")).split('\n', Qt::SkipEmptyParts);
    env.erase(std::remove_if(env.begin(), env.end(), [](const QString &l) { return l.startsWith("TZ="); }), env.end());
    const QString tz = m_config.value("timezone").toString();
    if (!tz.isEmpty()) env << "TZ=" + tz;
    writeStr(QString(HOME) + "/env", (env.join('\n') + '\n').toUtf8());
    applyWakeSources();
    applyTelemetry();
    emit configChanged();
}

void Sys::readHeadlines() {
    QJsonDocument d = QJsonDocument::fromJson(readAll(NEWS_JSON));
    QVariantList list;
    for (const QJsonValue &v : d.object().value("items").toArray()) list << v.toObject().toVariantMap();
    QDateTime up = QDateTime::fromString(d.object().value("updated").toString(), Qt::ISODate);
    const QString upd = up.isValid() ? up.toLocalTime().toString("HH:mm") : QString();
    if (list == m_headlines && upd == m_newsUpdated) return;   // unchanged: no signal, so nothing on screen redraws
    m_headlines = list;
    m_newsUpdated = upd;
    emit headlinesChanged();
}

void Sys::openNotebooks() {
    writeStr("/etc/pm/sleep.wakesrc", "44440000.bbnsm:pwrkey\n");   // stock wake sources for xochitl
    QDir().mkpath("/run/rmshell");
    writeStr("/run/rmshell/allow-xochitl", "1");
    // xochitl.service conflicts with rmshell.service: systemd stops us first
    QProcess::startDetached("/bin/systemctl", {"--no-block", "start", "xochitl.service"});
}

// ── xochitl's library (read only): <uuid>.metadata / .content / .thumbnails/<page uuid>.png ──
static QString xochitlDir() {
    const QByteArray e = qgetenv("RMSHELL_XOCHITL");   // testing aid
    return e.isEmpty() ? QStringLiteral("/home/root/.local/share/remarkable/xochitl") : QString::fromLocal8Bit(e);
}
QVariantList Sys::recentDocuments(int n) const {
    const QString dir = xochitlDir();
    struct Doc { qint64 key; QString id, name; };
    QList<Doc> docs;
    for (const QString &f : QDir(dir).entryList({"*.metadata"}, QDir::Files)) {         // cheap pass: sort key and filters only
        const QString id = f.chopped(9);
        const QJsonObject o = QJsonDocument::fromJson(readAll(dir + "/" + f)).object();
        if (o.value("type").toString() != "DocumentType" || o.value("deleted").toBool()) continue;
        if (o.value("parent").toString() == "trash") continue;
        const qint64 opened = o.value("lastOpened").toString().toLongLong();
        const qint64 modified = o.value("lastModified").toString().toLongLong();
        docs.append({opened ? opened : modified, id, o.value("visibleName").toString()});
    }
    std::sort(docs.begin(), docs.end(), [](const Doc &a, const Doc &b) { return a.key > b.key; });
    QVariantList out;
    for (const Doc &d : docs) {                                                       // .content and thumbnail: only for the ones shown
        if (out.size() >= n) break;
        const QString &id = d.id;
        const QJsonObject c = QJsonDocument::fromJson(readAll(dir + "/" + id + ".content")).object();
        QString first;                                      // first page id, for the thumbnail
        const QJsonArray cp = c.value("cPages").toObject().value("pages").toArray();
        const QJsonArray op = c.value("pages").toArray();
        if (!cp.isEmpty()) first = cp.first().toObject().value("id").toString();
        else if (!op.isEmpty()) first = op.first().toString();
        int pages = c.value("pageCount").toInt();
        if (!pages) pages = cp.isEmpty() ? op.size() : cp.size();
        QString thumb;
        if (!first.isEmpty() && QFile::exists(dir + "/" + id + ".thumbnails/" + first + ".png"))
            thumb = dir + "/" + id + ".thumbnails/" + first + ".png";
        out << QVariantMap{{"id", id}, {"name", d.name}, {"lastOpened", d.key},
                           {"pages", pages}, {"type", c.value("fileType").toString()}, {"thumb", thumb}};
    }
    return out;
}
void Sys::openDocument(const QString &id) {
    // xochitl restores LastOpen (a document id) from its config when it starts; best effort: if it
    // doesn't take, xochitl just opens as usual
    static const QRegularExpression uuid("^[0-9a-f-]{36}$");
    const QString p = "/home/root/.config/remarkable/xochitl.conf";
    if (uuid.match(id).hasMatch() && QFile::exists(p)) {
        QStringList lines = QString::fromUtf8(readAll(p)).split('\n');
        bool done = false;
        for (QString &l : lines) if (l.startsWith("LastOpen=")) { l = "LastOpen=@ByteArray(" + id + ")"; done = true; }
        if (done) {   // xochitl's own file: write a copy, then rename over it (never leave it half-written)
            QSaveFile f(p);
            if (f.open(QIODevice::WriteOnly)) { f.write(lines.join('\n').toUtf8()); f.commit(); }
        }
    }
    openNotebooks();
}

// Suspend has to wait for the e-paper PMIC (g2194): it keeps the panel powered for ~30 s after
// every refresh and refuses to suspend while that "vpdd" timer runs (-EAGAIN). The remaining time
// is in vpdd_timeout_ms. If suspend still fails, try again instead of leaving the tablet awake.
static const char *VPDD = "/sys/bus/i2c/devices/0-0048/vpdd_timeout_ms";
// The front light stays on through suspend unless we switch it off: do that first, restore on wake.
void Sys::suspend() {
    if (m_lightBeforeSleep < 0) { m_lightBeforeSleep = light(); if (m_lightBeforeSleep > 0) setLight(0); }
    fprintf(stderr, "[rmshell] sleep requested (light was %d, cover %s)\n", m_lightBeforeSleep, m_lidClosed ? "closed" : "open");
    m_sleepWanted = true; m_sleepTries = 0; ++m_sleepGen; scheduleSuspend();
}
void Sys::cancelSuspend() {
    m_sleepWanted = false; ++m_sleepGen;
    fprintf(stderr, "[rmshell] wake (restoring light %d)\n", m_lightBeforeSleep);
    if (m_lightBeforeSleep > 0) setLight(m_lightBeforeSleep);
    m_lightBeforeSleep = -1;
}
void Sys::scheduleSuspend() {
    QFile f(VPDD);
    int left = f.open(QIODevice::ReadOnly) ? QString(f.readAll()).trimmed().toInt() : 0;
    int gen = m_sleepGen;
    QTimer::singleShot(std::max(left, 0) + 2500, this, [this, gen] { if (gen == m_sleepGen) trySuspend(); });
}
static int suspendCount() {
    QFile f("/sys/power/suspend_stats/success");
    return f.open(QIODevice::ReadOnly) ? QString(f.readAll()).trimmed().toInt() : -1;
}
void Sys::trySuspend() {
    if (!m_sleepWanted) return;
    // systemctl suspend returns as soon as logind accepts the request, not when (or whether) the
    // kernel actually slept, so check the kernel's own success counter a few seconds later.
    // Timers stand still while suspended, so after a real sleep this check runs right after waking.
    int before = suspendCount(), gen = m_sleepGen;
    QProcess::startDetached("/bin/systemctl", {"suspend"});
    QTimer::singleShot(6000, this, [this, before, gen] {
        if (gen != m_sleepGen || !m_sleepWanted) return;
        if (suspendCount() > before) { m_sleepWanted = false; return; }
        if (++m_sleepTries < 30) scheduleSuspend(); else m_sleepWanted = false;
    });
}
void Sys::restartLauncher() { QProcess::startDetached("/bin/systemctl", {"--no-block", "restart", "rmshell.service"}); }
void Sys::reboot() { QProcess::startDetached("/bin/systemctl", {"reboot"}); }
void Sys::poweroff() { QProcess::startDetached("/bin/systemctl", {"poweroff"}); }
void Sys::refreshNews() { QProcess::startDetached("/bin/systemctl", {"--no-block", "start", "rmnews.service"}); }

bool Sys::cpuFast() const { return QFile::exists(QString(HOME) + "/cpu-fast"); }
void Sys::setCpuFast(bool on) {
    if (on) writeStr(QString(HOME) + "/cpu-fast", "1"); else QFile::remove(QString(HOME) + "/cpu-fast");
    for (const QString &d : QDir("/sys/devices/system/cpu/cpufreq").entryList({"policy*"}, QDir::Dirs))
        writeStr("/sys/devices/system/cpu/cpufreq/" + d + "/scaling_governor", on ? "performance" : "schedutil");
}

static QString dataPath(const QString &name) {
    QString n = name; n.remove(QRegularExpression("[^A-Za-z0-9_-]"));
    return QString(HOME) + "/data/" + n + ".json";
}
bool Sys::fileExists(const QString &u) const { return QFile::exists(u.startsWith("file:") ? QUrl(u).toLocalFile() : u); }
QString Sys::readSys(const QString &p) const {
    if (!p.startsWith("/sys/") || p.contains("..")) return {};
    QFile f(p);
    if (!f.open(QIODevice::ReadOnly)) return {};
    return QString::fromUtf8(f.read(4096)).trimmed();
}
QString Sys::readData(const QString &name) const { return QString::fromUtf8(readAll(dataPath(name))); }
double Sys::penPressure() const { return g_penPressure; }

QString Sys::wordList() const {
    static QString cached;
    if (!cached.isEmpty()) return cached;
    QByteArray b = readAll(dataPath("words"));
    if (b.trimmed().isEmpty()) {         // the bundled ENABLE list next to Main.qml
        const QString qml = qEnvironmentVariableIsEmpty("RMSHELL_QML") ? QString(HOME) + "/qml/Main.qml" : QString::fromLocal8Bit(qgetenv("RMSHELL_QML"));
        b = readAll(QFileInfo(qml).absolutePath() + "/words/enable1.txt");
    }
    cached = QString::fromUtf8(b);
    return cached;
}
void Sys::writeData(const QString &name, const QString &text) {
    QDir().mkpath(QString(HOME) + "/data");
    const QString p = dataPath(name), t = p + ".tmp";
    if (writeStr(t, text.toUtf8())) ::rename(QFile::encodeName(t).constData(), QFile::encodeName(p).constData());
}
QString Sys::timeIn(const QString &tz, const QString &fmt) const {
    return QDateTime::currentDateTime().toTimeZone(QTimeZone(tz.toUtf8())).toString(fmt);
}
int Sys::tzOffsetMinutes(const QString &tz) const {
    const QDateTime now = QDateTime::currentDateTime();
    return (QTimeZone(tz.toUtf8()).offsetFromUtc(now) - now.offsetFromUtc()) / 60;
}
int Sys::dayShift(const QString &tz) const {
    const QDateTime now = QDateTime::currentDateTime();
    return int(now.date().daysTo(now.toTimeZone(QTimeZone(tz.toUtf8())).date()));
}

bool Sys::bootToLauncher() const { return QFile::exists(QString(HOME) + "/enabled"); }
void Sys::setBootToLauncher(bool on) {
    if (on) writeStr(QString(HOME) + "/enabled", "1");
    else QFile::remove(QString(HOME) + "/enabled");
}

bool Sys::penEchoing() const { return g_penEchoing; }
void Sys::setPenEcho(qreal x, qreal y, qreal w, qreal h) { g_penEcho = QRectF(x, y, w, h); }
void Sys::releasePenEcho(qreal x, qreal y, qreal w, qreal h) { if (g_penEcho == QRectF(x, y, w, h)) g_penEcho = QRectF(); }

QVariantMap Sys::systemInfo() const {
    QVariantMap m;
    QStorageInfo home("/home");
    m["storage"] = QString("%1 GB free of %2 GB")
                       .arg(home.bytesAvailable() / 1e9, 0, 'f', 1).arg(home.bytesTotal() / 1e9, 0, 'f', 1);
    double up = readAll("/proc/uptime").split(' ').value(0).toDouble();
    m["uptime"] = QString("%1 h %2 min").arg(int(up / 3600)).arg(int(up / 60) % 60);
    // reMarkable OS version (e.g. 3.29.1.0) from os-release; /etc/version is only a build timestamp
    static const QRegularExpression img("IMG_VERSION=\"?([0-9.]+)");
    const auto mo = img.match(QString::fromUtf8(readAll("/etc/os-release")));
    m["os"] = mo.hasMatch() ? mo.captured(1) : QString::fromUtf8(readAll("/etc/version"));
    m["openmove"] = QStringLiteral(OPENMOVE_VERSION);
    m["kernel"] = QSysInfo::kernelVersion();
    int t = 0;
    for (const QString &d : QDir("/sys/class/hwmon").entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        QByteArray v = readAll("/sys/class/hwmon/" + d + "/temp1_input");
        if (!v.isEmpty()) { t = v.toInt(); break; }
    }
    m["temperature"] = t ? QString("%1 °C").arg(t / 1000.0, 0, 'f', 1) : QString("n/a");
    return m;
}

QVariantMap Sys::problemReport() const {
    auto run = [](const QString &prog, const QStringList &args) {
        QProcess p; p.start(prog, args);
        if (!p.waitForFinished(4000)) { p.kill(); p.waitForFinished(500); }
        return QString::fromUtf8(p.readAllStandardOutput());
    };
    const QVariantMap info = systemInfo();
    QString model = QString::fromUtf8(readAll("/proc/device-tree/model")).remove(QChar(0)).trimmed();
    const QString restarts = run("systemctl", {"show", "-p", "NRestarts", "--value", "rmshell"}).trimmed();
    // the launcher's log since boot: problems only (and the startup lines that say how input and drawing were set up)
    static const QRegularExpression keep("error|warn|fail|crash|segv|dumped|abort|status=|TypeError|ReferenceError|"
                                         "Cannot read|is not a function|engine image|pen pointer|qml:", QRegularExpression::CaseInsensitiveOption);
    static const QRegularExpression noise("chromium|font|Unit .* does not exist");
    QStringList lines;
    for (const QString &l : run("journalctl", {"-u", "rmshell", "-b", "--no-pager", "-o", "short-monotonic", "-n", "3000"}).split('\n'))
        if (l.contains(keep) && !l.contains(noise)) lines << l.simplified();
    // no addresses or names of networks in a report someone may post publicly
    static const QList<QPair<QRegularExpression, QString>> scrub = {
        {QRegularExpression("\\b\\d{1,3}(\\.\\d{1,3}){3}\\b"), "<ip>"},
        {QRegularExpression("\\b[0-9A-Fa-f]{2}([:-][0-9A-Fa-f]{2}){5}\\b"), "<mac>"},
        {QRegularExpression("[\\w.+-]+@[\\w-]+\\.[\\w.-]+"), "<email>"},
        {QRegularExpression("(ssid|SSID|network)[=: ]+\"?[^\" ,]+\"?"), "\\1 <name>"},
        {QRegularExpression("^\\[\\s*([0-9.]+)\\]\\s+\\S+\\s+"), "[\\1] "},       // drop the host name
    };
    for (QString &l : lines) for (const auto &s : scrub) l.replace(s.first, s.second);
    lines.removeDuplicates();
    const QString head = QString("OpenMove %1 · reMarkable OS %2 · %3\nLauncher restarts since boot: %4 · up %5 · %6\n")
        .arg(info.value("openmove").toString(), info.value("os").toString().trimmed(), model.isEmpty() ? "unknown model" : model,
             restarts.isEmpty() ? "?" : restarts, info.value("uptime").toString(), info.value("storage").toString());
    const QString ask = "What happened (what you tapped or wrote just before):\n\n";
    auto build = [&](const QStringList &ls) {
        return ask + "---\n" + head + (ls.isEmpty() ? "No warnings or errors in the log since boot.\n" : "Recent log:\n```\n" + ls.join('\n') + "\n```\n");
    };
    auto urlFor = [](const QString &body) {
        return "https://github.com/InstantlyMoist/OpenMove/issues/new?title=" + QUrl::toPercentEncoding("Problem report") +
               "&body=" + QString::fromLatin1(QUrl::toPercentEncoding(body));
    };
    // drop the oldest lines until the link fits a QR code a phone can read off e-ink
    while (!lines.isEmpty() && urlFor(build(lines)).size() > 1400) lines.removeFirst();
    for (QString &l : lines) if (l.size() > 220) l = l.left(220) + "…";
    while (!lines.isEmpty() && urlFor(build(lines)).size() > 1400) lines.removeFirst();
    const QString body = build(lines);
    return {{"text", head + (lines.isEmpty() ? "No warnings or errors in the log since boot." : lines.join('\n'))}, {"url", urlFor(body)}, {"lines", lines.size()}};
}

// ── Self-update: GitHub release -> /home/root/rmshell/update -> its self-update.sh ──────────────────
// Nothing here runs unless QML asks (Settings > Data & about).
// OM_ROOT is for testing against a fake home (see self-update.sh)
static const QString UPD_DIR = qEnvironmentVariable("OM_ROOT", "/home/root") + "/rmshell/update";

static QVersionNumber parseVersion(QString v) {
    v = v.trimmed();
    if (v.startsWith('v') || v.startsWith('V')) v.remove(0, 1);
    return QVersionNumber::fromString(v);       // "0.2.0-rc1" reads as 0.2.0; "dev" as null (= 0)
}

QString Sys::netError(QNetworkReply *r) const {
    const int code = r->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    if (code == 429 || (code == 403 && r->rawHeader("X-RateLimit-Remaining") == "0"))
        return QStringLiteral("GitHub is limiting requests from this network. Try again in an hour.");
    if (code == 404) return QStringLiteral("No release found on GitHub.");
    if (code >= 400) return QStringLiteral("GitHub answered with error %1.").arg(code);
    switch (r->error()) {
    case QNetworkReply::HostNotFoundError: case QNetworkReply::ConnectionRefusedError:
    case QNetworkReply::TimeoutError: case QNetworkReply::OperationCanceledError:
    case QNetworkReply::UnknownNetworkError: case QNetworkReply::NetworkSessionFailedError:
    case QNetworkReply::TemporaryNetworkFailureError: case QNetworkReply::ProxyConnectionRefusedError:
    case QNetworkReply::RemoteHostClosedError:
        return QStringLiteral("No internet connection. Turn Wi-Fi on, connect to a network and try again.");
    case QNetworkReply::SslHandshakeFailedError:
        return QStringLiteral("Secure connection failed. Check that the date and time are right.");
    default: return r->errorString();
    }
}

void Sys::updFail(const QString &msg) { m_updBusy = false; emit updateFailed(msg); }

void Sys::checkUpdate(const QString &testName) {
    // an update still downloading (the settings page was left and opened again): say so instead of waiting forever
    if (m_updBusy) { emit updateProgress("An update is still downloading. This can take a few minutes."); return; }
    if (!m_nam) m_nam = new QNetworkAccessManager(this);
    // the same name CI gives a branch's test build: fix/pen-older-versions -> test-fix-pen-older-versions
    QString test = testName.trimmed().toLower().replace(QRegularExpression("[^a-z0-9._-]+"), "-");
    while (test.startsWith('-')) test.remove(0, 1);
    while (test.endsWith('-')) test.chop(1);
    if (!testName.trimmed().isEmpty() && test.isEmpty()) { emit updateInfo({{"error", "Type the test build's name."}}); return; }
    const QString api = QStringLiteral("https://api.github.com/repos/InstantlyMoist/OpenMove/releases/");
    QNetworkRequest rq(QUrl(test.isEmpty() ? api + "latest" : api + "tags/test-" + test));
    rq.setRawHeader("User-Agent", "OpenMove");
    rq.setRawHeader("Accept", "application/vnd.github+json");
    rq.setTransferTimeout(20000);
    QNetworkReply *r = m_nam->get(rq);
    connect(r, &QNetworkReply::finished, this, [this, r, test] {
        r->deleteLater();
        if (!test.isEmpty() && r->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt() == 404) {
            emit updateInfo({{"error", "There is no test build called \"" + test + "\". Check the name you were given."}}); return;
        }
        if (r->error() != QNetworkReply::NoError) { emit updateInfo({{"error", netError(r)}}); return; }
        const QJsonObject o = QJsonDocument::fromJson(r->readAll()).object();
        const QString tag = o["tag_name"].toString();
        if (tag.isEmpty()) { emit updateInfo({{"error", "GitHub sent an answer OpenMove does not understand."}}); return; }
        m_updUrl.clear(); m_updSumUrl.clear();
        QString sumName;
        for (const QJsonValue &a : o["assets"].toArray()) {
            const QString n = a["name"].toString();
            // the launcher bundle is openmove-<version>-aarch64.tar.gz; the add-ons next to it
            // (openmove-chromium-..., openmove-audio-...) match the same pattern but are not installers
            if (n.startsWith("openmove-") && n.size() > 9 && n.at(9).isDigit() && n.endsWith("-aarch64.tar.gz")) { m_updUrl = a["browser_download_url"].toString(); sumName = n + ".sha256"; }
        }
        for (const QJsonValue &a : o["assets"].toArray())
            if (a["name"].toString() == sumName) m_updSumUrl = a["browser_download_url"].toString();
        const QVersionNumber latest = parseVersion(tag), cur = parseVersion(QStringLiteral(OPENMOVE_VERSION));
        QString latestS = tag.startsWith('v') ? tag.mid(1) : tag;
        if (!test.isEmpty()) {                                  // name it by its bundle: openmove-<version>-aarch64.tar.gz
            const QString n = QUrl(m_updUrl).fileName();
            if (n.startsWith("openmove-") && n.endsWith("-aarch64.tar.gz")) latestS = n.mid(9, n.size() - 9 - 15);
        }
        QVariantMap m;
        m["latest"] = latestS;
        m["current"] = QStringLiteral(OPENMOVE_VERSION);
        m["notes"] = o["body"].toString().trimmed();
        m["url"] = o["html_url"].toString();
        // a test build is always offered; on a test build (version "0.7.0-name") the stable release it came from
        // counts as newer too, so there is always a way back
        const bool onTest = QStringLiteral(OPENMOVE_VERSION).contains('-');
        m["newer"] = !test.isEmpty() || (!latest.isNull() && QVersionNumber::compare(latest, cur) > (onTest ? -1 : 0));
        m["test"] = test;
        m["onTest"] = onTest;
        m["installable"] = !m_updUrl.isEmpty() && !m_updSumUrl.isEmpty();
        m_updVersion = latestS;
        emit updateInfo(m);
    });
}

void Sys::installUpdate() {
    if (m_updBusy) return;
    if (m_updUrl.isEmpty() || m_updSumUrl.isEmpty()) { emit updateFailed("Check for updates first. This release has no bundle for the tablet."); return; }
    if (!m_nam) m_nam = new QNetworkAccessManager(this);
    m_updBusy = true;
    QDir(UPD_DIR).removeRecursively();
    QDir().mkpath(UPD_DIR);
    emit updateProgress("Fetching the checksum...");
    auto get = [this](const QString &u) {
        QNetworkRequest rq{QUrl(u)};
        rq.setRawHeader("User-Agent", "OpenMove");
        rq.setTransferTimeout(30000);
        rq.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
        return m_nam->get(rq);
    };
    QNetworkReply *sr = get(m_updSumUrl);
    connect(sr, &QNetworkReply::finished, this, [this, sr, get] {
        sr->deleteLater();
        if (sr->error() != QNetworkReply::NoError) { updFail(netError(sr)); return; }
        const QString want = QString::fromUtf8(sr->readAll()).trimmed().split(QRegularExpression("\\s+")).value(0).toLower();
        if (want.size() != 64) { updFail("The release has a broken checksum file."); return; }
        const QString file = UPD_DIR + "/release.tar.gz";
        QNetworkReply *r = get(m_updUrl);
        auto *f = new QFile(file, r);
        if (!f->open(QIODevice::WriteOnly)) { r->abort(); r->deleteLater(); updFail("Cannot write to " + UPD_DIR); return; }
        auto failed = std::make_shared<QString>();
        connect(r, &QNetworkReply::readyRead, this, [r, f] { f->write(r->readAll()); });
        connect(r, &QNetworkReply::downloadProgress, this, [this, r, failed](qint64 got, qint64 total) {
            if (total > 0 && failed->isEmpty() && QStorageInfo("/home").bytesAvailable() < total * 3) {
                *failed = "Not enough free space on the tablet to install this update.";
                r->abort();
                return;
            }
            emit updateProgress(total > 0 ? QString("Downloading %1 of %2 MB").arg(got / 1048576).arg(total / 1048576)
                                          : QString("Downloading %1 MB").arg(got / 1048576));
        });
        connect(r, &QNetworkReply::finished, this, [this, r, f, want, file, failed] {
            r->deleteLater();
            f->write(r->readAll()); f->close();
            if (!failed->isEmpty()) { updFail(*failed); return; }
            if (r->error() != QNetworkReply::NoError) { updFail(netError(r)); return; }
            emit updateProgress("Checking the download...");
            QTimer::singleShot(50, this, [this, want, file] {     // let the screen show the text first
                QFile in(file);
                QCryptographicHash h(QCryptographicHash::Sha256);
                if (!in.open(QIODevice::ReadOnly) || !h.addData(&in)) { updFail("Cannot read the downloaded file."); return; }
                if (QString::fromLatin1(h.result().toHex()) != want) {
                    updFail("The download is damaged (checksum mismatch). Nothing was installed. Try again.");
                    return;
                }
                emit updateProgress("Unpacking...");
                QDir().mkpath(UPD_DIR + "/x");
                auto *tar = new QProcess(this);
                connect(tar, &QProcess::finished, this, [this, tar](int code, QProcess::ExitStatus st) {
                    tar->deleteLater();
                    if (st != QProcess::NormalExit || code != 0) { updFail("Could not unpack the download: " + QString::fromUtf8(tar->readAllStandardError()).trimmed()); return; }
                    QString script;
                    for (const QString &d : QDir(UPD_DIR + "/x").entryList(QDir::Dirs | QDir::NoDotAndDotDot))
                        if (QFile::exists(UPD_DIR + "/x/" + d + "/rmshell/self-update.sh")) script = UPD_DIR + "/x/" + d + "/rmshell/self-update.sh";
                    if (script.isEmpty()) { updFail("This release cannot install itself. Use scripts/deploy.sh from the download."); return; }
                    QFile::remove(UPD_DIR + "/release.tar.gz");
                    emit updateProgress("Installing. The launcher restarts in a moment...");
                    QProcess p;
                    // its own transient systemd unit, outside rmshell's cgroup, so restarting the
                    // launcher (the script's last step) can't kill the install halfway
                    if (QFile::exists("/usr/bin/systemd-run")) {
                        p.setProgram("/usr/bin/systemd-run");
                        p.setArguments({"--unit=openmove-update-" + QString::number(QDateTime::currentSecsSinceEpoch()),
                                        "--collect", "/bin/sh", script});
                    } else {
                        p.setProgram("/usr/bin/setsid");
                        p.setArguments({"/bin/sh", script});
                    }
                    p.setWorkingDirectory(UPD_DIR);
                    p.setStandardOutputFile(QProcess::nullDevice());
                    p.setStandardErrorFile(QProcess::nullDevice());
                    qint64 pid = 0;
                    if (!p.startDetached(&pid)) { updFail("Could not start the installer."); return; }
                    // the installer restarts the launcher; if it never does, allow another try later
                    QTimer::singleShot(300000, this, [this] { m_updBusy = false; });
                });
                tar->start("/bin/tar", {"xzf", file, "-C", UPD_DIR + "/x"});
            });
        });
    });
}

// Power button: nobody else listens while xochitl is stopped. Watch every input
// device that reports KEY_POWER (without grabbing it) and tell QML.
static bool hasBit(int fd, int type, int bit, int max) {
    unsigned long b[(KEY_MAX + 1) / (8 * sizeof(long)) + 1] = {};
    if (ioctl(fd, EVIOCGBIT(type, sizeof b), b) < 0 || bit > max) return false;
    return b[bit / (8 * sizeof(long))] & (1UL << (bit % (8 * sizeof(long))));
}
// One reader per input device, never grabbing (xochitl / the pen code see the same events):
// the power key, the folio cover switch, and any touch/pen/key activity for auto-sleep.
void Sys::watchPowerKey() {
    m_lastInput = QDateTime::currentMSecsSinceEpoch();
    for (const QString &e : QDir("/dev/input").entryList({"event*"}, QDir::System)) {
        int fd = ::open(QFile::encodeName("/dev/input/" + e).constData(), O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (fd < 0) continue;
        const bool power = hasBit(fd, EV_KEY, KEY_POWER, KEY_MAX);
        const bool lid = hasBit(fd, EV_SW, SW_LID, SW_MAX);
        const bool pointer = hasBit(fd, 0, EV_ABS, EV_MAX);
        if (!power && !lid && !pointer) { ::close(fd); continue; }
        if (lid) {
            unsigned long sw[SW_MAX / (8 * sizeof(long)) + 1] = {};
            if (ioctl(fd, EVIOCGSW(sizeof sw), sw) >= 0) m_lidClosed = sw[0] & (1UL << SW_LID);
            fprintf(stderr, "[rmshell] cover switch on /dev/input/%s (%s)\n", qPrintable(e), m_lidClosed ? "closed" : "open");
        }
        auto *n = new QSocketNotifier(fd, QSocketNotifier::Read, this);
        connect(n, &QSocketNotifier::activated, this, [this, fd]() {
            input_event ev;
            while (::read(fd, &ev, sizeof ev) == (ssize_t)sizeof ev) {
                if (ev.type == EV_SW && ev.code == SW_LID) {
                    if (m_lidClosed != (ev.value != 0)) { m_lidClosed = ev.value != 0; fprintf(stderr, "[rmshell] cover %s\n", m_lidClosed ? "closed" : "opened"); emit lidChanged(); }
                    continue;
                }
                if (ev.type == EV_KEY || ev.type == EV_ABS) m_lastInput = QDateTime::currentMSecsSinceEpoch();
                if (ev.type == EV_KEY && ev.code == KEY_POWER && ev.value == 1) emit powerPressed();
            }
        });
        m_keyNotifiers << n;
    }
}
int Sys::idleSeconds() const { return int((QDateTime::currentMSecsSinceEpoch() - m_lastInput) / 1000); }

// Wake sources while suspended. Stock: power key only. With "coverWake", opening the folio wakes
// the tablet too (the pen magnet sits on the same sensor; the launcher goes back to sleep if the
// cover is still shut). /etc is a tmpfs overlay, so this is redone at every start.
void Sys::applyWakeSources() {
    const bool cover = m_config.value("power").toMap().value("coverWake").toBool();
    writeStr("/etc/pm/sleep.wakesrc", cover ? "44440000.bbnsm:pwrkey gpio-hall-sensors\n" : "44440000.bbnsm:pwrkey\n");
}

// reMarkable's crash reporting and metrics (Memfault). privacy.telemetry = false stops and
// runtime-masks them (until reboot; re-applied at every launcher start). Default: stock (on).
void Sys::applyTelemetry() {
    const int on = m_config.value("privacy").toMap().value("telemetry", true).toBool() ? 1 : 0;
    if (on == m_telemetryApplied) return;
    const QStringList units = {"memfaultd.service", "crashuploader.service", "battery-status-metrics.timer",
                               "memfault-project-key-monitor.path"};
    if (!on) QProcess::startDetached("/bin/systemctl", QStringList{"mask", "--runtime", "--now"} + units);
    else if (m_telemetryApplied == 0) {   // only undo what we did; never touch them on a stock start
        QProcess::startDetached("/bin/sh", {"-c", "systemctl unmask --runtime " + units.join(' ') + " && systemctl start " + units.join(' ')});
    }
    m_telemetryApplied = on;
}

static QString configFilePath(const QString &name, bool write) {
    if (name == "feeds.conf") return NEWS_HOME + "/feeds.conf";
    if (name == "p2000.conf") return QString(HOME) + "/p2000.conf";
    if (name == "ai.conf") return QString(HOME) + "/ai.conf";
    static const QRegularExpression pack("^feeds/[a-z0-9_-]+\\.conf$");
    if (!write && pack.match(name).hasMatch()) return NEWS_HOME + "/" + name;
    return QString();
}
QString Sys::readConfigFile(const QString &name) const {
    const QString p = configFilePath(name, false);
    return p.isEmpty() ? QString() : QString::fromUtf8(readAll(p));
}
bool Sys::writeConfigFile(const QString &name, const QString &text) {
    const QString p = configFilePath(name, true);
    if (p.isEmpty() || !writeStr(p + ".tmp", text.toUtf8())) return false;
    return ::rename(QFile::encodeName(p + ".tmp").constData(), QFile::encodeName(p).constData()) == 0;
}
bool Sys::restartService(const QString &name) {
    static const QRegularExpression unit("^[A-Za-z0-9@_.:-]+$");
    if (!unit.match(name).hasMatch() || name.startsWith('-')) { fprintf(stderr, "[rmshell] restartService: bad unit name '%s'\n", qPrintable(name)); return false; }
    const QString u = name.contains('.') ? name : name + ".service";
    // rmnews is a oneshot run by its timer: "start" runs it once now
    const bool ok = QProcess::startDetached("/bin/systemctl", {"--no-block", name == "rmnews" ? "start" : "restart", u});
    fprintf(stderr, "[rmshell] restartService %s: %s\n", qPrintable(u), ok ? "requested" : "systemctl failed to start");
    return ok;
}
QVariantList Sys::dataFiles() const {
    QVariantList out;
    for (const QFileInfo &f : QDir(QString(HOME) + "/data").entryInfoList({"*.json"}, QDir::Files, QDir::Name))
        out << QVariantMap{{"name", f.completeBaseName()}, {"size", f.size()}, {"modified", f.lastModified()}};
    return out;
}
bool Sys::removeData(const QString &name) {
    static const QRegularExpression ok("^[A-Za-z0-9_-]+$");
    return ok.match(name).hasMatch() && QFile::remove(QString(HOME) + "/data/" + name + ".json");
}
// Wi-Fi state is cached: nmcli takes a while and must not block the UI. The first ask waits once; later asks
// return the cache and refresh it in the background (wifiChanged tells when it differs).
bool Sys::wifiEnabled() const {
    if (m_wifi < 0) {
        QProcess p; p.start("/usr/bin/nmcli", {"radio", "wifi"}); p.waitForFinished(3000);
        m_wifi = p.readAllStandardOutput().trimmed() == "enabled" ? 1 : 0;
        return m_wifi == 1;
    }
    pollWifi();
    return m_wifi == 1;
}
void Sys::pollWifi() const {
    if (m_wifiPolling) return;
    m_wifiPolling = true;
    auto *p = new QProcess(const_cast<Sys *>(this));
    QObject::connect(p, &QProcess::finished, const_cast<Sys *>(this), [this, p]() {
        p->deleteLater();
        m_wifiPolling = false;
        const int now = p->readAllStandardOutput().trimmed() == "enabled" ? 1 : 0;
        if (now != m_wifi) { m_wifi = now; emit const_cast<Sys *>(this)->wifiChanged(); }
    });
    QObject::connect(p, &QProcess::errorOccurred, const_cast<Sys *>(this), [this, p](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart) { p->deleteLater(); m_wifiPolling = false; }
    });
    p->start("/usr/bin/nmcli", {"radio", "wifi"});
}
void Sys::setWifi(bool on) {
    m_wifi = on ? 1 : 0;                       // what the caller asked for; confirmed below
    emit wifiChanged();
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p]() {
        p->deleteLater();
        QTimer::singleShot(1500, this, [this]() { refresh(); pollWifi(); });
    });
    connect(p, &QProcess::errorOccurred, this, [this, p](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart) { p->deleteLater(); m_wifi = -1; emit wifiChanged(); }
    });
    p->start("/usr/bin/nmcli", {"radio", "wifi", on ? "on" : "off"});
}
QStringList Sys::feedPresets() const {
    QStringList out;
    for (const QString &f : QDir(NEWS_HOME + "/feeds").entryList({"*.conf"}, QDir::Files, QDir::Name)) out << f.chopped(5);
    return out;
}

// ── debugging aid: SIGUSR1 saves what the e-ink engine is showing ────────────
static int g_sigpipe[2];
static void on_usr1(int) { char c = 1; if (::write(g_sigpipe[1], &c, 1) < 0) {} }

int main(int argc, char **argv) {
    if (argc > 1 && QByteArray(argv[1]) == "--p2000") return runP2000Collector(argc, argv);
    if (argc > 2 && QByteArray(argv[1]) == "--article") return runArticleTest(argc, argv);
    if (argc > 2 && QByteArray(argv[1]) == "--browser-parse") return runBrowserParse(argc, argv);
    if (argc > 3 && QByteArray(argv[1]) == "--export-note") {       // rmshell --export-note <note dir> <out.pdf>
        qputenv("QT_QPA_PLATFORM", "offscreen");
        QGuiApplication app(argc, argv);
        QString err;
        if (!exportNotePdf(QString::fromLocal8Bit(argv[2]), QString::fromLocal8Bit(argv[3]), &err)) { fprintf(stderr, "export: %s\n", qPrintable(err)); return 1; }
        return 0;
    }
    if (argc > 3 && QByteArray(argv[1]) == "--send-note") {         // test: RMSHELL_NOTES=<dir> rmshell --send-note <id> <library dir>
        qputenv("QT_QPA_PLATFORM", "offscreen");
        QGuiApplication app(argc, argv);
        const QString e = sendNoteToLibrary(QString::fromLocal8Bit(argv[2]), QString::fromLocal8Bit(argv[3]));
        if (!e.isEmpty()) { fprintf(stderr, "send: %s\n", qPrintable(e)); return 1; }
        return 0;
    }
    // the vendor e-ink platform + scenegraph (xochitl sets these internally)
    qputenv("QML_XHR_ALLOW_FILE_READ", "1");   // apps read their bundled word lists and data with XMLHttpRequest
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM")) qputenv("QT_QPA_PLATFORM", "epaper");
    if (qEnvironmentVariableIsEmpty("QT_QUICK_BACKEND")) qputenv("QT_QUICK_BACKEND", "epaper");
    {   // time zone from config.json unless the environment already sets one
        const QString tz = Sys::loadConfig().value("timezone").toString();
        if (qEnvironmentVariableIsEmpty("TZ") && !tz.isEmpty()) { qputenv("TZ", tz.toUtf8()); tzset(); }
    }
    const QString qml = qEnvironmentVariableIsEmpty("RMSHELL_QML") ? QString(HOME) + "/qml/Main.qml"
                                                                  : QString::fromLocal8Bit(qgetenv("RMSHELL_QML"));
    const QString includedFonts = QFileInfo(qml).absolutePath() + "/fonts";   // fonts that ship with OpenMove
    {   // the included fonts and your own (fonts/user): also hand both folders to fontconfig, which knows the weights inside a
        // variable font (Lora Bold, Inter SemiBold). Fonts (fonts.cpp) loads them too, so a font uploaded while
        // running works at once; its bold weights come with the next start.
        const QString fdir = QString(HOME) + "/fonts";
        QDir().mkpath(fdir + "/user");
        if (qEnvironmentVariableIsEmpty("FONTCONFIG_FILE") && QFile::exists("/etc/fonts/fonts.conf")) {
            QFile conf(fdir + "/fonts.conf");
            const QByteArray xml = "<?xml version=\"1.0\"?>\n<!DOCTYPE fontconfig SYSTEM \"fonts.dtd\">\n<fontconfig>\n"
                                   "  <include ignore_missing=\"yes\">/etc/fonts/fonts.conf</include>\n"
                                   "  <dir>" + includedFonts.toHtmlEscaped().toUtf8() + "</dir>\n"
                                   "  <dir>" + (fdir + "/user").toHtmlEscaped().toUtf8() + "</dir>\n"
                                   "  <cachedir>" + (fdir + "/.cache").toHtmlEscaped().toUtf8() + "</cachedir>\n</fontconfig>\n";
            bool ok = conf.open(QIODevice::ReadOnly) && conf.readAll() == xml;
            conf.close();
            if (!ok) ok = conf.open(QIODevice::WriteOnly | QIODevice::Truncate) && conf.write(xml) == xml.size();
            conf.close();
            if (ok) qputenv("FONTCONFIG_FILE", QFile::encodeName(fdir + "/fonts.conf"));
        }
    }
    QGuiApplication app(argc, argv);
    // screenshot mode (RMSHELL_SHOT): the model-list fetches (Hugging Face, OpenRouter) (rate limited, slow) goes to a dead local proxy and
    // fails at once; Llm::startServer also stays off. Other fetches (weather, news) still run so the shots show real data.
    if (!qEnvironmentVariableIsEmpty("RMSHELL_SHOT")) {
        struct ShotProxy : QNetworkProxyFactory {
            QList<QNetworkProxy> queryProxy(const QNetworkProxyQuery &q) override {
                if (q.url().host().contains("huggingface") || q.url().host().contains("openrouter"))
                    return {QNetworkProxy(QNetworkProxy::HttpProxy, "127.0.0.1", 9)};
                return {QNetworkProxy(QNetworkProxy::NoProxy)};
            }
        };
        QNetworkProxyFactory::setApplicationProxyFactory(new ShotProxy);
    }
    for (const char *f : {"/usr/share/fonts/ttf/noto/NotoSans-VariableFont_wdth,wght.ttf",
                          "/usr/share/fonts/ttf/ebgaramond/EBGaramond-VariableFont_wght.ttf",
                          "/usr/share/fonts/ttf/noto/NotoSansJP-VariableFont_wght.ttf"})      // card suits
        QFontDatabase::addApplicationFont(f);
    for (const QString &f : QDir(QString(HOME) + "/fonts").entryList({"*.ttf", "*.otf"}, QDir::Files))   // extra fonts (chess pieces)
        QFontDatabase::addApplicationFont(QString(HOME) + "/fonts/" + f);

    qmlRegisterType<InkCanvas>("Rmshell", 1, 0, "InkCanvas");
    qmlRegisterType<DoomView>("Rmshell", 1, 0, "DoomView");
    qmlRegisterType<GbView>("Rmshell", 1, 0, "GbView");
    qmlRegisterType<EmuView>("Rmshell", 1, 0, "EmuView");
    qmlRegisterType<DocPaths>("Rmshell", 1, 0, "DocPaths");
    qmlRegisterType<MapView>("Rmshell", 1, 0, "MapView");
    qmlRegisterType<LineProcess>("Rmshell", 1, 0, "LineProcess");
    qmlRegisterType<FileDownload>("Rmshell", 1, 0, "FileDownload");
    qmlRegisterType<LanLink>("Rmshell", 1, 0, "LanLink");
    qmlRegisterType<TabletFiles>("Rmshell", 1, 0, "TabletFiles");
    Sys sys;
    Live live;
    Notes notes;
    Llm llm;
    Engine engine;
    WebServer web(&sys);
    Fonts fonts(HOME, includedFonts);                                // your own fonts (Settings › Fonts), after the built-in ones above
    web.setFonts(&fonts);
    I18n i18n({QFileInfo(qml).absolutePath() + "/i18n", QString(HOME) + "/i18n"});   // languages (Settings › Language)
    i18n.setLang(sys.config().value("language").toString());
    Browser browser(&sys);
    auto *cdpFrames = new CdpFrames;                  // owned by the QML engine below
    Cdp cdp(HOME, cdpFrames);
    Bt bt(HOME);                                      // before the view: QML bindings use them until the view is gone
    Keys keys;
    QObject::connect(&keys, &Keys::activity, &sys, &Sys::noteInput);   // typing on a Bluetooth keyboard keeps the tablet awake
    Player player(HOME, &bt);
    QQuickView view;
    view.engine()->addImageProvider("cdp", cdpFrames);
    view.rootContext()->setContextProperty("sys", &sys);
    view.rootContext()->setContextProperty("live", &live);
    view.rootContext()->setContextProperty("notes", &notes);
    view.rootContext()->setContextProperty("llm", &llm);
    view.rootContext()->setContextProperty("engine", &engine);
    view.rootContext()->setContextProperty("web", &web);
    view.rootContext()->setContextProperty("fonts", &fonts);
    view.rootContext()->setContextProperty("i18n", &i18n);
    view.rootContext()->setContextProperty("browser", &browser);
    view.rootContext()->setContextProperty("cdp", &cdp);
    {
        const QVariantMap in = sys.config().value("input").toMap();
        keys.setLayout(in.value("hwLayout", in.value("layout", "qwerty")).toString());
    }
    view.rootContext()->setContextProperty("bt", &bt);
    view.rootContext()->setContextProperty("keys", &keys);
    view.rootContext()->setContextProperty("player", &player);
    keys.setWindow(&view);
    // Bluetooth stays off unless the user turned it on (bt.on); never in screenshot mode
    if (qEnvironmentVariableIsEmpty("RMSHELL_SHOT") && sys.config().value("bt").toMap().value("on").toBool())
        QTimer::singleShot(4000, &bt, [&bt]() { bt.setOn(true); });
    // captive portal check: when the network state changes (Wi-Fi comes up, a new address), at most once a minute; also once at start
    if (qEnvironmentVariableIsEmpty("RMSHELL_SHOT")) {
        auto lastNet = std::make_shared<QString>();
        QObject::connect(&sys, &Sys::statusChanged, &browser, [&sys, &browser, lastNet]() {
            if (sys.network() == *lastNet) return;
            *lastNet = sys.network();
            if (sys.network().startsWith("Wi-Fi 1") || sys.network().startsWith("Wi-Fi 2") || sys.network().startsWith("Wi-Fi 3")) browser.checkPortal(false);
        });
        QTimer::singleShot(8000, &browser, [&browser]() { browser.checkPortal(false); });
    }
    // debugging: RMSHELL_PAGE=notes|editor:<id>|… opens that page first
    view.rootContext()->setContextProperty("startPage", QString::fromLocal8Bit(qgetenv("RMSHELL_PAGE")));
    // screenshots: RMSHELL_THEME=<id> shows that theme without touching config.json
    view.rootContext()->setContextProperty("envTheme", QString::fromLocal8Bit(qgetenv("RMSHELL_THEME")));
    view.setResizeMode(QQuickView::SizeRootObjectToView);
    QObject::connect(view.engine(), &QQmlEngine::quit, &app, &QGuiApplication::quit);
    view.setSource(QUrl::fromLocalFile(qml));
    if (view.status() == QQuickView::Error) {
        for (const auto &e : view.errors()) fprintf(stderr, "[rmshell] %s\n", qPrintable(e.toString()));
        return 1;                       // rmshell.service → OnFailure → xochitl
    }
    if (qEnvironmentVariableIsEmpty("RMSHELL_SHOT")) view.showFullScreen();
    else { view.resize(954, 1696); view.show(); }       // screenshot mode: exact panel size, no fullscreen
    PenPointer pen(&view);
    FastRefresh fast(&sys, &app);   // display.fastRefresh or RMSHELL_FASTREFRESH=1

    // debugging: RMSHELL_SHOT=/path.png grabs the window once (after RMSHELL_SHOT_DELAY ms, default 1500) and quits;
    // meant for QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software (see scripts/shoot-all.sh)
    // testing: RMSHELL_TAPS (with RMSHELL_SHOT) plays a script of taps on the offscreen window, then grabs RMSHELL_SHOT
    // and quits. Steps, separated by ';': "x,y" tap (window pixels), "drag x1,y1,x2,y2", "wait ms",
    // "shot /path.png", "monkey n [seed]" (n random taps, away from the back button), "page name" (root.go).
    // Each step runs RMSHELL_TAP_EVERY ms (default 350) after the previous one, starting after RMSHELL_SHOT_DELAY.
    // testing: RMSHELL_OVERFLOW=1 (with RMSHELL_SHOT) prints every visible one-line text wider than its box or the
    // screen just before the grab, as "[overflow] <text> | needs <w> has <w>": for checking translations fit
    if (!qEnvironmentVariableIsEmpty("RMSHELL_SHOT") && !qEnvironmentVariableIsEmpty("RMSHELL_OVERFLOW")) {
        const int delay = qEnvironmentVariableIsEmpty("RMSHELL_SHOT_DELAY") ? 1500 : qEnvironmentVariableIntValue("RMSHELL_SHOT_DELAY");
        QTimer::singleShot(qMax(0, delay - 200), &app, [&view]() {
            std::function<void(QQuickItem *, bool)> walk = [&](QQuickItem *it, bool shown) {
                if (!it) return;
                shown = shown && it->isVisible() && it->opacity() > 0.01;
                if (!shown) return;
                if (qstrcmp(it->metaObject()->className(), "QQuickText") == 0) {
                    const QString text = it->property("text").toString();
                    const int wrap = it->property("wrapMode").toInt(), elide = it->property("elide").toInt();
                    const int fit = it->property("fontSizeMode").toInt();
                    const qreal need = qMax(it->property("contentWidth").toReal(), it->implicitWidth()), has = it->width();
                    const QPointF at = it->mapToScene(QPointF(0, 0));
                    const qreal right = at.x() + qMax(need, has);
                    // one line too wide: spills over (no elide) or is cut short with … (elide)
                    const bool tooWide = it->property("lineCount").toInt() <= 1 && (wrap == 0 || it->property("truncated").toBool())
                                         && fit == 0 && has > 0 && need > has + 2 && !text.trimmed().isEmpty();
                    QQuickItem *box = it->parentItem();
                    const bool spills = box && wrap == 0 && fit == 0 && box->width() > 0 && it->width() == it->implicitWidth()
                                        && qstrcmp(box->metaObject()->className(), "QQuickRectangle") == 0
                                        && need > box->width() - 6 && !text.trimmed().isEmpty();
                    if (spills) fprintf(stderr, "[overflow] (box) %s | needs %d box %d\n", qPrintable(text.left(80)), int(need), int(box->width()));
                    const bool offScreen = right > view.width() + 2 && at.x() < view.width() && at.y() < view.height() && at.y() >= 0;
                    // RMSHELL_OVERFLOW=text: also print every visible text on screen (for finding untranslated English)
                    static const bool dumpText = qgetenv("RMSHELL_OVERFLOW") == "text";
                    if (dumpText && !text.trimmed().isEmpty() && at.y() >= 0 && at.y() < view.height() && at.x() < view.width())
                        fprintf(stderr, "[text] %s\n", qPrintable(text.left(300).replace('\n', ' ')));
                    if ((tooWide && at.y() >= 0 && at.y() < view.height()) || (offScreen && !text.trimmed().isEmpty()))
                        fprintf(stderr, "[overflow] %s%s | needs %d has %d at %d,%d\n", elide == 3 ? "" : "(cut) ", qPrintable(text.left(80).replace('\n', ' ')), int(need), int(has), int(at.x()), int(at.y()));
                }
                for (QQuickItem *c : it->childItems()) walk(c, shown);
            };
            walk(view.rootObject(), true);
        });
    }
    if (!qEnvironmentVariableIsEmpty("RMSHELL_SHOT") && !qEnvironmentVariableIsEmpty("RMSHELL_TAPS")) {
        struct Step { QString op; QList<double> v; QString s; };
        auto steps = std::make_shared<QList<Step>>();
        for (const QString &raw : QString::fromLocal8Bit(qgetenv("RMSHELL_TAPS")).split(';', Qt::SkipEmptyParts)) {
            const QString t = raw.trimmed();
            const int sp = t.indexOf(' ');
            Step st;
            if (sp < 0) { st.op = "tap"; for (const QString &n : t.split(',')) st.v << n.toDouble(); }
            else {
                st.op = t.left(sp); st.s = t.mid(sp + 1).trimmed();
                for (const QString &n : st.s.split(QRegularExpression("[ ,]"), Qt::SkipEmptyParts)) st.v << n.toDouble();
            }
            if (st.op == "monkey") {                       // expand into taps now, so timing stays simple
                quint32 x = st.v.value(1, 1) ? quint32(st.v.value(1, 1)) : 1u;
                for (int i = 0; i < int(st.v.value(0)); ++i) {
                    x ^= x << 13; x ^= x >> 17; x ^= x << 5; const double px = 20 + x % 914;
                    x ^= x << 13; x ^= x >> 17; x ^= x << 5; const double py = 20 + x % 1656;
                    if (py < 180 && px < 330) { --i; continue; }          // the ‹ Apps / ‹ Home button
                    steps->append(Step{"tap", {px, py}, QString()});
                }
                continue;
            }
            steps->append(st);
        }
        const QString shot = QString::fromLocal8Bit(qgetenv("RMSHELL_SHOT"));
        const int delay = qEnvironmentVariableIsEmpty("RMSHELL_SHOT_DELAY") ? 1500 : qEnvironmentVariableIntValue("RMSHELL_SHOT_DELAY");
        const int every = qEnvironmentVariableIsEmpty("RMSHELL_TAP_EVERY") ? 350 : qEnvironmentVariableIntValue("RMSHELL_TAP_EVERY");
        auto mouse = [&view](QEvent::Type ty, QPointF p, Qt::MouseButtons b) {
            QMouseEvent e(ty, p, p, view.mapToGlobal(p), Qt::LeftButton, b, Qt::NoModifier);
            QCoreApplication::sendEvent(&view, &e);
        };
        int at = delay;
        for (const Step &st : *steps) {
            QTimer::singleShot(at, &app, [&view, &app, st, mouse]() {
                if (st.op == "tap" && st.v.size() >= 2) {
                    const QPointF p(st.v[0], st.v[1]);
                    mouse(QEvent::MouseButtonPress, p, Qt::LeftButton);
                    mouse(QEvent::MouseButtonRelease, p, Qt::NoButton);
                } else if (st.op == "drag" && st.v.size() >= 4) {
                    const QPointF a(st.v[0], st.v[1]), b(st.v[2], st.v[3]);
                    mouse(QEvent::MouseButtonPress, a, Qt::LeftButton);
                    for (int k = 1; k <= 8; ++k) mouse(QEvent::MouseMove, a + (b - a) * (k / 8.0), Qt::LeftButton);
                    mouse(QEvent::MouseButtonRelease, b, Qt::NoButton);
                } else if (st.op == "shot") {
                    fprintf(stderr, "[rmshell] shot %s %s\n", qPrintable(st.s), view.grabWindow().save(st.s) ? "ok" : "failed");
                } else if (st.op == "page") {
                    QMetaObject::invokeMethod(view.rootObject(), "go", Q_ARG(QVariant, QVariant(st.s)));
                }
                Q_UNUSED(app);
            });
            at += st.op == "wait" ? int(st.v.value(0)) : every;
        }
        QTimer::singleShot(at + 600, &app, [&view, shot]() {
            const bool ok = view.grabWindow().save(shot);
            fprintf(stderr, "[rmshell] shot %s %s\n", qPrintable(shot), ok ? "ok" : "failed");
            QGuiApplication::exit(ok ? 0 : 1);
        });
    }
    else if (!qEnvironmentVariableIsEmpty("RMSHELL_SHOT")) {
        const QString shot = QString::fromLocal8Bit(qgetenv("RMSHELL_SHOT"));
        const int delay = qEnvironmentVariableIsEmpty("RMSHELL_SHOT_DELAY") ? 1500 : qEnvironmentVariableIntValue("RMSHELL_SHOT_DELAY");
        // RMSHELL_SHOT_COUNT=n with RMSHELL_SHOT_EVERY=ms grabs n frames (put %1 in the path for the frame number)
        const int count = qMax(1, qEnvironmentVariableIntValue("RMSHELL_SHOT_COUNT"));
        const int every = qMax(100, qEnvironmentVariableIsEmpty("RMSHELL_SHOT_EVERY") ? 1000 : qEnvironmentVariableIntValue("RMSHELL_SHOT_EVERY"));
        // RMSHELL_SHOT_FRAMES=n: instead of a fixed time, grab `delay` ms after the n-th Full-page frame arrived (90 s at most)
        const int waitFrames = qEnvironmentVariableIntValue("RMSHELL_SHOT_FRAMES");
        if (waitFrames > 0) {
            auto seen = std::make_shared<int>(0);
            auto grab = [&view, shot]() {
                const bool ok = view.grabWindow().save(shot);
                fprintf(stderr, "[rmshell] shot %s %s\n", qPrintable(shot), ok ? "ok" : "failed");
                QGuiApplication::exit(ok ? 0 : 1);
            };
            QObject::connect(&cdp, &Cdp::frameChanged, &app, [seen, waitFrames, delay, grab, &app]() {
                if (++*seen == waitFrames) QTimer::singleShot(delay, &app, grab);
            });
            QTimer::singleShot(90000, &app, grab);
        }
        else for (int i = 0; i < count; ++i) {
            QTimer::singleShot(delay + i * every, &app, [&view, shot, i, count]() {
                const QString f = count > 1 ? shot.arg(i, 3, 10, QChar('0')) : shot;
                const bool ok = view.grabWindow().save(f);
                fprintf(stderr, "[rmshell] shot %s %s\n", qPrintable(f), ok ? "ok" : "failed");
                if (i == count - 1) QGuiApplication::exit(ok ? 0 : 1);
            });
        }
    }

    if (pipe2(g_sigpipe, O_CLOEXEC | O_NONBLOCK) == 0) {
        signal(SIGUSR1, on_usr1);
        auto *n = new QSocketNotifier(g_sigpipe[0], QSocketNotifier::Read, &app);
        QObject::connect(n, &QSocketNotifier::activated, [&]() {
            char c; while (::read(g_sigpipe[0], &c, 1) == 1) {}
            QImage *t = epTarget();
            bool ok = t && !t->isNull() && t->copy(0, 0, 954, 1696).save("/tmp/rmshell.png");
            fprintf(stderr, "[rmshell] screenshot %s\n", ok ? "/tmp/rmshell.png" : "failed");
        });
    }
    return app.exec();
}
