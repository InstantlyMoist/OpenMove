#pragma once
// LanLink: lets two or more OpenMove tablets on the same Wi-Fi find each other and exchange messages (QML).
//
//   LanLink {
//       id: lan; game: "poker"                          // only tablets with the same game see each other
//       onPeersChanged: ...                              // lan.peers: [{name, host, port, players, info}] of open games
//       onMessage: (from, data) => ...                   // data is a JS object; from is the sender's id
//       onJoined: (id, name) => ...  onLeft: (id) => ... onConnectedChanged: ... onDisconnected: (why) => ...
//   }
//   Host:  lan.host("Sam's table", 6)    // start a game for up to 6 tablets; announces it every second
//   Find:  lan.browse()                      // fill lan.peers with games being hosted nearby
//   Join:  lan.join(host, port, "Bob")
//   Send:  lan.send({type: "bet", amount: 20})       // client -> host, or host -> everyone
//          lan.sendTo(id, {...})                      // host -> one tablet (hidden cards!)
//   lan.stop()   lan.isHost   lan.connected   lan.myId ("host" for the host)   lan.clients: [{id, name}]
//   lan.ownAddress()  (this tablet's Wi-Fi IP, for "join by address")   lan.port (the port that hosted game listens on)
// Messages are JSON lines over TCP; discovery is a UDP broadcast on port 45454.
#include <QObject>
#include <QVariant>
#include <QTimer>
#include <QHash>
class QUdpSocket; class QTcpServer; class QTcpSocket;

class LanLink : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString game READ game WRITE setGame NOTIFY gameChanged)
    Q_PROPERTY(QVariantList peers READ peers NOTIFY peersChanged)
    Q_PROPERTY(QVariantList clients READ clients NOTIFY clientsChanged)
    Q_PROPERTY(bool isHost READ isHost NOTIFY stateChanged)
    Q_PROPERTY(bool connected READ connected NOTIFY stateChanged)
    Q_PROPERTY(QString myId READ myId NOTIFY stateChanged)
    Q_PROPERTY(int port READ port NOTIFY stateChanged)                     // port of the hosted game (0 when not hosting)
    Q_PROPERTY(QString info READ info WRITE setInfo NOTIFY gameChanged)   // short text shown in the browse list
public:
    explicit LanLink(QObject *parent = nullptr);
    ~LanLink() override;
    QString game() const { return m_game; }
    void setGame(const QString &g) { if (g != m_game) { m_game = g; emit gameChanged(); } }
    QString info() const { return m_info; }
    void setInfo(const QString &i) { if (i != m_info) { m_info = i; emit gameChanged(); } }
    QVariantList peers() const;
    QVariantList clients() const;
    bool isHost() const { return m_server != nullptr; }
    bool connected() const;
    QString myId() const { return m_myId; }
    int port() const;
    Q_INVOKABLE bool host(const QString &name, int maxPlayers);
    Q_INVOKABLE void browse();
    Q_INVOKABLE void join(const QString &host, int port, const QString &name);
    Q_INVOKABLE void send(const QVariant &data);
    Q_INVOKABLE void sendTo(const QString &id, const QVariant &data);
    Q_INVOKABLE void kick(const QString &id);
    Q_INVOKABLE void stop();
    Q_INVOKABLE static QString ownAddress();
signals:
    void gameChanged(); void peersChanged(); void clientsChanged(); void stateChanged();
    void message(const QString &from, const QVariant &data);
    void joined(const QString &id, const QString &name);
    void left(const QString &id);
    void connectedChanged();
    void disconnected(const QString &why);
private:
    void announce();
    void dropConn(const QString why);
    void readUdp();
    void readSocket(QTcpSocket *s);
    void writeTo(QTcpSocket *s, const QVariantMap &m);
    void dropClient(QTcpSocket *s, bool notify);
    QString m_game, m_info, m_name, m_myId;
    int m_max = 2, m_nextId = 1;
    QUdpSocket *m_udp = nullptr;
    QTcpServer *m_server = nullptr;
    QTcpSocket *m_conn = nullptr;               // client side
    QHash<QTcpSocket *, QString> m_ids;          // host side: socket -> id
    QHash<QString, QString> m_names;             // id -> name
    QHash<QString, QVariantMap> m_peers;         // "host:port" -> {name, host, port, players, info, seen}
    QHash<QTcpSocket *, QByteArray> m_bufs;
    QTimer m_announce, m_expire;
};
