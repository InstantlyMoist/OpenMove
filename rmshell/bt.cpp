#include "bt.h"
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDBusMetaType>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusArgument>
#include <QDir>
#include <QFileInfo>
#include <QFileSystemWatcher>
#include <QRandomGenerator>
#include <algorithm>
#include <QThread>
#include <QDateTime>
#include <QDBusServiceWatcher>
#include <QNetworkReply>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QCryptographicHash>
#include <QStorageInfo>
#include <QProcess>
#include <memory>
#include <QRegularExpression>
#ifndef OPENMOVE_VERSION
#define OPENMOVE_VERSION "dev"
#endif

typedef QMap<QString, QVariantMap> BtIfaces;
typedef QMap<QDBusObjectPath, BtIfaces> BtObjects;
Q_DECLARE_METATYPE(BtIfaces)
Q_DECLARE_METATYPE(BtObjects)

static const char *BLUEZ = "org.bluez";
static const char *AGENT_PATH = "/org/openmove/agent";

// Turning it on: load the driver (blacklisted on the stock system, so only on request), let bluetoothd
// handle classic keyboards in userspace (the kernel has uhid but no hidp), and start bluetoothd.
// /etc is a tmpfs overlay, so input.conf is written each time.
static const char *START_SH = R"SH(
lsmod | grep -q '^btnxpuart' || { modprobe btnxpuart || exit 3; sleep 3; }   # firmware download takes ~2 s
for p in $(pidof obexd); do kill $p; done   # a stale one (crash) holds the bus name
mkdir -p /etc/bluetooth && chmod 555 /etc/bluetooth   # bluetoothd wants 555, else "Failed to set default system config"
want="$(printf '[General]\nUserspaceHID=true\nIdleTimeout=0')"
[ "$(cat /etc/bluetooth/input.conf 2>/dev/null)" != "$want" ] && printf '%s\n' "$want" > /etc/bluetooth/input.conf
# always a fresh bluetoothd: one that saw the controller while it was still loading firmware keeps a
# half-set-up adapter (no name, discovery that finds nothing)
systemctl restart bluetooth
)SH";
// Off only powers the radio down: unloading the driver and loading it again races with bluetoothd
// ("Invalid Index", adapter stuck unpowered). The driver stays loaded until the next reboot.

static bool radioPresent() {
    if (QDir("/sys/class/bluetooth").exists() && !QDir("/sys/class/bluetooth").entryList(QDir::Dirs | QDir::NoDotAndDotDot | QDir::System).isEmpty()) return true;
    // device tree: a serial port with a bluetooth child (soc@0/bus@*/serial@*/bluetooth)
    QDir soc("/sys/firmware/devicetree/base/soc@0");
    for (const QString &bus : soc.entryList({"bus@*"}, QDir::Dirs))
        for (const QString &ser : QDir(soc.filePath(bus)).entryList({"serial@*"}, QDir::Dirs))
            if (QFileInfo::exists(soc.filePath(bus + "/" + ser + "/bluetooth/compatible"))) return true;
    return false;
}

Bt::Bt(const QString &home, QObject *parent) : QObject(parent), m_home(home) {
    qDBusRegisterMetaType<BtIfaces>();
    qDBusRegisterMetaType<BtObjects>();
    m_available = radioPresent();
    m_refresh.setSingleShot(true);
    m_refresh.setInterval(400);
    connect(&m_refresh, &QTimer::timeout, this, &Bt::refresh);
    // bluetoothd restarted under us (by hand, a crash): its agent and adapter are gone; set them up again
    auto *sw = new QDBusServiceWatcher(BLUEZ, QDBusConnection::systemBus(),
                                       QDBusServiceWatcher::WatchForRegistration | QDBusServiceWatcher::WatchForUnregistration, this);
    connect(sw, &QDBusServiceWatcher::serviceUnregistered, this, [this]() { m_adapter.clear(); m_scanning = false; });
    connect(sw, &QDBusServiceWatcher::serviceRegistered, this, [this]() {
        if (m_state == "on") { fprintf(stderr, "[rmshell] bt: bluetoothd restarted, setting up again\n"); m_waitTries = 0; m_wait.start(); }
    });
    m_wait.setInterval(500);
    connect(&m_wait, &QTimer::timeout, this, [this]() {
        refresh();
        if (!m_adapter.isEmpty()) { m_wait.stop(); afterStart(); return; }
        if (++m_waitTries > 40) { m_wait.stop(); setState("error"); setMessage("Bluetooth didn't start (no adapter after 20 s)"); }
    });
    QDir().mkpath(pictures());
    auto *w = new QFileSystemWatcher(QStringList{pictures()}, this);
    m_seenFiles = QDir(pictures()).entryList(QDir::Files);
    connect(w, &QFileSystemWatcher::directoryChanged, this, [this]() {
        const QStringList now = QDir(pictures()).entryList(QDir::Files);
        for (const QString &f : now)
            if (!m_seenFiles.contains(f) && !m_pendingFiles.contains(f) && m_state == "on" && m_obex) { m_pendingFiles << f; watchFile(f, -1, 0); }
        m_seenFiles = now;
        for (const QString &f : m_pendingFiles) m_seenFiles.removeAll(f);      // not announced yet: the transfer may still be running
    });
}

