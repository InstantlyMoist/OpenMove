// Full-page engine: headless Chromium driven over the Chrome DevTools Protocol. See cdp.h.
#include "cdp.h"
#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkReply>
#include <QProcess>
#include <QRegularExpression>
#include <QStorageInfo>
#include <QTcpServer>
#include <QUrl>

#ifndef OPENMOVE_VERSION
#define OPENMOVE_VERSION "dev"
#endif

static int s_capSeq = 0;          // screenshot request generation (timeout guard)

// ── frames ───────────────────────────────────────────────────────────────────
QImage CdpFrames::requestImage(const QString &, QSize *size, const QSize &) {
    QMutexLocker l(&m_mu);
    if (size) *size = m_img.size();
    return m_img;
}
void CdpFrames::set(const QImage &img) { QMutexLocker l(&m_mu); m_img = img; }

// ── setup ────────────────────────────────────────────────────────────────────
Cdp::Cdp(const QString &home, CdpFrames *frames, QObject *parent) : QObject(parent), m_home(home), m_frames(frames) {
    m_dir = home + "/chromium";
    m_runner = qEnvironmentVariableIsEmpty("OM_CHROMIUM_RUN") ? home + "/chromium-run.sh" : QString::fromLocal8Bit(qgetenv("OM_CHROMIUM_RUN"));
    m_unit = qEnvironmentVariableIsEmpty("OM_CHROMIUM_UNIT") ? QStringLiteral("openmove-chromium") : QString::fromLocal8Bit(qgetenv("OM_CHROMIUM_UNIT"));
    for (QTimer *t : {&m_settle, &m_fallback, &m_idle}) t->setSingleShot(true);
    m_idle.setInterval(5 * 60 * 1000);
    connect(&m_settle, &QTimer::timeout, this, [this] {
        // the page is as loaded as it will get: read the title, then take the picture
        m_fallback.stop();
        evalValue("document.title", [this](const QJsonValue &v) {
            const QString t = v.toString();
            if (t != m_title) { m_title = t; emit titleChanged(); }
            capture([this] { setLoading(false); updateNav(); emit loaded(m_url, m_title); if (m_tapFocus) { m_tapFocus = false; focusedIsInput(); } watch(); });
        });
    });
    connect(&m_fallback, &QTimer::timeout, this, [this] { if (m_loading && m_state == Ready) m_settle.start(0); });   // load never fired
    connect(&m_idle, &QTimer::timeout, this, [this] {
        if (m_state == Off) { stop(); return; }
        stop();
        m_restore = true;                    // the next tap or scroll brings the page back
    });
    connect(&m_ws, &QWebSocket::connected, this, &Cdp::connected);
    connect(&m_ws, &QWebSocket::textMessageReceived, this, &Cdp::onMessage);
    connect(&m_ws, &QWebSocket::stateChanged, this, [this](QAbstractSocket::SocketState st) {      // lost, or never connected
        if (st == QAbstractSocket::UnconnectedState && m_state != Off)
            becameOff(m_state == Starting ? "Could not connect to Chromium." : "Chromium stopped. Tap the page to open it again.");
    });
}

Cdp::~Cdp() {
    QProcess::startDetached("/bin/systemctl", {"stop", m_unit});
}

bool Cdp::installed() const { return QFile::exists(m_dir + "/rootfs/usr/bin/chromium-headless-shell"); }
QString Cdp::installedVersion() const {
    QFile f(m_dir + "/VERSION");
    if (!f.open(QIODevice::ReadOnly)) return QString();
    for (const QByteArray &l : f.readAll().split('\n'))
        if (l.startsWith("chromium=")) return QString::fromUtf8(l.mid(9)).trimmed();
    return QString();
}

void Cdp::setState(State s) { if (m_state == s) return; m_state = s; emit stateChanged(); }
void Cdp::setLoading(bool l) { if (m_loading == l) return; m_loading = l; emit loadingChanged(); }
void Cdp::setUrl(const QString &u) { if (u == m_url) return; m_url = u; emit urlChanged(); }
void Cdp::touch() { m_idle.start(); }

// ── starting and stopping Chromium ──────────────────────────────────────────
bool Cdp::needReady(bool restore) {
    touch();
    if (m_state == Ready) return true;
    if (m_state == Off && restore && !m_url.isEmpty() && installed()) { m_restore = true; startChromium(); }
    return false;
}

