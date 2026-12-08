#include "lan.h"
#include <QUdpSocket>
#include <QTcpServer>
#include <QTcpSocket>
#include <QNetworkInterface>
#include <QJsonDocument>
#include <QSet>
#include <QJsonObject>
#include <QDateTime>
#include <cstdio>

static const quint16 DISCOVERY_PORT = 45454;

LanLink::LanLink(QObject *parent) : QObject(parent) {
    m_announce.setInterval(1000);
    connect(&m_announce, &QTimer::timeout, this, &LanLink::announce);
    m_expire.setInterval(1500);
    connect(&m_expire, &QTimer::timeout, this, [this]() {
        const qint64 now = QDateTime::currentMSecsSinceEpoch();
        bool changed = false;
        for (auto it = m_peers.begin(); it != m_peers.end();) {
            if (now - it->value("seen").toLongLong() > 4000) { it = m_peers.erase(it); changed = true; } else ++it;
        }
        if (changed) emit peersChanged();
    });
}
LanLink::~LanLink() { stop(); }

int LanLink::port() const { return m_server ? int(m_server->serverPort()) : 0; }

QString LanLink::ownAddress() {
    for (const QNetworkInterface &i : QNetworkInterface::allInterfaces()) {
        if (!(i.flags() & QNetworkInterface::IsUp) || (i.flags() & QNetworkInterface::IsLoopBack)) continue;
        if (i.name().startsWith("usb")) continue;
        for (const QNetworkAddressEntry &e : i.addressEntries())
            if (e.ip().protocol() == QAbstractSocket::IPv4Protocol) return e.ip().toString();
    }
    return QString();
}

QVariantList LanLink::peers() const {
    QVariantList l;
    for (const QVariantMap &p : m_peers) { QVariantMap q = p; q.remove("seen"); l << q; }
    return l;
}
QVariantList LanLink::clients() const {
    QVariantList l;
    for (auto it = m_ids.constBegin(); it != m_ids.constEnd(); ++it)
        l << QVariantMap{{"id", it.value()}, {"name", m_names.value(it.value())}};
    return l;
}
bool LanLink::connected() const {
    return m_server != nullptr || (m_conn && m_conn->state() == QAbstractSocket::ConnectedState && !m_myId.isEmpty());
}

bool LanLink::host(const QString &name, int maxPlayers) {
    stop();
    m_name = name; m_max = qMax(2, maxPlayers); m_myId = "host";
    m_server = new QTcpServer(this);
    if (!m_server->listen(QHostAddress::AnyIPv4, 0)) {
        fprintf(stderr, "[rmshell] lan: can't listen\n");
        delete m_server; m_server = nullptr; m_myId.clear();
        emit stateChanged();
        return false;
    }
    connect(m_server, &QTcpServer::newConnection, this, [this]() {
        while (QTcpSocket *s = m_server->nextPendingConnection()) {
            if (m_ids.size() + 1 >= m_max) { writeTo(s, {{"t", "full"}}); connect(s, &QTcpSocket::disconnected, s, &QObject::deleteLater); s->disconnectFromHost(); continue; }
            connect(s, &QTcpSocket::readyRead, this, [this, s]() { readSocket(s); });
            connect(s, &QTcpSocket::disconnected, this, [this, s]() { dropClient(s, true); });
            m_bufs[s];
        }
    });
    m_udp = new QUdpSocket(this);
    m_announce.start();
    announce();
    emit stateChanged();
    return true;
}

