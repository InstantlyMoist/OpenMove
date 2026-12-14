// rmshell backend: device state + actions exposed to QML as `sys`.
#pragma once
#include <QObject>
#include <QVariantList>
#include <QSocketNotifier>
#include <QString>
#include <QDateTime>
#include <QTimer>
#include <QNetworkAccessManager>
#include <QNetworkReply>

class Sys : public QObject {
    Q_OBJECT
    Q_PROPERTY(int battery READ battery NOTIFY statusChanged)
    Q_PROPERTY(bool charging READ charging NOTIFY statusChanged)
    // the Marker's battery, read from the pen-holder charger (NFC); -1 = never seen. Docked = on the holder now.
    Q_PROPERTY(int marker READ marker NOTIFY markerChanged)
    Q_PROPERTY(bool markerDocked READ markerDocked NOTIFY markerChanged)
    Q_PROPERTY(bool markerCharging READ markerCharging NOTIFY markerChanged)
    Q_PROPERTY(QString markerSeen READ markerSeen NOTIFY markerChanged)   // when the level was last read, e.g. "14:20" or "3 Dec"
    Q_PROPERTY(QString network READ network NOTIFY statusChanged)
    Q_PROPERTY(QString wifiName READ wifiName NOTIFY statusChanged)   // the Wi-Fi network you're on ("" if none)
    Q_PROPERTY(int light READ light WRITE setLight NOTIFY lightChanged)
    Q_PROPERTY(QVariantList headlines READ headlines NOTIFY headlinesChanged)
    Q_PROPERTY(QString newsUpdated READ newsUpdated NOTIFY headlinesChanged)
    Q_PROPERTY(bool lidClosed READ lidClosed NOTIFY lidChanged)       // folio cover closed (hall sensor SW_LID)
    Q_PROPERTY(QVariantMap config READ config NOTIFY configChanged)   // /home/root/rmshell/config.json merged over defaults
public:
    explicit Sys(QObject *parent = nullptr);

    void readBattery();
    int battery() const { return m_battery; }
    bool charging() const { return m_charging; }
    int marker() const { return m_marker; }
    bool markerDocked() const { return m_markerDocked; }
    bool markerCharging() const { return m_markerCharging; }
    QString markerSeen() const;
    QString network() const { return m_network; }
    QString wifiName() const { return m_wifiName; }
    int light() const;                  // 0..100 %
    void setLight(int pct);
    QVariantList headlines() const { return m_headlines; }
    QVariantMap config() const { return m_config; }
    Q_INVOKABLE bool penEchoing() const;          // true while the pen draws a stroke straight to the panel (set before the press reaches QML)
    Q_INVOKABLE void setPenEcho(qreal x, qreal y, qreal w, qreal h);   // fast pen ink area (0 size = off)
    Q_INVOKABLE void releasePenEcho(qreal x, qreal y, qreal w, qreal h); // turn it off only if it's still this area
    Q_INVOKABLE void setConfig(const QVariantMap &c);   // save config.json (and TZ for the next start)
    static QVariantMap loadConfig();
    QString newsUpdated() const { return m_newsUpdated; }