void Cdp::startChromium() {
    if (m_state != Off) return;
    if (!installed()) { emit failed("Full-page browsing is not installed."); return; }
    if (!QFile::exists(m_runner)) { emit failed("chromium-run.sh is missing next to the launcher."); return; }
    setState(Starting);
    touch();
    QTcpServer s;
    if (!s.listen(QHostAddress::LocalHost, 0)) { becameOff("No free network port."); return; }
    m_port = s.serverPort();
    s.close();
    const bool keep = QFile::exists(m_home + "/chromium-keep-profile");
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p](int code, QProcess::ExitStatus) {
        p->deleteLater();
        if (code != 0 && m_state == Starting)
            becameOff("Could not start Chromium: " + QString::fromUtf8(p->readAllStandardError()).trimmed());
    });
    // its own unit with a memory cap: an out-of-memory kill takes Chromium, never the launcher or xochitl
    auto *stopper = new QProcess(this);                             // a leftover unit from a crashed launcher: stop it first, without blocking the UI
    const QStringList runArgs = {"-q", "--unit=" + m_unit, "--collect", "-p", "MemoryMax=900M", "-p", "CPUWeight=50", "--nice=5", "-p", "ExecStopPost=/bin/sh " + m_runner + " --cleanup",
                                      "--setenv=OM_CHROMIUM=" + m_dir, "/bin/sh", m_runner, QString::number(m_port), keep ? "keep" : "-",
                                      QString::number(QCoreApplication::applicationPid())};
    auto launch = [this, p, stopper, runArgs] {
        stopper->deleteLater();
        if (m_state != Starting) { p->deleteLater(); return; }
        p->start("/usr/bin/systemd-run", runArgs);
    };
    connect(stopper, &QProcess::finished, this, launch);
    connect(stopper, &QProcess::errorOccurred, this, [stopper, launch](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) launch(); });
    stopper->start("/bin/systemctl", {"stop", m_unit});
    m_polls = 0;
    QTimer::singleShot(600, this, &Cdp::pollVersion);
}

void Cdp::pollVersion() {
    if (m_state != Starting) return;
    if (++m_polls > 90) { stop(); emit failed("Chromium did not start in time."); return; }
    const QString base = "http://127.0.0.1:" + QString::number(m_port);
    QNetworkReply *r = m_nam.get(req(base + "/json/version", 2000));
    connect(r, &QNetworkReply::finished, this, [this, r, base] {
        r->deleteLater();
        if (m_state != Starting) return;
        if (r->error() != QNetworkReply::NoError) { QTimer::singleShot(350, this, &Cdp::pollVersion); return; }
        const QString browser = QJsonDocument::fromJson(r->readAll()).object()["Browser"].toString();
        m_chromeVer = browser.section('/', 1);
        QNetworkReply *l = m_nam.get(req(base + "/json/list", 5000));
        connect(l, &QNetworkReply::finished, this, [this, l, base] {
            l->deleteLater();
            if (m_state != Starting) return;
            for (const QJsonValue &t : QJsonDocument::fromJson(l->readAll()).array()) {
                const QJsonObject o = t.toObject();
                if (o["type"].toString() == "page" && !o["webSocketDebuggerUrl"].toString().isEmpty()) { openTarget(o["webSocketDebuggerUrl"].toString()); return; }
            }
            QNetworkReply *n = m_nam.put(req(base + "/json/new?about:blank", 5000), QByteArray());
            connect(n, &QNetworkReply::finished, this, [this, n] {
                n->deleteLater();
                const QString ws = QJsonDocument::fromJson(n->readAll()).object()["webSocketDebuggerUrl"].toString();
                if (m_state != Starting) return;
                if (ws.isEmpty()) becameOff("Chromium has no page to show."); else openTarget(ws);
            });
        });
    });
}

void Cdp::openTarget(const QString &wsUrl) { m_ws.open(QUrl(wsUrl)); }

