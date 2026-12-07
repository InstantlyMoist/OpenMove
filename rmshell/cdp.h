// "Full page" engine of the Browser app (exposed to QML as `cdp`): runs headless Chromium on demand (rmshell/chromium-run.sh,
// in its own systemd unit) and drives it over the Chrome DevTools Protocol. Pages come back as grey-scale screenshots
// ("image://cdp/<n>"); taps, typing and scrolling are sent as input events. Also downloads/installs/removes the Chromium
// root filesystem (a release asset of OpenMove) under <rmshell home>/chromium. See docs/apps.md.
#pragma once
#include <QObject>
#include <QImage>
#include <QJsonObject>
#include <QMutex>
#include <QNetworkAccessManager>
#include <QQuickImageProvider>
#include <QTimer>
#include <QVariantMap>
#include <QWebSocket>
#include <functional>
#include <memory>

class CdpFrames : public QQuickImageProvider {       // hands the newest frame to QML Images
public:
    CdpFrames() : QQuickImageProvider(QQuickImageProvider::Image) {}
    QImage requestImage(const QString &id, QSize *size, const QSize &requested) override;
    void set(const QImage &img);
private:
    QMutex m_mu;
    QImage m_img;
};

class Cdp : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool desktop READ desktop WRITE setDesktop NOTIFY desktopChanged)   // "Desktop site": desktop Chrome UA, full-width layout
    Q_PROPERTY(bool installed READ installed NOTIFY installedChanged)
    Q_PROPERTY(QString installedVersion READ installedVersion NOTIFY installedChanged)
    Q_PROPERTY(bool installBusy READ installBusy NOTIFY installBusyChanged)
    Q_PROPERTY(QString state READ state NOTIFY stateChanged)               // off | starting | ready
    Q_PROPERTY(QString url READ url NOTIFY urlChanged)
    Q_PROPERTY(QString title READ title NOTIFY titleChanged)
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    Q_PROPERTY(bool canGoBack READ canGoBack NOTIFY navChanged)
    Q_PROPERTY(bool canGoForward READ canGoForward NOTIFY navChanged)
    Q_PROPERTY(int frame READ frame NOTIFY frameChanged)                   // counts up with every new frame: image://cdp/<frame>
    Q_PROPERTY(int scrollY READ scrollY NOTIFY scrollChanged)
    Q_PROPERTY(int scrollMax READ scrollMax NOTIFY scrollChanged)
public:
    Cdp(const QString &home, CdpFrames *frames, QObject *parent = nullptr);
    ~Cdp() override;
    bool installed() const;
    QString installedVersion() const;
    bool installBusy() const { return m_installBusy; }
    QString state() const { return m_state == Ready ? "ready" : m_state == Starting ? "starting" : "off"; }
    QString url() const { return m_url; }
    QString title() const { return m_title; }
    bool loading() const { return m_loading; }
    bool canGoBack() const { return m_canBack; }
    bool canGoForward() const { return m_canFwd; }
    int frame() const { return m_frameNo; }
    int scrollY() const { return m_scrollY; }
    int scrollMax() const { return m_scrollMax; }

    Q_INVOKABLE void setViewport(int pxW, int pxH);        // screen pixels; the page gets half of that in CSS pixels (2x scale)
    Q_INVOKABLE void navigate(const QString &url);
    Q_INVOKABLE void back();
    Q_INVOKABLE void forward();
    Q_INVOKABLE void reload();
    Q_INVOKABLE void stopLoading();
    Q_INVOKABLE void captureViewport();
    Q_INVOKABLE void scrollPage(int dir);                  // +1 / -1: 90% of the window height
    Q_INVOKABLE void tap(int x, int y);                    // screen pixels in the frame
    Q_INVOKABLE void typeText(const QString &text);
    Q_INVOKABLE void key(const QString &name);             // Enter, Backspace, Tab, Escape
    Q_INVOKABLE void focusedIsInput();                     // answers with focusInfo()
    Q_INVOKABLE void setFocusedText(const QString &text, bool submit);   // replace the content of the focused field
    Q_INVOKABLE void setKeepProfile(bool keep);            // keep cookies between sessions (takes effect when Chromium next starts)
    Q_INVOKABLE void stop();                              // stop Chromium (and unmount); the page comes back on the next use
    Q_INVOKABLE void install();
    Q_INVOKABLE void removeInstall();

public:
    bool desktop() const { return m_desktop; }
    void setDesktop(bool on);
signals:
    void desktopChanged();
    void installedChanged();
    void installBusyChanged();
    void installProgress(const QString &text);
    void installFinished(bool ok, const QString &message);
    void stateChanged();
    void urlChanged();
    void titleChanged();
    void loadingChanged();
    void navChanged();
    void frameChanged();
    void scrollChanged();
    void loaded(const QString &url, const QString &title);   // a page finished loading and its frame is shown
    void focusInfo(const QVariantMap &info);                  // kind: "" | input | textarea | editable; type, value, label
    void failed(const QString &message);

private:
    enum State { Off, Starting, Ready };
    using Cb = std::function<void(const QJsonObject &result, const QString &err)>;
    void touch();
    bool needReady(bool restore);
    void startChromium();
    void pollVersion();
    void openTarget(const QString &wsUrl);
    void connected();
    void becameOff(const QString &why);
    int call(const QString &method, const QJsonObject &params = {}, Cb cb = {});
    void onMessage(const QString &text);
    void onEvent(const QString &method, const QJsonObject &p);
    void evalValue(const QString &expr, std::function<void(const QJsonValue &)> cb);
    void updateNav();
    void updateTitle();
    void scheduleSettle(int ms);
    void capture(std::function<void()> done = {});
    void applyIdentity();
    bool m_desktop = false;
    void watch();
    void watchTick(int gen);
    int m_watchGen = 0;
    void afterInput(int firstMs, bool checkFocus);
    void applyViewport();
    void setState(State s);
    void setLoading(bool l);
    void setUrl(const QString &u);
    // installer
    void inFail(const QString &msg);
    void inLookup(const QStringList &urls);
    void inDownload(const QString &url, const QString &sumUrl);
    void inUnpack(const QString &file);
    void runSh(const QString &cmd, std::function<void(bool ok, const QString &err)> done);
    QNetworkRequest req(const QString &u, int timeout = 30000) const;

    QString m_home, m_dir, m_runner, m_unit;
    CdpFrames *m_frames;
    QNetworkAccessManager m_nam;
    QWebSocket m_ws;
    State m_state = Off;
    int m_port = 0, m_id = 0, m_polls = 0;
    QHash<int, Cb> m_cbs;
    QList<std::function<void()>> m_waiting;                  // run when Chromium is ready
    QString m_url, m_title, m_mainFrame, m_chromeVer;
    QList<std::function<void()>> m_capDone;
    bool m_loading = false, m_loadFired = false, m_canBack = false, m_canFwd = false, m_restore = false;
    bool m_capBusy = false, m_capAgain = false, m_tapFocus = false, m_hasFrame = false;
    int m_frameNo = 0, m_scrollY = 0, m_scrollMax = 0, m_vw = 858, m_vh = 1000, m_inputGen = 0;
    quint64 m_hash = 0;
    QTimer m_settle, m_fallback, m_idle;
    // installer state
    bool m_installBusy = false;
};