Bt::~Bt() { stopObex(); }

// obexd creates the file when a transfer starts: announce it once its size has stopped changing
void Bt::watchFile(const QString &name, qint64 prev, int tries) {
    QTimer::singleShot(1500, this, [this, name, prev, tries]() {
        const QFileInfo fi(pictures() + "/" + name);
        if (!fi.exists()) { m_pendingFiles.remove(name); return; }
        const qint64 sz = fi.size();
        if ((sz > 0 && sz == prev) || tries >= 80) {
            m_pendingFiles.remove(name);
            m_seenFiles << name;
            if (sz > 0) { m_lastFile = name; emit fileReceived(pictures() + "/" + name); }
            return;
        }
        watchFile(name, sz, tries + 1);
    });
}

void Bt::setState(const QString &s) { if (m_state != s) { m_state = s; emit stateChanged(); } }
void Bt::setMessage(const QString &m) { m_message = m; emit messageChanged(); }

void Bt::setOn(bool on) {
    if (!m_available) { setMessage("This tablet has no Bluetooth radio"); return; }
    if (on && (m_state == "on" || m_state == "starting")) return;
    if (on && m_state == "error") m_state = "off";
    if (!on && (m_state == "off" || m_state == "stopping")) return;
    if (on) {
        setState("starting");
        setMessage("");
        auto *p = new QProcess(this);
        connect(p, &QProcess::finished, this, [this, p](int code) {
            p->deleteLater();
            if (m_state != "starting") return;   // turned off again while the driver loaded
            if (code != 0) { setState("error"); setMessage("Couldn't load the Bluetooth driver"); return; }
            m_waitTries = 0;
            m_wait.start();
        });
        p->start("/bin/sh", {"-c", START_SH});
    } else {
        setState("stopping");
        m_wait.stop();
        stopObex();
        if (audio()) audioCmd({"stop"});
        const int gen = ++m_powerGen;
        const bool hadAdapter = !m_adapter.isEmpty();
        if (hadAdapter) {
            if (m_scanning) call(m_adapter, "org.bluez.Adapter1", "StopDiscovery", QString(), nullptr, 3000);
            QDBusMessage m = QDBusMessage::createMethodCall(BLUEZ, m_adapter, "org.freedesktop.DBus.Properties", "Set");
            m << QString("org.bluez.Adapter1") << QString("Powered") << QVariant::fromValue(QDBusVariant(false));
            auto *w = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(m, 8000), this);
            connect(w, &QDBusPendingCallWatcher::finished, this, [this, w, gen]() {
                w->deleteLater();
                if (gen == m_powerGen && m_state == "stopping") setState("off");
            });
        }
        m_scanning = m_discoverable = false;
        m_devices.clear(); emit devicesChanged();
        if (!hadAdapter) setState("off");
    }
}

void Bt::afterStart() {
    QDBusConnection bus = QDBusConnection::systemBus();
    if (!m_signalsHooked) {
        // any change below org.bluez: re-read the object tree (debounced)
        bus.connect(BLUEZ, QString(), "org.freedesktop.DBus.Properties", "PropertiesChanged", this, SLOT(onBusSignal()));
        bus.connect(BLUEZ, "/", "org.freedesktop.DBus.ObjectManager", "InterfacesAdded", this, SLOT(onBusSignal()));
        bus.connect(BLUEZ, "/", "org.freedesktop.DBus.ObjectManager", "InterfacesRemoved", this, SLOT(onBusSignal()));
        auto *obj = new QObject(this);
        new BtAgent(obj, this);
        bus.registerObject(AGENT_PATH, obj);
        m_signalsHooked = true;
    }
    // power on and wait for it, so Search works right away; a controller still busy with its firmware
    // answers "Invalid Index": try a few times, and as a last resort restart bluetoothd once
    powerOn(0, ++m_powerGen);
}