void Cdp::connected() {
    call("Page.enable");
    call("Runtime.enable");
    call("Page.setLifecycleEventsEnabled", {{"enabled", true}});
    applyViewport();
    applyIdentity();
    // links that want a new window or tab open here instead: there is only one page
    call("Page.addScriptToEvaluateOnNewDocument", {{"source",
        "document.addEventListener('click',function(e){var a=e.target&&e.target.closest&&e.target.closest('a[target]');if(a)a.target='_self'},true);"
        "window.open=function(u){if(u)location.href=u;return window};"}});
    call("Page.getFrameTree", {}, [this](const QJsonObject &r, const QString &) {
        m_mainFrame = r["frameTree"].toObject()["frame"].toObject()["id"].toString();
        setState(Ready);
        const auto waiting = m_waiting;
        m_waiting.clear();
        for (const auto &f : waiting) f();
        if (m_restore) {
            m_restore = false;
            if (waiting.isEmpty() && !m_url.isEmpty()) { setLoading(true); m_loadFired = false; call("Page.navigate", {{"url", m_url}}); m_fallback.start(20000); }
        }
    });
}

void Cdp::becameOff(const QString &why) {
    const bool wasOff = m_state == Off;
    setState(Off);                           // before abort(): its stateChanged lambda must see Off
    m_ws.abort();
    m_cbs.clear();
    m_waiting.clear();
    m_capBusy = false; m_capAgain = false; m_capDone.clear();
    ++s_capSeq;
    m_settle.stop(); m_fallback.stop();
    setLoading(false);
    if (!wasOff && !why.isEmpty()) emit failed(why);
}

void Cdp::setKeepProfile(bool keep) {
    QFile f(m_home + "/chromium-keep-profile");
    if (keep) { if (f.open(QIODevice::WriteOnly)) f.close(); } else f.remove();
}

void Cdp::stop() {
    ++m_watchGen;                                // ends the page watch
    m_idle.stop();
    m_restore = false;
    becameOff(QString());
    QProcess::startDetached("/bin/systemctl", {"stop", m_unit});
}

QNetworkRequest Cdp::req(const QString &u, int timeout) const {
    QNetworkRequest rq{QUrl(u)};
    rq.setRawHeader("User-Agent", "OpenMove");
    rq.setTransferTimeout(timeout);
    rq.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    return rq;
}

// ── protocol ────────────────────────────────────────────────────────────────
int Cdp::call(const QString &method, const QJsonObject &params, Cb cb) {
    const int id = ++m_id;
    if (cb) m_cbs[id] = cb;
    QJsonObject o{{"id", id}, {"method", method}};
    if (!params.isEmpty()) o["params"] = params;
    m_ws.sendTextMessage(QString::fromUtf8(QJsonDocument(o).toJson(QJsonDocument::Compact)));
    return id;
}

void Cdp::onMessage(const QString &text) {
    const QJsonObject o = QJsonDocument::fromJson(text.toUtf8()).object();
    if (o.contains("id")) {
        auto it = m_cbs.find(o["id"].toInt());
        if (it == m_cbs.end()) return;
        Cb cb = it.value();
        m_cbs.erase(it);
        cb(o["result"].toObject(), o.contains("error") ? o["error"].toObject()["message"].toString() : QString());
    } else onEvent(o["method"].toString(), o["params"].toObject());
}

void Cdp::onEvent(const QString &m, const QJsonObject &p) {
    static const bool dbg = qEnvironmentVariableIsSet("OM_CDP_DEBUG");     // timeline of the page events on stderr
    if (dbg && (m.startsWith("Page.") || m.startsWith("Inspector."))) fprintf(stderr, "[cdp] %lld %s %s\n", (long long)(QDateTime::currentMSecsSinceEpoch() % 1000000), qPrintable(m), qPrintable(p["name"].toString() + p["url"].toString()));
    if (m == "Page.frameStartedLoading") {
        if (p["frameId"].toString() == m_mainFrame) { m_loadFired = false; m_settle.stop(); setLoading(true); m_fallback.start(20000); }
    } else if (m == "Page.frameNavigated") {
        const QJsonObject f = p["frame"].toObject();
        if (!f.contains("parentId")) { m_mainFrame = f["id"].toString(); setUrl(f["url"].toString()); }
    } else if (m == "Page.navigatedWithinDocument") {
        if (p["frameId"].toString() == m_mainFrame) { setUrl(p["url"].toString()); if (!m_loading) afterInput(600, false); updateNav(); }
    } else if (m == "Page.loadEventFired") {
        setLoading(true); m_loadFired = true; m_settle.start(1500);
    } else if (m == "Page.frameStoppedLoading") {
        // no load event: a same-page navigation (#anchor, history.pushState), an aborted load or a download
        if (p["frameId"].toString() == m_mainFrame && m_loading && !m_settle.isActive()) m_settle.start(500);
    } else if (m == "Page.lifecycleEvent") {
        if (p["frameId"].toString() != m_mainFrame) return;
        const QString n = p["name"].toString();
        if (n == "networkIdle" && m_loadFired && m_loading) { if (!m_settle.isActive() || m_settle.remainingTime() > 150) m_settle.start(150); }
        else if (n == "DOMContentLoaded" && m_loading && !m_loadFired) m_fallback.start(6000);
    } else if (m == "Page.javascriptDialogOpening") {
        call("Page.handleJavaScriptDialog", {{"accept", true}});
    } else if (m == "Inspector.targetCrashed") {
        emit failed("The page crashed.");
        setLoading(false);
        m_capBusy = false; m_capAgain = false; m_capDone.clear();
        stop();
    }
}