void LanLink::announce() {
    if (!m_server || !m_udp) return;
    QJsonObject o{{"om", 1}, {"game", m_game}, {"name", m_name}, {"port", int(m_server->serverPort())},
                  {"players", int(m_ids.size()) + 1}, {"max", m_max}, {"info", m_info}};
    const QByteArray d = QJsonDocument(o).toJson(QJsonDocument::Compact);
    m_udp->writeDatagram(d, QHostAddress::Broadcast, DISCOVERY_PORT);
    // also each interface's own broadcast address (some routers drop 255.255.255.255)
    const int wantMs = m_ids.size() + 1 >= m_max ? 5000 : 1000;      // lobby full: nobody can join, announce rarely
    if (m_announce.interval() != wantMs) m_announce.setInterval(wantMs);
    for (const QNetworkInterface &i : QNetworkInterface::allInterfaces()) {
        if (!(i.flags() & QNetworkInterface::IsUp) || !(i.flags() & QNetworkInterface::IsRunning) || (i.flags() & QNetworkInterface::IsLoopBack) || i.name().startsWith("usb")) continue;
        for (const QNetworkAddressEntry &e : i.addressEntries())
            if (!e.broadcast().isNull()) m_udp->writeDatagram(d, e.broadcast(), DISCOVERY_PORT);
    }
}

void LanLink::browse() {
    if (m_udp && !m_server) return;   // already browsing
    if (!m_udp) {
        m_udp = new QUdpSocket(this);
        if (!m_udp->bind(QHostAddress::AnyIPv4, DISCOVERY_PORT, QUdpSocket::ShareAddress | QUdpSocket::ReuseAddressHint))
            fprintf(stderr, "[rmshell] lan: can't bind discovery port\n");
        connect(m_udp, &QUdpSocket::readyRead, this, &LanLink::readUdp);
    }
    m_peers.clear(); emit peersChanged();
    m_expire.start();
}

void LanLink::readUdp() {
    bool changed = false;
    while (m_udp && m_udp->hasPendingDatagrams()) {
        QByteArray d; d.resize(int(m_udp->pendingDatagramSize()));
        QHostAddress from;
        m_udp->readDatagram(d.data(), d.size(), &from);
        const QJsonObject o = QJsonDocument::fromJson(d).object();
        if (o.value("om").toInt() != 1 || o.value("game").toString() != m_game) continue;
        const QString host = QHostAddress(from.toIPv4Address()).toString();
        const int port = o.value("port").toInt();
        QVariantMap p{{"name", o.value("name").toString()}, {"host", host}, {"port", port},
                      {"players", o.value("players").toInt()}, {"max", o.value("max").toInt()},
                      {"info", o.value("info").toString()}, {"seen", QDateTime::currentMSecsSinceEpoch()}};
        const QString key = host + ":" + QString::number(port);
        QVariantMap old = m_peers.value(key); old.remove("seen");
        QVariantMap cmp = p; cmp.remove("seen");
        if (old != cmp) changed = true;
        m_peers[key] = p;
    }
    if (changed) emit peersChanged();
}

void LanLink::join(const QString &host, int port, const QString &name) {
    if (m_conn) { m_conn->disconnect(this); m_conn->abort(); m_conn->deleteLater(); m_conn = nullptr; }
    m_name = name; m_myId.clear();
    m_conn = new QTcpSocket(this);
    QTcpSocket *s = m_conn;
    connect(s, &QTcpSocket::connected, this, [this, s]() { writeTo(s, {{"t", "hello"}, {"name", m_name}, {"game", m_game}}); });
    connect(s, &QTcpSocket::readyRead, this, [this, s]() { readSocket(s); });
    connect(s, &QTcpSocket::disconnected, this, [this, s]() {
        m_bufs.remove(s);
        if (s != m_conn) return;
        dropConn("The host closed the game.");
    });
    connect(s, &QTcpSocket::errorOccurred, this, [this, s](QAbstractSocket::SocketError) {
        m_bufs.remove(s);
        if (s != m_conn || s->state() == QAbstractSocket::ConnectedState) return;
        dropConn("Couldn't connect: " + s->errorString());
    });
    s->connectToHost(host, quint16(port));
}

void LanLink::dropConn(const QString why) {
    if (!m_conn) return;
    m_conn->disconnect(this); m_conn->abort(); m_conn->deleteLater(); m_conn = nullptr;
    m_myId.clear();
    emit stateChanged(); emit disconnected(why);
}

void LanLink::writeTo(QTcpSocket *s, const QVariantMap &m) {
    if (!s) return;
    s->write(QJsonDocument(QJsonObject::fromVariantMap(m)).toJson(QJsonDocument::Compact) + "\n");
}