void Bt::powerOn(int tries, int gen) {
    if (gen != m_powerGen || (m_state != "starting" && m_state != "on")) return;
    QDBusMessage m = QDBusMessage::createMethodCall(BLUEZ, m_adapter, "org.freedesktop.DBus.Properties", "Set");
    m << QString("org.bluez.Adapter1") << QString("Powered") << QVariant::fromValue(QDBusVariant(true));
    auto *w = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(m, 8000), this);
    connect(w, &QDBusPendingCallWatcher::finished, this, [this, w, tries, gen]() {
        w->deleteLater();
        if (gen != m_powerGen || (m_state != "starting" && m_state != "on")) return;
        const QDBusPendingReply<> r = *w;
        if (!r.isError()) { finishStart(); return; }
        fprintf(stderr, "[rmshell] bt: power on: %s\n", qPrintable(r.error().message()));
        if (tries + 1 < 6) { QTimer::singleShot(1500, this, [this, tries, gen]() { powerOn(tries + 1, gen); }); return; }
        if (!m_retried) {
            m_retried = true;
            fprintf(stderr, "[rmshell] bt: restarting bluetoothd\n");
            auto *p = new QProcess(this);
            connect(p, &QProcess::finished, this, [this, p, gen]() {
                p->deleteLater();
                if (gen != m_powerGen) return;
                m_adapter.clear(); m_waitTries = 0; m_wait.start();
            });
            p->start("/bin/systemctl", {"restart", "bluetooth"});
            return;
        }
        setState("error"); setMessage("Bluetooth didn't switch on. Turn it off and on again, or restart the tablet.");
    });
}

void Bt::finishStart() {
    QDBusConnection bus = QDBusConnection::systemBus();
    m_retried = false;
    setProp(m_adapter, "org.bluez.Adapter1", "Alias", QString("reMarkable Move"));
    setProp(m_adapter, "org.bluez.Adapter1", "Pairable", true);
    QDBusInterface am(BLUEZ, "/org/bluez", "org.bluez.AgentManager1", bus);
    am.call("UnregisterAgent", QVariant::fromValue(QDBusObjectPath(AGENT_PATH)));
    QDBusMessage r = am.call("RegisterAgent", QVariant::fromValue(QDBusObjectPath(AGENT_PATH)), QString("KeyboardDisplay"));
    if (r.type() == QDBusMessage::ErrorMessage) fprintf(stderr, "[rmshell] bt: agent: %s\n", qPrintable(r.errorMessage()));
    am.call("RequestDefaultAgent", QVariant::fromValue(QDBusObjectPath(AGENT_PATH)));
    m_agentRegistered = true;
    startObex();
    if (audio()) audioCmd({"start"});   // bluealsa: must be up before headphones connect
    setState("on");
    refresh();
    // paired devices that were connected before (keyboards, page turners) reconnect by themselves when they wake up;
    // nudge the ones that don't
    for (const QVariant &v : m_devices) {
        const QVariantMap d = v.toMap();
        if (d.value("paired").toBool() && !d.value("connected").toBool() && d.value("kind") != "phone")
            QDBusConnection::systemBus().asyncCall(QDBusMessage::createMethodCall(BLUEZ, pathOf(d.value("address").toString()), "org.bluez.Device1", "Connect"), 15000);
    }
}

// Receiving files from a phone (OBEX Object Push): obexd on the system bus saves into the pictures folder.
void Bt::startObex() {
    if (m_obex) return;
    m_obex = new QProcess(this);
    m_obex->setProcessChannelMode(QProcess::ForwardedErrorChannel);
    connect(m_obex, &QProcess::finished, this, [this](int code) {
        fprintf(stderr, "[rmshell] bt: obexd ended (%d)\n", code);
        if (m_obex) { m_obex->deleteLater(); m_obex = nullptr; }
    });
    m_obex->start("/usr/libexec/bluetooth/obexd", {"-s", "-n", "-a", "-r", pictures()});
}
void Bt::stopObex() {
    if (!m_obex) return;
    QProcess *p = m_obex; m_obex = nullptr;
    p->disconnect(this);
    p->terminate();
    if (!p->waitForFinished(2000)) p->kill();
    p->deleteLater();
}