void Cdp::evalValue(const QString &expr, std::function<void(const QJsonValue &)> cb) {
    call("Runtime.evaluate", {{"expression", expr}, {"returnByValue", true}},
         [cb](const QJsonObject &r, const QString &) { cb(r["result"].toObject()["value"]); });
}

void Cdp::updateNav() {
    call("Page.getNavigationHistory", {}, [this](const QJsonObject &r, const QString &) {
        const int idx = r["currentIndex"].toInt();
        const QJsonArray e = r["entries"].toArray();
        const bool b = idx > 0 && e.at(idx - 1).toObject()["url"].toString() != "about:blank";
        const bool f = idx + 1 < e.size();
        if (b != m_canBack || f != m_canFwd) { m_canBack = b; m_canFwd = f; emit navChanged(); }
    });
}

// ── pictures ────────────────────────────────────────────────────────────────
// pages that keep drawing after "load" (app shells, login QR codes, live feeds): look again a few times,
// then every 15 s while the page is open. Only a changed picture reaches the screen.
void Cdp::watch() {
    const int gen = ++m_watchGen;
    static const int steps[] = {1500, 3000, 6000, 12000};
    for (int i = 0; i < 4; i++)
        QTimer::singleShot(steps[i], this, [this, gen] { if (gen == m_watchGen && m_state == Ready && !m_loading) capture(); });
    QTimer::singleShot(12000, this, [this, gen] { watchTick(gen); });
}
void Cdp::watchTick(int gen) {
    if (gen != m_watchGen || m_state != Ready) return;
    if (!m_loading) capture();
    QTimer::singleShot(15000, this, [this, gen] { watchTick(gen); });
}

void Cdp::capture(std::function<void()> done) {
    if (m_state != Ready) return;
    if (done) m_capDone << done;
    if (m_capBusy) { m_capAgain = true; return; }
    m_capBusy = true; m_capAgain = false;
    const int seq = ++s_capSeq;
    QTimer::singleShot(15000, this, [this, seq] {            // Chromium never answered: do not queue forever
        if (seq == s_capSeq && m_capBusy) { m_capBusy = false; m_capAgain = false; m_capDone.clear(); }
    });
    static const bool jpeg = qgetenv("OM_CDP_FORMAT") == "jpeg";
    QJsonObject prm = jpeg ? QJsonObject{{"format", "jpeg"}, {"quality", 88}} : QJsonObject{{"format", "png"}, {"optimizeForSpeed", true}};
    call("Page.captureScreenshot", prm, [this](const QJsonObject &r, const QString &) {
        ++s_capSeq;
        m_capBusy = false;
        QImage img = QImage::fromData(QByteArray::fromBase64(r["data"].toString().toLatin1()));
        if (!img.isNull()) {
            img = img.convertToFormat(QImage::Format_Grayscale8);       // e-ink: no colour to carry around
            quint64 h = 0;
            for (int y = 0; y < img.height(); ++y) h = qHashBits(img.constScanLine(y), size_t(img.width()), h);
            if (h != m_hash || !m_hasFrame) {                           // unchanged picture: no e-ink refresh
                m_hash = h;
                m_frames->set(img);
                ++m_frameNo;
                m_hasFrame = true;
                emit frameChanged();
            }
        }
        if (m_capAgain) { capture(); return; }
        const auto d = m_capDone;
        m_capDone.clear();
        for (const auto &f : d) f();
        evalValue("[Math.round(window.scrollY),Math.max(0,Math.round(document.documentElement.scrollHeight-window.innerHeight))]", [this](const QJsonValue &v) {
            const QJsonArray a = v.toArray();
            if (a.size() == 2 && (a[0].toInt() != m_scrollY || a[1].toInt() != m_scrollMax)) { m_scrollY = a[0].toInt(); m_scrollMax = a[1].toInt(); emit scrollChanged(); }
        });
    });
}