    Q_INVOKABLE void pollBattery();     // re-read only the battery (low-battery warning)
    Q_INVOKABLE void refresh();         // re-read battery/network/headlines
    Q_INVOKABLE void openNotebooks();   // hand the screen to xochitl
    // newest xochitl documents (not folders, not trashed): [{id, name, lastOpened (ms), pages, type, thumb}]
    Q_INVOKABLE QVariantList recentDocuments(int n) const;
    Q_INVOKABLE void openDocument(const QString &id);   // set xochitl's LastOpen to id, then hand over the screen
    Q_INVOKABLE void suspend();         // waits for the display PMIC, retries until the tablet really sleeps
    Q_INVOKABLE void cancelSuspend();
    void noteInput() { m_lastInput = QDateTime::currentMSecsSinceEpoch(); }   // Bluetooth keyboards, mice, page turners
    Q_INVOKABLE int idleSeconds() const;   // seconds since the last touch, pen or button event
    bool lidClosed() const { return m_lidClosed; }
    // Plain-text config files other than config.json, for the Settings app. Only these are allowed:
    // "feeds.conf" (rmnews sources), "feeds/<pack>.conf" (read only), "p2000.conf", "ai.conf".
    Q_INVOKABLE QString readConfigFile(const QString &name) const;
    Q_INVOKABLE bool writeConfigFile(const QString &name, const QString &text);
    Q_INVOKABLE QStringList feedPresets() const;
    Q_INVOKABLE bool restartService(const QString &name);   // any unit ("rmp2000", "wifi-switch", "x.timer"); false if it could not be asked
    Q_INVOKABLE QVariantList dataFiles() const;              // [{name, size, modified}] in /home/root/rmshell/data
    Q_INVOKABLE bool removeData(const QString &name);        // delete one app's saved data (data/<name>.json)
    Q_INVOKABLE bool wifiEnabled() const;   // nmcli radio wifi
    Q_INVOKABLE void setWifi(bool on);   // pack names in /home/root/rmnews/feeds   // woke up (or changed our mind) before it happened
    Q_INVOKABLE void reboot();
    Q_INVOKABLE void restartLauncher();   // e.g. after a time zone change
    Q_INVOKABLE void poweroff();
    Q_INVOKABLE void refreshNews();     // start rmnews.service now
    Q_INVOKABLE QVariantMap systemInfo() const;
    // a short problem report (versions, restarts, recent warnings and errors from the launcher's log, with addresses
    // removed) -> {text, url}: url opens a pre-filled GitHub issue, short enough for a QR code. Nothing is sent.
    Q_INVOKABLE QVariantMap problemReport() const;
    Q_INVOKABLE bool cpuFast() const;   // performance governor (flag file + live)
    Q_INVOKABLE void setCpuFast(bool on);
    Q_INVOKABLE bool fileExists(const QString &urlOrPath) const;
    Q_INVOKABLE QString readSys(const QString &path) const;         // read-only, /sys/ only (sensors)
    Q_INVOKABLE QString readData(const QString &name) const;          // app data: /home/root/rmshell/data/<name>.json
    Q_INVOKABLE double penPressure() const;   // the pen's pressure 0..1 (0 when lifted), -1 when there is no pen with pressure (the VM)
    Q_INVOKABLE QString wordList() const;    // one word per line: data/words.json if the user put one there, else the bundled list
    Q_INVOKABLE void writeData(const QString &name, const QString &text);
    Q_INVOKABLE QString timeIn(const QString &tz, const QString &fmt) const;   // current time in an IANA zone
    Q_INVOKABLE int tzOffsetMinutes(const QString &tz) const;          // zone offset minus local offset
    Q_INVOKABLE int dayShift(const QString &tz) const;                 // -1 yesterday, 0 today, +1 tomorrow
    // ask GitHub for the latest release -> updateInfo({latest,current,notes,url,newer,test} or {error});
    // with a name, the test build released as tag test-<name> (scripts/test-build.sh) instead
    Q_INVOKABLE void checkUpdate(const QString &testName = QString());
    Q_INVOKABLE void installUpdate();   // download + verify + unpack the release found by checkUpdate, then run its self-update.sh
    Q_INVOKABLE bool bootToLauncher() const;
    Q_INVOKABLE void setBootToLauncher(bool on);

signals:
    void configChanged();
    void lidChanged();
    void statusChanged();
    void markerChanged();
    void wifiChanged();
    void lightChanged();
    void headlinesChanged();
    void powerPressed();
    void updateInfo(const QVariantMap &info);
    void updateProgress(const QString &text);
    void updateFailed(const QString &message);

private:
    void readHeadlines();
    void watchPowerKey();
    void applyWakeSources();
    void applyTelemetry();
    int m_telemetryApplied = -1;
    void scheduleSuspend();
    void trySuspend();
    bool m_sleepWanted = false;
    int m_sleepTries = 0;
    int m_sleepGen = 0;
    bool m_lidClosed = false;
    int m_lightBeforeSleep = -1;
    qint64 m_lastInput = 0;
    QString m_lightDir;
    int m_lightMax = 0;
    int m_battery = -1;
    bool m_charging = false;
    int m_marker = -1;
    bool m_markerDocked = false, m_markerCharging = false;
    QTimer *m_markerTimer = nullptr;
    mutable int m_wifi = -1;
    mutable bool m_wifiPolling = false;
    void pollWifi() const;
    qint64 m_markerFastUntil = 0;
    QDateTime m_markerWhen;
    void readMarker();
    QString m_network;
    QString m_wifiName;
    QVariantList m_headlines;
    QVariantMap m_config = loadConfig();
    QString m_newsUpdated;
    QList<QSocketNotifier *> m_keyNotifiers;
    QNetworkAccessManager *m_nam = nullptr;
    QString m_updVersion, m_updUrl, m_updSumUrl;
    bool m_updBusy = false;
    void updFail(const QString &msg);
    QString netError(QNetworkReply *r) const;
};