// Bluetooth audio add-on: a small Debian rootfs with bluealsa + espeak-ng (scripts/build-audio-rootfs.sh),
// run by audio-run.sh. Installed in <home>/audio; /home/root/omaudio-test is a development copy.
QString Bt::audioDir() const {
    for (const QString &d : {m_home + "/audio", QString("/home/root/omaudio-test")})
        if (QFileInfo::exists(d + "/rootfs/usr/bin/bluealsa") || QFileInfo::exists(d + "/rootfs/usr/bin/bluealsad")) return d;
    return QString();
}
// Headphones that reconnect by themselves sometimes come up without an audio channel (bluealsa: "Transport already
// configured ... Couldn't select codec"). A reconnect started from this side works, so do that once.
void Bt::checkAudioLink(const QString &address) {
    if (!m_audioConnected.contains(address) || m_state != "on") return;
    audioCmd({"status"}, [this, address](int, const QString &out) {
        if (out.contains(address, Qt::CaseInsensitive) || !m_audioConnected.contains(address)) return;
        const qint64 now = QDateTime::currentMSecsSinceEpoch();
        if (now - m_audioRepaired.value(address) < 20000) return;
        m_audioRepaired[address] = now;
        fprintf(stderr, "[rmshell] bt: %s has no audio channel, reconnecting\n", qPrintable(address));
        // only the audio profile: a full disconnect/connect hits the same race again, the profile alone works
        const QString path = pathOf(address);
        const QString sink = "0000110b-0000-1000-8000-00805f9b34fb";
        QDBusMessage off = QDBusMessage::createMethodCall(BLUEZ, path, "org.bluez.Device1", "DisconnectProfile");
        off << sink;
        QDBusConnection::systemBus().asyncCall(off, 10000);
        QTimer::singleShot(3000, this, [path, sink]() {
            QDBusMessage on = QDBusMessage::createMethodCall(BLUEZ, path, "org.bluez.Device1", "ConnectProfile");
            on << sink;
            QDBusConnection::systemBus().asyncCall(on, 20000);
        });
    });
}

QString Bt::audioScript() const {
    const QString d = audioDir();
    return QFileInfo::exists(d + "/audio-run.sh") ? d + "/audio-run.sh" : m_home + "/audio-run.sh";
}
void Bt::audioCmd(const QStringList &args, std::function<void(int, QString)> done) {
    const QString d = audioDir();
    if (d.isEmpty()) return;
    const QString script = audioScript();
    auto *p = new QProcess(this);
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    env.insert("OM_AUDIO", d);
    p->setProcessEnvironment(env);
    p->setProcessChannelMode(QProcess::MergedChannels);
    connect(p, &QProcess::finished, this, [p, done](int code) {
        const QString out = QString::fromUtf8(p->readAll()).trimmed();
        p->deleteLater();
        if (done) done(code, out);
    });
    p->start("/bin/sh", QStringList{script} + args);
}
void Bt::say(const QString &text) {
    if (!audio()) { setMessage("The audio add-on isn't installed"); return; }
    setMessage("Playing…");
    audioCmd({"say", text}, [this](int code, const QString &out) {
        if (code == 0) setMessage("Played. Did you hear it?");
        else if (code == 3) setMessage(out.contains("not running") ? "Couldn't play: audio didn't start; turn Bluetooth off and on" : "Couldn't play: connect headphones or a speaker first");
        else setMessage("Couldn't play: " + out.section('\n', -1));
    });
}

void Bt::onBusSignal() { if (!m_refresh.isActive()) m_refresh.start(); }

static QString kindOf(const QVariantMap &d) {
    const QString icon = d.value("Icon").toString();
    if (icon.startsWith("input-keyboard")) return "keyboard";
    if (icon.startsWith("input-mouse") || icon.startsWith("input-tablet")) return "mouse";
    if (icon.startsWith("input-gaming")) return "gamepad";
    if (icon.startsWith("audio") || icon.startsWith("multimedia")) return "audio";
    if (icon.startsWith("phone")) return "phone";
    if (icon.startsWith("computer")) return "computer";
    const uint cls = d.value("Class").toUInt(), major = (cls >> 8) & 0x1f;
    if (major == 5) return "keyboard";      // peripheral (keyboards, remotes, page turners)
    if (major == 4) return "audio";
    if (major == 2) return "phone";
    if (major == 1) return "computer";
    const QStringList uuids = d.value("UUIDs").toStringList();
    for (const QString &u : uuids) {
        if (u.startsWith("00001812") || u.startsWith("00001124")) return "keyboard";   // HID over GATT / HID
        if (u.startsWith("0000110b") || u.startsWith("0000111e")) return "audio";      // A2DP sink / handsfree
    }
    return "other";
}