// after a tap or typing: take a picture after a short settle, and one more 900 ms later if the page changed meanwhile
void Cdp::afterInput(int firstMs, bool checkFocus) {
    const int gen = ++m_inputGen;
    const quint64 before = m_hash;
    QTimer::singleShot(firstMs, this, [this, gen, before, checkFocus] {
        if (gen != m_inputGen || m_state != Ready || m_loading) return;          // a navigation started: the load path takes the picture
        capture([this, gen, before, checkFocus] {
            if (gen != m_inputGen) return;
            if (checkFocus) { m_tapFocus = false; focusedIsInput(); }
            if (m_hash != before)
                QTimer::singleShot(900, this, [this, gen] { if (gen == m_inputGen && m_state == Ready && !m_loading) capture(); });
        });
    });
}

void Cdp::applyViewport() {
    if (m_state == Off || !m_ws.isValid()) return;
    // phone: half-size CSS pixels drawn at 2x (big, readable text). Desktop site: full width at 1x, so wide layouts fit
    if (m_desktop) call("Emulation.setDeviceMetricsOverride", {{"width", m_vw}, {"height", m_vh}, {"deviceScaleFactor", 1}, {"mobile", false}});
    else call("Emulation.setDeviceMetricsOverride", {{"width", m_vw / 2}, {"height", m_vh / 2}, {"deviceScaleFactor", 2}, {"mobile", false}});
}

// which browser the sites see: an Android phone (default) or desktop Chrome on Linux ("Desktop site")
void Cdp::applyIdentity() {
    if (m_state == Off || !m_ws.isValid()) return;
    const QString major = m_chromeVer.section('.', 0, 0);
    const QString ua = m_desktop
        ? QString("Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/%1.0.0.0 Safari/537.36").arg(major)
        : QString("Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/%1.0.0.0 Mobile Safari/537.36").arg(major);
    auto brand = [&](const QString &b, const QString &v) { return QJsonObject{{"brand", b}, {"version", v}}; };
    call("Emulation.setUserAgentOverride", {{"userAgent", ua}, {"acceptLanguage", "en-US,en;q=0.9"},
        {"userAgentMetadata", QJsonObject{{"brands", QJsonArray{brand("Chromium", major), brand("Google Chrome", major), brand("Not.A/Brand", "24")}},
                                          {"fullVersionList", QJsonArray{brand("Chromium", m_chromeVer), brand("Google Chrome", m_chromeVer), brand("Not.A/Brand", "24.0.0.0")}},
                                          {"platform", m_desktop ? "Linux" : "Android"}, {"platformVersion", m_desktop ? "6.6.0" : "14.0.0"},
                                          {"architecture", m_desktop ? "x86" : ""}, {"model", m_desktop ? "" : "Pixel 8"}, {"mobile", !m_desktop}}}});
}

void Cdp::setDesktop(bool on) {
    if (on == m_desktop) return;
    m_desktop = on;
    emit desktopChanged();
    if (m_state == Ready) { applyIdentity(); applyViewport(); }
}

// ── API for QML ─────────────────────────────────────────────────────────────
void Cdp::setViewport(int w, int h) {
    w = qMax(200, w); h = qMax(200, h);
    if (w == m_vw && h == m_vh) return;
    m_vw = w; m_vh = h;
    if (m_state == Ready) { applyViewport(); if (m_hasFrame) afterInput(400, false); }
}

