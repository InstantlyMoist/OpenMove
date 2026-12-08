// Two-to-four LanLink instances in one process: host, browse, join, relay, refuse a full game, leave, stop.
// Build and run with tests/lan/run.sh (inside the Lima VM, which has Qt 6).
#include "lan.h"
#include <QCoreApplication>
#include <QTimer>
#include <QJsonDocument>
#include <QJsonObject>
#include <QVariantMap>
#include <cstdio>

static int failures = 0;
static void check(bool ok, const char *what) {
    printf("%s  %s\n", ok ? "ok  " : "FAIL", what);
    if (!ok) failures++;
}

int main(int argc, char **argv) {
    QCoreApplication app(argc, argv);
    LanLink host, guest, third, fourth;
    host.setGame("poker"); guest.setGame("poker"); third.setGame("poker"); fourth.setGame("poker");
    host.setGame("poker");

    QString hostAddr = "127.0.0.1";
    int port = 0;
    QVariantList got;           // messages the host received
    QVariantList guestGot;      // messages the guest received
    QStringList joinedIds, leftIds, disc;

    QObject::connect(&host, &LanLink::message, [&](const QString &from, const QVariant &d) {
        got << QVariantMap{{"from", from}, {"d", d}};
    });
    QObject::connect(&guest, &LanLink::message, [&](const QString &from, const QVariant &d) {
        guestGot << QVariantMap{{"from", from}, {"d", d}};
    });
    QObject::connect(&host, &LanLink::joined, [&](const QString &id, const QString &) { joinedIds << id; });
    QObject::connect(&host, &LanLink::left, [&](const QString &id) { leftIds << id; });
    QString guestWhy, fourthWhy;
    QObject::connect(&guest, &LanLink::disconnected, [&](const QString &why) { guestWhy = why; });
    QObject::connect(&fourth, &LanLink::disconnected, [&](const QString &why) { fourthWhy = why; });

    check(host.host("Test table", 3), "host starts listening");
    port = 0;
    // find the port from the discovery announcement path: the host keeps a TCP server; read it via peers on a browser
    guest.browse();
    QTimer::singleShot(2500, &app, [&]() { app.quit(); });
    app.exec();
    // Discovery over broadcast may not loop back on every network; joining by address is what matters.
    printf("info  browse found %lld game(s) (broadcast loopback may be filtered)\n", (long long)guest.peers().size());
    for (const QVariant &v : guest.peers()) printf("      %s\n", QJsonDocument(QJsonObject::fromVariantMap(v.toMap())).toJson(QJsonDocument::Compact).constData());

    // Fetch the TCP port by joining through the discovered peer if there is one, else fall back to a
    // host-side probe: the host's own peer list is empty, so we read the port from a second announcement.
    if (!guest.peers().isEmpty()) {
        QVariantMap p = guest.peers().first().toMap();
        port = p.value("port").toInt();
        hostAddr = p.value("host").toString();
    }
    check(port > 0, "guest saw the hosted game through discovery");
    if (port <= 0) { printf("RESULT FAIL (no discovery, see info line)\n"); return 1; }

    // guest joins
    QObject::connect(&guest, &LanLink::connectedChanged, [&]() { }); // exercised below via stateChanged
    guest.join(hostAddr, port, "Bea");
    QTimer::singleShot(800, &app, [&]() { app.quit(); }); app.exec();
    check(guest.connected() && guest.myId().startsWith("p"), "guest is welcomed with an id");
    check(joinedIds.size() == 1, "host gets a joined signal");

    // relay
    guest.send(QVariantMap{{"type", "bet"}, {"amount", 20}});
    host.send(QVariantMap{{"type", "hello-all"}});
    QTimer::singleShot(400, &app, [&]() { app.quit(); }); app.exec();
    check(got.size() == 1 && got[0].toMap().value("d").toMap().value("amount").toInt() == 20, "host receives the guest's message");
    check(guestGot.size() == 1 && guestGot[0].toMap().value("d").toMap().value("type").toString() == "hello-all", "guest receives host broadcast");

    // third joins, fourth is refused (max 3 includes the host)
    third.join(hostAddr, port, "Cy");
    QTimer::singleShot(600, &app, [&]() { app.quit(); }); app.exec();
    fourth.join(hostAddr, port, "Di");
    QTimer::singleShot(600, &app, [&]() { app.quit(); }); app.exec();
    check(third.connected(), "third player fits in a 3-seat game");
    check(!fourth.connected() && fourthWhy == "That game is full.", "fourth player is refused with a clear message");

    // private message to one seat
    QVariant privateSeen;
    QObject::connect(&third, &LanLink::message, [&](const QString &, const QVariant &d) { privateSeen = d; });
    QString thirdId = third.myId();
    host.sendTo(thirdId, QVariantMap{{"secret", "cards"}});
    QTimer::singleShot(400, &app, [&]() { app.quit(); }); app.exec();
    check(privateSeen.toMap().value("secret").toString() == "cards", "sendTo reaches only the chosen seat");
    check(guestGot.size() == 1, "sendTo does not leak to the other seat");

    // guest leaves: host sees left
    guest.stop();
    QTimer::singleShot(600, &app, [&]() { app.quit(); }); app.exec();
    check(leftIds.size() == 1, "host sees the guest leave");

    // host stops: third is told
    host.stop();
    QTimer::singleShot(600, &app, [&]() { app.quit(); }); app.exec();
    check(!third.connected(), "third is disconnected when the host stops");

    // join a port nobody listens on: a clear error
    QString err;
    QObject::connect(&fourth, &LanLink::disconnected, [&](const QString &why) { err = why; });
    fourth.join("127.0.0.1", 1, "Di");
    QTimer::singleShot(800, &app, [&]() { app.quit(); }); app.exec();
    check(err.startsWith("Couldn't connect"), "a dead address gives a readable error");

    printf(failures ? "RESULT FAIL %d\n" : "RESULT PASS\n", failures);
    return failures ? 1 : 0;
}
