// Phone page: a tiny HTTP server on the Wi-Fi address, PIN protected, off by default.
#pragma once
#include <QObject>
#include <QHash>
#include <QByteArray>
#include <QString>
#include <QTcpServer>
#include <QTcpSocket>
#include <QTimer>
#include <QHostAddress>
#include <QJsonValue>
#include <QStringList>
#include <QUrl>
#include <QFileSystemWatcher>

class Sys;
class Fonts;

class WebServer : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool running READ running NOTIFY changed)
    Q_PROPERTY(QString url READ url NOTIFY changed)
    Q_PROPERTY(QString pin READ pin NOTIFY changed)
    Q_PROPERTY(QString message READ message NOTIFY changed)
    // Pictures (sleep screen): <RMSHELL_HOME>/pictures, filled by the phone page and by Bluetooth. Newest first.
    Q_PROPERTY(QStringList pictures READ pictures NOTIFY picturesChanged)
public:
    explicit WebServer(Sys *sys, QObject *parent = nullptr);
    bool running() const { return m_server.isListening(); }
    QString url() const { return m_url; }
    QString pin() const { return m_pin; }
    QString message() const { return m_message; }
    QStringList pictures() const { return m_pictures; }
    Q_INVOKABLE QUrl pictureUrl(const QString &name) const;   // file:// URL of one picture ("" if the name is not a picture)
    Q_INVOKABLE bool removePicture(const QString &name);
    static QString picturesDir();
    void setFonts(Fonts *f) { m_fonts = f; }
signals:
    void changed();
    void picturesChanged();
    void dataChanged(const QString &name);   // app data written by a request ("shopping", "journal", "books_lib")
private:
    struct Conn {
        QByteArray buf;
        bool headersDone = false, continued = false;
        QString method, path;
        QHash<QString, QString> headers;   // lower-case names
        int bodyStart = 0;
        qint64 length = 0;
        qint64 started = 0;
        QTimer *timeout = nullptr;
    };
    void sync();
    bool start();
    void stop(const QString &msg = QString());
    void turnOffSetting();
    void checkIdle();
    void onNewConnection();
    void onReadyRead(QTcpSocket *s);
    void handle(QTcpSocket *s, Conn &c);
    void reply(QTcpSocket *s, int code, const QByteArray &type, const QByteArray &body, const QByteArray &extra = QByteArray());
    void json(QTcpSocket *s, int code, const QJsonValue &v);
    bool authed(const Conn &c) const;
    QHostAddress wifiAddress() const;
    QByteArray shoppingJson() const;
    void shopping(QTcpSocket *s, const QHash<QString, QString> &form);
    QByteArray remindersJson() const;
    void reminders(QTcpSocket *s, const QHash<QString, QString> &form);
    void feeds(QTcpSocket *s, const QHash<QString, QString> &form);
    void note(QTcpSocket *s, const QHash<QString, QString> &form);
    void upload(QTcpSocket *s, const Conn &c);
    void uploadPicture(QTcpSocket *s, const Conn &c);
    void servePicture(QTcpSocket *s, const QString &query);
    void scanPictures();
    QByteArray picturesJson() const;
    void uploadFont(QTcpSocket *s, const Conn &c);
    void uploadQuotes(QTcpSocket *s, const Conn &c);
    void uploadFlashcards(QTcpSocket *s, const Conn &c);
    void serveFlashcards(QTcpSocket *s, const QString &query);
    void serveJournal(QTcpSocket *s, const QString &query);
    void uploadJournal(QTcpSocket *s, const Conn &c);
    QByteArray fontsJson() const;
    Fonts *m_fonts = nullptr;
    QStringList m_pictures;
    QFileSystemWatcher m_picWatch;
    QTimer m_picScan;

    Sys *m_sys;
    QTcpServer m_server;
    QHash<QTcpSocket *, Conn> m_conns;
    QTimer m_idle;
    QString m_pin, m_url, m_message, m_token;
    QHostAddress m_addr;
    quint16 m_port = 8080;
    qint64 m_lastRequest = 0;
    int m_fails = 0;
    qint64 m_lockUntil = 0, m_lockSecs = 30;
};

#include "booktext.h"