void Cdp::navigate(const QString &url) {
    touch();
    m_restore = false;
    setUrl(url);
    setLoading(true);
    auto go = [this, url] { m_loadFired = false; call("Page.navigate", {{"url", url}}); m_fallback.start(20000); };
    if (m_state == Ready) { go(); return; }
    m_waiting << go;
    if (m_state == Off) startChromium();
    if (m_state == Off) setLoading(false);       // could not start
}

void Cdp::back() {
    if (!needReady(true)) return;
    call("Page.getNavigationHistory", {}, [this](const QJsonObject &r, const QString &) {
        const int idx = r["currentIndex"].toInt();
        const QJsonArray e = r["entries"].toArray();
        if (idx <= 0) return;
        setLoading(true); m_loadFired = false; m_fallback.start(8000);
        call("Page.navigateToHistoryEntry", {{"entryId", e.at(idx - 1).toObject()["id"].toInt()}});
    });
}

void Cdp::forward() {
    if (!needReady(true)) return;
    call("Page.getNavigationHistory", {}, [this](const QJsonObject &r, const QString &) {
        const int idx = r["currentIndex"].toInt();
        const QJsonArray e = r["entries"].toArray();
        if (idx + 1 >= e.size()) return;
        setLoading(true); m_loadFired = false; m_fallback.start(8000);
        call("Page.navigateToHistoryEntry", {{"entryId", e.at(idx + 1).toObject()["id"].toInt()}});
    });
}

void Cdp::reload() {
    if (m_state != Ready) { if (!m_url.isEmpty()) navigate(m_url); return; }
    touch();
    setLoading(true); m_loadFired = false; m_fallback.start(20000);
    call("Page.reload");
}

void Cdp::stopLoading() {
    if (m_state != Ready) return;
    call("Page.stopLoading");
    m_settle.start(0);
}

void Cdp::captureViewport() { if (needReady(true)) capture(); }

void Cdp::scrollPage(int dir) {
    if (!needReady(true)) return;
    call("Runtime.evaluate", {{"expression", QString("window.scrollBy({top:%1*Math.round(window.innerHeight*0.9),behavior:'instant'})").arg(dir < 0 ? -1 : 1)}});
    afterInput(350, false);
}

void Cdp::tap(int x, int y) {
    if (!needReady(true)) return;
    const double s = m_desktop ? 1.0 : 2.0;
    const double cx = x / s, cy = y / s;
    auto ev = [&](const char *type, int buttons) {
        call("Input.dispatchMouseEvent", {{"type", type}, {"x", cx}, {"y", cy}, {"button", "left"}, {"buttons", buttons}, {"clickCount", 1}});
    };
    call("Input.dispatchMouseEvent", {{"type", "mouseMoved"}, {"x", cx}, {"y", cy}});
    ev("mousePressed", 1);
    ev("mouseReleased", 0);
    m_tapFocus = true;                                     // if the tap starts a navigation, check the focus after that load
    afterInput(600, true);
}

void Cdp::typeText(const QString &text) {
    if (!needReady(false) || text.isEmpty()) return;
    call("Input.insertText", {{"text", text}});
    afterInput(600, false);
}

void Cdp::key(const QString &name) {
    if (!needReady(false)) return;
    struct K { const char *name; int vk; const char *text; };
    static const K keys[] = {{"Enter", 13, "\r"}, {"Backspace", 8, ""}, {"Tab", 9, ""}, {"Escape", 27, ""}, {"ArrowDown", 40, ""}, {"ArrowUp", 38, ""}};
    for (const K &k : keys) {
        if (name != QLatin1String(k.name)) continue;
        QJsonObject d{{"key", k.name}, {"code", k.name}, {"windowsVirtualKeyCode", k.vk}, {"nativeVirtualKeyCode", k.vk}};
        QJsonObject down = d;
        down["type"] = *k.text ? "keyDown" : "rawKeyDown";
        if (*k.text) down["text"] = k.text;
        d["type"] = "keyUp";
        call("Input.dispatchKeyEvent", down);
        call("Input.dispatchKeyEvent", d);
        afterInput(600, false);
        return;
    }
}