void Bt::refresh() {
    QDBusMessage m = QDBusMessage::createMethodCall(BLUEZ, "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects");
    QDBusReply<BtObjects> r = QDBusConnection::systemBus().call(m, QDBus::Block, 3000);
    if (!r.isValid()) { m_adapter.clear(); return; }
    const BtObjects objs = r.value();
    const bool wasScanning = m_scanning, wasDiscoverable = m_discoverable;
    QVariantList list;
    QString adapter;
    for (auto it = objs.constBegin(); it != objs.constEnd(); ++it) {
        if (it.value().contains("org.bluez.Adapter1") && adapter.isEmpty()) {
            adapter = it.key().path();
            const QVariantMap a = it.value().value("org.bluez.Adapter1");
            m_scanning = a.value("Discovering").toBool();
            m_discoverable = a.value("Discoverable").toBool();
        }
        if (!it.value().contains("org.bluez.Device1")) continue;
        const QVariantMap d = it.value().value("org.bluez.Device1");
        const bool paired = d.value("Paired").toBool() || d.value("Bonded").toBool();
        const QString addr = d.value("Address").toString();
        QString name = d.value("Name").toString();
        if (name.isEmpty() && !paired) continue;          // nameless beacons nearby: not useful to show
        if (name.isEmpty()) name = d.value("Alias").toString();
        list << QVariantMap{{"address", addr}, {"name", name}, {"kind", kindOf(d)}, {"paired", paired},
                            {"connected", d.value("Connected").toBool()},
                            {"rssi", d.contains("RSSI") ? d.value("RSSI").toInt() / 10 : -999}};   // coarse: signal jitter must not rebuild the list
    }
    std::sort(list.begin(), list.end(), [](const QVariant &a, const QVariant &b) {
        const QVariantMap x = a.toMap(), y = b.toMap();
        auto rank = [](const QVariantMap &d) { return d.value("connected").toBool() ? 0 : d.value("paired").toBool() ? 1 : 2; };
        if (rank(x) != rank(y)) return rank(x) < rank(y);
        if (rank(x) == 2 && x.value("rssi") != y.value("rssi")) return x.value("rssi").toInt() > y.value("rssi").toInt();
        return x.value("name").toString().compare(y.value("name").toString(), Qt::CaseInsensitive) < 0;
    });
    m_adapter = adapter;
    bool changed = m_scanning != wasScanning || m_discoverable != wasDiscoverable;
    if (list != m_devices) { m_devices = list; changed = true; }
    // The controller's power saving (btnxpuart sleeps the UART link between packets) loses A2DP start requests
    // ("No reply to Start request") and the headphones drop. Off while headphones are connected, on otherwise.
    // HCI vendor command 0xfc23: 0x03 = power save off, 0x02 = on (the driver handles it).
    int linked = 0;
    QStringList audioNow;
    for (const QVariant &v : list) { const QVariantMap d = v.toMap(); if (d.value("connected").toBool() && d.value("kind") == "audio") { linked = 1; audioNow << d.value("address").toString(); } }
    for (const QString &a : audioNow)
        if (!m_audioConnected.contains(a) && audio())      // the broken channel collapses ~8 s after connecting: look twice
            for (int ms : {15000, 30000}) QTimer::singleShot(ms, this, [this, a]() { checkAudioLink(a); });
    m_audioConnected = audioNow;
    if (!adapter.isEmpty() && linked != m_audioLinked) {
        m_audioLinked = linked;
        QProcess::startDetached("/usr/bin/hcitool", {"-i", "hci0", "cmd", "0x3f", "0x023", linked ? "0x03" : "0x02"});
        fprintf(stderr, "[rmshell] bt: controller power save %s\n", linked ? "off (headphones)" : "on");
    }
    if (changed) emit devicesChanged();
}

QString Bt::pathOf(const QString &address) const {
    return m_adapter + "/dev_" + QString(address).replace(':', '_');
}
QString Bt::nameOf(const QString &devPath) const {
    for (const QVariant &v : m_devices) {
        const QVariantMap d = v.toMap();
        if (pathOf(d.value("address").toString()) == devPath) return d.value("name").toString();
    }
    return "the device";
}

void Bt::setProp(const QString &path, const QString &iface, const QString &name, const QVariant &v) {
    QDBusMessage m = QDBusMessage::createMethodCall(BLUEZ, path, "org.freedesktop.DBus.Properties", "Set");
    m << iface << name << QVariant::fromValue(QDBusVariant(v));
    QDBusConnection::systemBus().asyncCall(m, 5000);
}

static QString shortError(const QString &name, const QString &text) {
    if (name.endsWith("AuthenticationFailed") || name.endsWith("AuthenticationRejected")) return "the code was wrong or refused";
    if (name.endsWith("AuthenticationTimeout") || name.endsWith("AuthenticationCanceled")) return "it timed out; try again";
    if (name.endsWith("ConnectionAttemptFailed") || (name.endsWith("Failed") && text.contains("Page Timeout"))) return "it didn't answer; is it on and in pairing mode?";
    if (name.endsWith("InProgress")) return "already busy";
    if (name.endsWith("NotReady")) return "Bluetooth isn't ready yet";
    return text.isEmpty() ? name.section('.', -1) : text;
}