void LanLink::readSocket(QTcpSocket *s) {
    {
        QByteArray &buf = m_bufs[s];
        buf += s->readAll();
        if (buf.size() > 4 * 1024 * 1024) { s->abort(); return; }
    }
    // a handler may call stop() or drop this socket: look the buffer up again for every line
    for (;;) {
        auto it = m_bufs.find(s);
        if (it == m_bufs.end()) return;
        const int nl = it->indexOf('\n');
        if (nl < 0) return;
        const QVariantMap m = QJsonDocument::fromJson(it->left(nl)).object().toVariantMap();
        it->remove(0, nl + 1);
        const QString t = m.value("t").toString();
        if (m_server) {                                   // host receiving from a client
            if (t == "hello") {
                if (m.value("game").toString() != m_game) { writeTo(s, {{"t", "wrong"}}); s->disconnectFromHost(); continue; }
                if (m_ids.contains(s)) continue;                                       // second hello
                if (m_ids.size() + 1 >= m_max) { writeTo(s, {{"t", "full"}}); s->disconnectFromHost(); continue; }
                const QString id = "p" + QString::number(m_nextId++);
                m_ids[s] = id; m_names[id] = m.value("name").toString();
                writeTo(s, {{"t", "welcome"}, {"id", id}, {"host", m_name}});
                emit clientsChanged(); emit joined(id, m_names[id]);
                announce();
            } else if (t == "msg" && m_ids.contains(s)) {
                emit message(m_ids.value(s), m.value("d"));
            }
        } else {                                          // client receiving from the host
            if (t == "welcome") { m_myId = m.value("id").toString(); emit stateChanged(); emit connectedChanged(); }
            else if (t == "full") { dropConn("That game is full."); return; }
            else if (t == "wrong") { dropConn("That's a different game."); return; }
            else if (t == "kick") { dropConn("The host removed you from the game."); return; }
            else if (t == "msg") emit message("host", m.value("d"));
        }
    }
}

void LanLink::send(const QVariant &data) {
    const QVariantMap m{{"t", "msg"}, {"d", data}};
    if (m_server) { for (QTcpSocket *s : m_ids.keys()) writeTo(s, m); }
    else if (m_conn) writeTo(m_conn, m);
}
void LanLink::sendTo(const QString &id, const QVariant &data) {
    if (!m_server) { send(data); return; }
    for (auto it = m_ids.constBegin(); it != m_ids.constEnd(); ++it)
        if (it.value() == id) writeTo(it.key(), {{"t", "msg"}, {"d", data}});
}
void LanLink::kick(const QString &id) {
    for (auto it = m_ids.constBegin(); it != m_ids.constEnd(); ++it)
        if (it.value() == id) { writeTo(it.key(), {{"t", "kick"}}); it.key()->disconnectFromHost(); return; }
}

void LanLink::dropClient(QTcpSocket *s, bool notify) {
    m_bufs.remove(s);
    if (!m_ids.contains(s)) { s->deleteLater(); return; }
    const QString id = m_ids.take(s);
    m_names.remove(id);
    s->deleteLater();
    if (notify) { emit clientsChanged(); emit left(id); announce(); }
}

void LanLink::stop() {
    m_announce.stop(); m_expire.stop();
    if (m_server) {
        QSet<QTcpSocket *> all(m_bufs.keyBegin(), m_bufs.keyEnd());          // also sockets that never said hello
        for (QTcpSocket *s : m_ids.keys()) all.insert(s);
        all.remove(m_conn);
        for (QTcpSocket *s : all) { s->disconnect(this); s->abort(); s->deleteLater(); }
        m_ids.clear(); m_names.clear();
        m_server->close(); m_server->deleteLater(); m_server = nullptr;
    }
    if (m_conn) { m_conn->disconnect(this); m_conn->abort(); m_conn->deleteLater(); m_conn = nullptr; }
    if (m_udp) { m_udp->close(); m_udp->deleteLater(); m_udp = nullptr; }
    m_bufs.clear(); m_peers.clear(); m_myId.clear();
    emit stateChanged(); emit clientsChanged(); emit peersChanged();
}