void Cdp::focusedIsInput() {
    if (m_state != Ready) return;
    evalValue("(function(){var a=document.activeElement;while(a&&a.shadowRoot&&a.shadowRoot.activeElement)a=a.shadowRoot.activeElement;if(!a||a===document.body)return null;var t=a.tagName,k='',ty=(a.type||'text').toLowerCase();"
              "if(t==='INPUT'){if(['button','submit','checkbox','radio','reset','image','file','range','color','hidden'].indexOf(ty)<0)k='input'}"
              "else if(t==='TEXTAREA')k='textarea';else if(a.isContentEditable)k='editable';"
              "if(!k)return null;return {kind:k,type:ty,value:String(a.value!==undefined?a.value:a.innerText||''),"
              "label:a.getAttribute('aria-label')||a.placeholder||a.name||a.id||''}})()",
              [this](const QJsonValue &v) { emit focusInfo(v.isObject() ? v.toObject().toVariantMap() : QVariantMap()); });
}

void Cdp::setFocusedText(const QString &text, bool submit) {
    if (!needReady(false)) return;
    call("Runtime.evaluate", {{"expression", "(function(){var a=document.activeElement;while(a&&a.shadowRoot&&a.shadowRoot.activeElement)a=a.shadowRoot.activeElement;if(!a)return;if(a.select)a.select();else if(a.isContentEditable)document.execCommand('selectAll')})()"}});
    if (text.isEmpty()) key("Backspace"); else call("Input.insertText", {{"text", text}});
    if (submit) key("Enter");
    afterInput(submit ? 800 : 500, false);
}

// ── installer ───────────────────────────────────────────────────────────────
void Cdp::runSh(const QString &cmd, std::function<void(bool, const QString &)> done) {
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [p, done](int code, QProcess::ExitStatus st) {
        const QString err = QString::fromUtf8(p->readAllStandardError()).trimmed();
        p->deleteLater();
        done(st == QProcess::NormalExit && code == 0, err);
    });
    p->start("/bin/sh", {"-c", cmd});
}

void Cdp::inFail(const QString &msg) {
    m_installBusy = false;
    emit installBusyChanged();
    runSh(QString("rm -rf '%1/chromium-dl' '%1/chromium.new'").arg(m_home), [](bool, const QString &) {});
    emit installFinished(false, msg);
}

void Cdp::install() {
    if (m_installBusy) return;
    m_installBusy = true;
    emit installBusyChanged();
    emit installProgress("Looking for the download...");
    const QString api = "https://api.github.com/repos/InstantlyMoist/OpenMove/releases/";
    QStringList urls;
    const QString v = QStringLiteral(OPENMOVE_VERSION);
    if (v != "dev") urls << api + "tags/v" + v;
    urls << api + "latest";
    inLookup(urls);
}

void Cdp::inLookup(const QStringList &urls) {
    if (urls.isEmpty()) { inFail("No Full-page download found for this version of OpenMove. Install by hand: scripts/deploy.sh --chromium <file>."); return; }
    QNetworkRequest rq = req(urls.first(), 20000);
    rq.setRawHeader("Accept", "application/vnd.github+json");
    QNetworkReply *r = m_nam.get(rq);
    connect(r, &QNetworkReply::finished, this, [this, r, urls] {
        r->deleteLater();
        QString url, sum, sumName;
        if (r->error() == QNetworkReply::NoError) {
            const QJsonArray assets = QJsonDocument::fromJson(r->readAll()).object()["assets"].toArray();
            for (const QJsonValue &a : assets) {
                const QString n = a["name"].toString();
                if (n.startsWith("openmove-chromium-") && (n.endsWith("-aarch64.tgz") || n.endsWith("-aarch64.tar.gz"))) { url = a["browser_download_url"].toString(); sumName = n + ".sha256"; }
            }
            for (const QJsonValue &a : assets) if (a["name"].toString() == sumName) sum = a["browser_download_url"].toString();
        } else if (urls.size() == 1) { inFail("Could not reach GitHub: " + r->errorString()); return; }
        if (url.isEmpty() || sum.isEmpty()) inLookup(urls.mid(1)); else inDownload(url, sum);
    });
}