void Bt::call(const QString &path, const QString &iface, const QString &method, const QString &okText,
              std::function<void()> then, int timeoutMs) {
    QDBusMessage m = QDBusMessage::createMethodCall(BLUEZ, path, iface, method);
    auto *w = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(m, timeoutMs), this);
    connect(w, &QDBusPendingCallWatcher::finished, this, [this, w, okText, then, method]() {
        w->deleteLater();
        QDBusPendingReply<> r = *w;
        const bool already = r.isError() && r.error().name().endsWith("AlreadyExists");
        if (r.isError() && !already) {
            m_pairing.clear(); clearPrompt();
            setMessage((method == "Pair" ? "Couldn't pair: " : method == "Connect" ? "Couldn't connect: " : "Failed: ")
                       + shortError(r.error().name(), r.error().message()));
            return;
        }
        if (!okText.isEmpty()) setMessage(okText);
        if (then) then(); else { m_pairing.clear(); clearPrompt(); }
        refresh();
    });
}

void Bt::scan(bool on) {
    if (m_adapter.isEmpty()) return;
    if (on) {
        QDBusMessage f = QDBusMessage::createMethodCall(BLUEZ, m_adapter, "org.bluez.Adapter1", "SetDiscoveryFilter");
        f << QVariantMap{{"Transport", QString("auto")}, {"DuplicateData", false}};
        QDBusConnection::systemBus().call(f, QDBus::Block, 2000);
    }
    call(m_adapter, "org.bluez.Adapter1", on ? "StartDiscovery" : "StopDiscovery", QString(), nullptr, 5000);
}

void Bt::setDiscoverable(bool on) {
    if (m_adapter.isEmpty()) return;
    setProp(m_adapter, "org.bluez.Adapter1", "DiscoverableTimeout", uint(180));
    setProp(m_adapter, "org.bluez.Adapter1", "Discoverable", on);
}

void Bt::pair(const QString &address) {
    if (m_adapter.isEmpty() || !m_pairing.isEmpty()) return;
    m_pairing = address; emit pairingChanged();
    setMessage("Pairing with " + nameOf(pathOf(address)) + "…");
    const QString path = pathOf(address);
    call(path, "org.bluez.Device1", "Pair", QString(), [this, path, address]() {
        setProp(path, "org.bluez.Device1", "Trusted", true);
        clearPrompt();
        setMessage("Paired. Connecting…");
        call(path, "org.bluez.Device1", "Connect", "Connected to " + nameOf(path));
    }, 60000);
    if (m_scanning) scan(false);   // discovery slows pairing down
}

void Bt::connectDevice(const QString &address) {
    if (m_adapter.isEmpty()) return;
    m_pairing = address; emit pairingChanged();
    setMessage("Connecting to " + nameOf(pathOf(address)) + "…");
    call(pathOf(address), "org.bluez.Device1", "Connect", "Connected to " + nameOf(pathOf(address)));
}
void Bt::disconnectDevice(const QString &address) {
    if (m_adapter.isEmpty()) return;
    call(pathOf(address), "org.bluez.Device1", "Disconnect", "Disconnected", nullptr, 10000);
}
void Bt::forget(const QString &address) {
    if (m_adapter.isEmpty()) return;
    QDBusMessage m = QDBusMessage::createMethodCall(BLUEZ, m_adapter, "org.bluez.Adapter1", "RemoveDevice");
    m << QVariant::fromValue(QDBusObjectPath(pathOf(address)));
    QDBusConnection::systemBus().call(m, QDBus::Block, 5000);
    setMessage("Forgot it");
    refresh();
}

void Bt::showPrompt(const QString &, const QString &text) { m_prompt = text; emit pairingChanged(); }
void Bt::clearPrompt() { if (!m_prompt.isEmpty()) { m_prompt.clear(); } emit pairingChanged(); }

// ── agent ───────────────────────────────────────────────────────────────────
static void reject(const QDBusMessage &msg) {
    msg.setDelayedReply(true);
    QDBusConnection::systemBus().send(msg.createErrorReply("org.bluez.Error.Rejected", "Rejected"));
}

