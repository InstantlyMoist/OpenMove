#pragma once
// Bluetooth: the Move has a Bluetooth radio (NXP IW61x, the Wi-Fi chip) that the stock software leaves off
// (its driver, btnxpuart, is blacklisted). This turns it on on request, talks to BlueZ (bluetoothd) over the
// system D-Bus, pairs keyboards, page turners, phones and headphones, and receives files (OBEX push from a
// phone) into the pictures folder. Off by default; the choice is bt.on in config.json.
#include <QObject>
#include <QVariantList>
#include <QTimer>
#include <QProcess>
#include <QDBusAbstractAdaptor>
#include <QDBusObjectPath>
#include <QDBusMessage>
#include <functional>
#include <QMap>
#include <QSet>
#include <QNetworkAccessManager>

class Bt;

// org.bluez.Agent1: BlueZ asks it what to do when a device pairs.
class BtAgent : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.bluez.Agent1")
public:
    BtAgent(QObject *obj, Bt *bt) : QDBusAbstractAdaptor(obj), m_bt(bt) {}
public slots:
    void Release() {}
    QString RequestPinCode(const QDBusObjectPath &dev, const QDBusMessage &msg);
    void DisplayPinCode(const QDBusObjectPath &dev, const QString &pin);
    uint RequestPasskey(const QDBusObjectPath &dev, const QDBusMessage &msg);
    void DisplayPasskey(const QDBusObjectPath &dev, uint passkey, ushort entered);
    void RequestConfirmation(const QDBusObjectPath &dev, uint passkey, const QDBusMessage &msg);
    void RequestAuthorization(const QDBusObjectPath &dev, const QDBusMessage &msg);
    void AuthorizeService(const QDBusObjectPath &dev, const QString &uuid, const QDBusMessage &msg);
    void Cancel();
private:
    Bt *m_bt;
};

class Bt : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool available READ available CONSTANT)                  // the radio is there (device tree + driver)
    Q_PROPERTY(QString state READ state NOTIFY stateChanged)             // off, starting, on, stopping, error
    Q_PROPERTY(bool scanning READ scanning NOTIFY devicesChanged)
    Q_PROPERTY(bool discoverable READ discoverable NOTIFY devicesChanged)
    Q_PROPERTY(QVariantList devices READ devices NOTIFY devicesChanged)  // [{address, name, kind, paired, connected, rssi}]
    Q_PROPERTY(QString pairing READ pairing NOTIFY pairingChanged)       // address being paired or connected
    Q_PROPERTY(QString prompt READ prompt NOTIFY pairingChanged)         // e.g. "Type 123456 on the keyboard, then Enter"
    Q_PROPERTY(QString message READ message NOTIFY messageChanged)       // last result or error, one line
    Q_PROPERTY(QString lastFile READ lastFile NOTIFY fileReceived)       // last file received from a phone
    Q_PROPERTY(bool audio READ audio NOTIFY audioChanged)                // the audio add-on is installed (audio-run.sh, bluealsa)
    Q_PROPERTY(bool audioBusy READ audioBusy NOTIFY audioChanged)        // downloading / removing it
    Q_PROPERTY(QString audioProgress READ audioProgress NOTIFY audioChanged)
public:
    explicit Bt(const QString &home, QObject *parent = nullptr);
    ~Bt() override;
    bool available() const { return m_available; }
    QString state() const { return m_state; }
    bool scanning() const { return m_scanning; }
    bool discoverable() const { return m_discoverable; }
    QVariantList devices() const { return m_devices; }
    QString pairing() const { return m_pairing; }
    QString prompt() const { return m_prompt; }
    QString message() const { return m_message; }
    QString lastFile() const { return m_lastFile; }
    bool audio() const { return !audioDir().isEmpty(); }
    Q_INVOKABLE void say(const QString &text);
    QString audioScript() const;
    bool audioBusy() const { return m_audioBusy; }
    QString audioProgress() const { return m_audioProgress; }
    Q_INVOKABLE void installAudio();   // download the add-on from the OpenMove release (~55 MB) into <home>/audio
    Q_INVOKABLE void removeAudio();   // audio-run.sh of the installed add-on   // speak through the connected headphones/speaker (audio add-on)

    Q_INVOKABLE void setOn(bool on);
    Q_INVOKABLE void scan(bool on);
    Q_INVOKABLE void setDiscoverable(bool on);   // visible to phones for 3 minutes (they can pair and send pictures)
    Q_INVOKABLE void pair(const QString &address);   // pair, trust, connect
    Q_INVOKABLE void connectDevice(const QString &address);
    Q_INVOKABLE void disconnectDevice(const QString &address);
    Q_INVOKABLE void forget(const QString &address);

    // for the agent
    bool acceptsPairing() const { return !m_pairing.isEmpty() || m_discoverable; }
    void showPrompt(const QString &devPath, const QString &text);
    void clearPrompt();
    QString nameOf(const QString &devPath) const;
    QString pictures() const { return m_home + "/pictures"; }

signals:
    void audioChanged();
    void stateChanged();
    void devicesChanged();
    void pairingChanged();
    void messageChanged();
    void fileReceived(const QString &path);

private slots:
    void onBusSignal();
    void refresh();

private:
    void setState(const QString &s);
    void setMessage(const QString &m);
    void powerOn(int tries, int gen);
    void finishStart();
    int m_powerGen = 0;
    void afterStart();           // bluetoothd is up: power on, agent, signals, obexd
    QString audioDir() const;
    void audioCmd(const QStringList &args, std::function<void(int, QString)> done = nullptr);
    void startObex();
    void stopObex();
    QString pathOf(const QString &address) const;
    void call(const QString &path, const QString &iface, const QString &method, const QString &okText,
              std::function<void()> then = nullptr, int timeoutMs = 40000);
    void setProp(const QString &path, const QString &iface, const QString &name, const QVariant &v);

    QString m_home;
    bool m_available = false;
    QString m_state = "off";
    bool m_scanning = false, m_discoverable = false;
    QVariantList m_devices;
    QString m_pairing, m_prompt, m_message, m_lastFile;
    QString m_adapter;           // /org/bluez/hci0
    bool m_signalsHooked = false, m_agentRegistered = false;
    QTimer m_refresh, m_wait;
    int m_waitTries = 0;
    bool m_retried = false;
    int m_audioLinked = -1;
    bool m_audioBusy = false;
    QString m_audioProgress;
    QNetworkAccessManager *m_nam = nullptr;
    void audioLookup(const QStringList &urls);
    void audioDownload(const QString &url, const QString &sumUrl);
    void audioFail(const QString &msg);
    void audioSay(const QString &msg) { m_audioProgress = msg; emit audioChanged(); }
    QStringList m_audioConnected;          // headphones connected right now
    QMap<QString, qint64> m_audioRepaired; // when we last reconnected them (at most once a minute)
    void checkAudioLink(const QString &address);        // headphones connected: the chip's power saving is off meanwhile
    QProcess *m_obex = nullptr;
    QStringList m_seenFiles;
    QSet<QString> m_pendingFiles;
    void watchFile(const QString &name, qint64 prev, int tries);
};