void Cdp::inDownload(const QString &url, const QString &sumUrl) {
    QDir(m_home + "/chromium-dl").removeRecursively();
    QDir().mkpath(m_home + "/chromium-dl");
    QNetworkReply *sr = m_nam.get(req(sumUrl));
    connect(sr, &QNetworkReply::finished, this, [this, sr, url] {
        sr->deleteLater();
        if (sr->error() != QNetworkReply::NoError) { inFail("Could not fetch the checksum: " + sr->errorString()); return; }
        const QString want = QString::fromUtf8(sr->readAll()).trimmed().split(QRegularExpression("\\s+")).value(0).toLower();
        if (want.size() != 64) { inFail("The release has a broken checksum file."); return; }
        const QString file = m_home + "/chromium-dl/chromium.tar.gz";
        QNetworkReply *r = m_nam.get(req(url));
        auto *f = new QFile(file, r);
        if (!f->open(QIODevice::WriteOnly)) { r->abort(); inFail("Cannot write to " + m_home); return; }
        auto hash = std::make_shared<QCryptographicHash>(QCryptographicHash::Sha256);
        auto failed = std::make_shared<QString>();
        connect(r, &QNetworkReply::readyRead, this, [r, f, hash] { const QByteArray b = r->readAll(); hash->addData(b); f->write(b); });
        connect(r, &QNetworkReply::downloadProgress, this, [this, r, failed](qint64 got, qint64 total) {
            if (total > 0 && failed->isEmpty() && QStorageInfo(m_home).bytesAvailable() < total * 3) {
                *failed = "Not enough free space on the tablet (about 1 GB is needed).";
                r->abort();
                return;
            }
            emit installProgress(total > 0 ? QString("Downloading %1 of %2 MB").arg(got / 1048576).arg(total / 1048576) : QString("Downloading %1 MB").arg(got / 1048576));
        });
        connect(r, &QNetworkReply::finished, this, [this, r, f, hash, want, file, failed] {
            r->deleteLater();
            const QByteArray b = r->readAll(); hash->addData(b); f->write(b); f->close();
            if (!failed->isEmpty()) { inFail(*failed); return; }
            if (r->error() != QNetworkReply::NoError) { inFail("Download failed: " + r->errorString()); return; }
            if (QString::fromLatin1(hash->result().toHex()) != want) { inFail("The download is damaged (checksum mismatch). Nothing was installed. Try again."); return; }
            inUnpack(file);
        });
    });
}

void Cdp::inUnpack(const QString &file) {
    auto *tick = new QTimer(this);
    auto t0 = std::make_shared<QElapsedTimer>(); t0->start();
    emit installProgress("Unpacking, this takes a minute or two...");
    connect(tick, &QTimer::timeout, this, [this, t0] { emit installProgress(QString("Unpacking, this takes a minute or two... %1 s").arg(t0->elapsed() / 1000)); });
    tick->start(4000);
    stop();                                                                       // a running Chromium would block the swap
    const QString sh = QString("set -e; cd '%1'; rm -rf chromium.new; mkdir chromium.new; tar xzf '%2' -C chromium.new; rm -f '%2'; "
                               "[ -x chromium.new/rootfs/usr/bin/chromium-headless-shell ] || { echo 'the download has no Chromium in it' >&2; exit 1; }; "
                               "rm -rf chromium.old; [ -e chromium ] && mv chromium chromium.old; mv chromium.new chromium; rm -rf chromium.old chromium-dl; sync")
                           .arg(m_home, file);
    runSh(sh, [this, tick](bool ok, const QString &err) {
        tick->deleteLater();
        if (!ok) { inFail("Could not unpack the download: " + err); return; }
        m_installBusy = false;
        emit installBusyChanged();
        emit installedChanged();
        emit installFinished(true, "Full-page browsing is installed.");
    });
}

void Cdp::removeInstall() {
    if (m_installBusy) return;
    m_installBusy = true;
    emit installBusyChanged();
    emit installProgress("Removing...");
    stop();
    const QString sh = QString("cd '%1'; OM_CHROMIUM='%3' /bin/sh '%2' --cleanup 2>/dev/null; "
                               "if grep -q '%3/rootfs' /proc/mounts; then echo 'Chromium is still running, try again in a moment' >&2; exit 1; fi; "
                               "rm -rf chromium chromium.new chromium.old chromium-dl chromium-profile; sync")
                           .arg(m_home, m_runner, m_dir);
    runSh(sh, [this](bool ok, const QString &err) {
        m_installBusy = false;
        emit installBusyChanged();
        emit installedChanged();
        emit installFinished(ok, ok ? "Full-page browsing is removed." : err);
    });
}