QString BtAgent::RequestPinCode(const QDBusObjectPath &dev, const QDBusMessage &msg) {
    // older keyboards: we choose a PIN and the user types it on the keyboard
    if (!m_bt->acceptsPairing()) { reject(msg); return QString(); }
    const QString pin = QString::number(QRandomGenerator::global()->bounded(100000, 999999));
    m_bt->showPrompt(dev.path(), "Type " + pin + " on " + m_bt->nameOf(dev.path()) + ", then press Enter");
    return pin;
}
void BtAgent::DisplayPinCode(const QDBusObjectPath &dev, const QString &pin) {
    m_bt->showPrompt(dev.path(), "Type " + pin + " on " + m_bt->nameOf(dev.path()) + ", then press Enter");
}
uint BtAgent::RequestPasskey(const QDBusObjectPath &dev, const QDBusMessage &msg) {
    // the other side shows a code we would have to type: rare (we pair as the side with the display), refuse
    Q_UNUSED(dev); reject(msg); return 0;
}
void BtAgent::DisplayPasskey(const QDBusObjectPath &dev, uint passkey, ushort entered) {
    m_bt->showPrompt(dev.path(), "Type " + QString("%1").arg(passkey, 6, 10, QChar('0')) + " on " + m_bt->nameOf(dev.path())
                                 + ", then press Enter" + (entered ? QString("  (%1 typed)").arg(entered) : QString()));
}
void BtAgent::RequestConfirmation(const QDBusObjectPath &dev, uint passkey, const QDBusMessage &msg) {
    // phones: both sides show the same number; we accept while pairing or visible, the phone asks its user
    if (!m_bt->acceptsPairing()) { reject(msg); return; }
    m_bt->showPrompt(dev.path(), "Check that " + m_bt->nameOf(dev.path()) + " shows " + QString("%1").arg(passkey, 6, 10, QChar('0')) + " and accept it there");
}
void BtAgent::RequestAuthorization(const QDBusObjectPath &, const QDBusMessage &msg) {
    if (!m_bt->acceptsPairing()) reject(msg);
}
void BtAgent::AuthorizeService(const QDBusObjectPath &, const QString &, const QDBusMessage &) {}   // paired devices only reach this
void BtAgent::Cancel() { m_bt->clearPrompt(); }

// ── the audio add-on: an optional download (like Full-page browsing), from the release's openmove-audio-*.tar.gz ──
static QNetworkRequest dlReq(const QString &u, int timeout = 60000) {
    QNetworkRequest rq{QUrl(u)};
    rq.setRawHeader("User-Agent", "OpenMove");
    rq.setTransferTimeout(timeout);
    rq.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    return rq;
}

void Bt::audioFail(const QString &msg) {
    QDir(m_home + "/audio-dl").removeRecursively();
    QDir(m_home + "/audio.new").removeRecursively();
    m_audioBusy = false;
    audioSay(msg);
}

void Bt::installAudio() {
    if (m_audioBusy) return;
    if (!m_nam) m_nam = new QNetworkAccessManager(this);
    m_audioBusy = true;
    audioSay("Looking for the download…");
    const QString api = "https://api.github.com/repos/InstantlyMoist/OpenMove/releases/";
    QStringList urls;
    const QString v = QStringLiteral(OPENMOVE_VERSION);
    if (v != "dev") urls << api + "tags/v" + v;
    urls << api + "latest";
    audioLookup(urls);
}

void Bt::audioLookup(const QStringList &urls) {
    if (urls.isEmpty()) { audioFail("No audio download found for this version of OpenMove."); return; }
    QNetworkRequest rq = dlReq(urls.first(), 20000);
    rq.setRawHeader("Accept", "application/vnd.github+json");
    QNetworkReply *r = m_nam->get(rq);
    connect(r, &QNetworkReply::finished, this, [this, r, urls] {
        r->deleteLater();
        QString url, sum, sumName;
        if (r->error() == QNetworkReply::NoError) {
            const QJsonArray assets = QJsonDocument::fromJson(r->readAll()).object()["assets"].toArray();
            for (const QJsonValue &a : assets) {
                const QString n = a["name"].toString();
                if (n.startsWith("openmove-audio-") && (n.endsWith("-aarch64.tgz") || n.endsWith("-aarch64.tar.gz"))) { url = a["browser_download_url"].toString(); sumName = n + ".sha256"; }
            }
            for (const QJsonValue &a : assets) if (a["name"].toString() == sumName) sum = a["browser_download_url"].toString();
        } else if (urls.size() == 1) { audioFail("Couldn't reach GitHub: " + r->errorString()); return; }
        if (url.isEmpty() || sum.isEmpty()) audioLookup(urls.mid(1)); else audioDownload(url, sum);
    });
}

void Bt::audioDownload(const QString &url, const QString &sumUrl) {
    QDir(m_home + "/audio-dl").removeRecursively();
    QDir().mkpath(m_home + "/audio-dl");
    QNetworkReply *sr = m_nam->get(dlReq(sumUrl));
    connect(sr, &QNetworkReply::finished, this, [this, sr, url] {
        sr->deleteLater();
        if (sr->error() != QNetworkReply::NoError) { audioFail("Couldn't fetch the checksum: " + sr->errorString()); return; }
        const QString want = QString::fromUtf8(sr->readAll()).trimmed().split(QRegularExpression("\\s+")).value(0).toLower();
        if (want.size() != 64) { audioFail("The release has a broken checksum file."); return; }
        const QString file = m_home + "/audio-dl/audio.tar.gz";
        QNetworkReply *r = m_nam->get(dlReq(url));
        auto *f = new QFile(file, r);
        if (!f->open(QIODevice::WriteOnly)) { r->abort(); r->deleteLater(); audioFail("Can't write to " + m_home); return; }
        auto hash = std::make_shared<QCryptographicHash>(QCryptographicHash::Sha256);
        auto failed = std::make_shared<QString>();
        connect(r, &QNetworkReply::readyRead, this, [r, f, hash] { const QByteArray b = r->readAll(); hash->addData(b); f->write(b); });
        connect(r, &QNetworkReply::downloadProgress, this, [this, r, failed](qint64 got, qint64 total) {
            if (total > 0 && failed->isEmpty() && QStorageInfo(m_home).bytesAvailable() < total * 5) {
                *failed = "Not enough free space on the tablet (about 300 MB is needed).";
                r->abort();
                return;
            }
            audioSay(total > 0 ? QString("Downloading %1 of %2 MB").arg(got / 1048576).arg(total / 1048576) : QString("Downloading %1 MB").arg(got / 1048576));
        });
        connect(r, &QNetworkReply::finished, this, [this, r, f, hash, want, file, failed] {
            r->deleteLater();
            const QByteArray b = r->readAll(); hash->addData(b); f->write(b); f->close();
            if (!failed->isEmpty()) { audioFail(*failed); return; }
            if (r->error() != QNetworkReply::NoError) { audioFail("Download failed: " + r->errorString()); return; }
            if (QString::fromLatin1(hash->result().toHex()) != want) { audioFail("The download is damaged (checksum mismatch). Nothing was installed. Try again."); return; }
            audioSay("Unpacking…");
            const QString sh = QString("set -e; cd '%1'; rm -rf audio.new; mkdir audio.new; tar xzf '%2' -C audio.new; rm -f '%2'; "
                                       "[ -x audio.new/rootfs/usr/bin/bluealsa ] || { echo 'the download has no bluealsa in it' >&2; exit 1; }; "
                                       "if grep -q '%1/audio/rootfs' /proc/mounts; then echo 'audio is in use: turn Bluetooth off, then try again' >&2; rm -rf audio.new; exit 1; fi; "
                                       "rm -rf audio; mv audio.new audio; rm -rf audio-dl; sync").arg(m_home, file);
            auto *p = new QProcess(this);
            connect(p, &QProcess::finished, this, [this, p](int code, QProcess::ExitStatus st) {
                const QString err = QString::fromUtf8(p->readAllStandardError()).trimmed();
                p->deleteLater();
                if (st != QProcess::NormalExit || code != 0) { audioFail("Couldn't unpack the download: " + err); return; }
                m_audioBusy = false;
                audioSay("Headphone audio is installed.");
                if (m_state == "on") audioCmd({"start"});
            });
            p->start("/bin/sh", {"-c", sh});
        });
    });
}

void Bt::removeAudio() {
    if (m_audioBusy || audioDir() != m_home + "/audio") return;
    m_audioBusy = true;
    audioSay("Removing…");
    audioCmd({"stop"}, [this](int, const QString &) {
        auto *p = new QProcess(this);
        connect(p, &QProcess::finished, this, [this, p](int code, QProcess::ExitStatus) {
            p->deleteLater();
            m_audioBusy = false;
            audioSay(code == 0 ? "Headphone audio is removed." : "Couldn't remove it: audio is still in use. Try again in a moment.");
        });
        // nothing may still be mounted inside it
        p->start("/bin/sh", {"-c", QString("cd '%1'; OM_AUDIO='%1/audio' sh '%2' --cleanup 2>/dev/null; grep -q '%1/audio/rootfs' /proc/mounts && exit 1; "
                                           "rm -rf audio audio-dl audio.new; sync").arg(m_home, audioScript())});
    });
}
