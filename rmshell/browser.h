// Browser app backend (exposed to QML as `browser`): fetches pages, hands them to BrowserParse as simple block lists,
// downloads grey-scale images, and watches for Wi-Fi captive portals.
#pragma once
#include <QObject>
#include <QHash>
#include <QSet>
#include <QTimer>
#include <QPointer>
#include <QAbstractSocket>
#include <QVariantMap>
#include <QNetworkAccessManager>
#include <QNetworkReply>

class Sys;

class Browser : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(bool portal READ portal NOTIFY portalChanged)           // the Wi-Fi network wants a login (captive portal)
    Q_PROPERTY(QString portalUrl READ portalUrl NOTIFY portalChanged)
    Q_PROPERTY(QString internet READ internet NOTIFY portalChanged)    // unknown | online | portal | offline
public:
    explicit Browser(Sys *sys, QObject *parent = nullptr);
    bool busy() const { return m_reply != nullptr || m_sock; }
    bool portal() const { return m_internet == "portal"; }
    QString portalUrl() const { return m_portalUrl; }
    QString internet() const { return m_internet; }

    Q_INVOKABLE void load(const QString &url, bool reader, bool images);
    Q_INVOKABLE void submit(const QString &url, const QString &body, bool reader, bool images);   // POST application/x-www-form-urlencoded
    Q_INVOKABLE void loadPortal(bool reader);          // the probe address: the portal redirects it to its login page
    Q_INVOKABLE void stop();
    Q_INVOKABLE void loadFile(const QString &fileUrl, const QString &pretendUrl, bool reader, bool images, const QString &kind);   // screenshot/test hooks: "html" | "search"
    Q_INVOKABLE void checkPortal(bool force);

signals:
    void busyChanged();
    void pageReady(const QVariantMap &doc);
    void pageFailed(const QString &url, const QString &message);
    void imageReady(const QString &src, const QString &path, int w, int h);
    void portalChanged();

private:
    void start(const QUrl &url, const QByteArray &post, bool upgraded);
    void finished(QNetworkReply *r, const QUrl &asked, bool upgraded, const QByteArray &post);
    void deliver(QVariantMap doc, const QUrl &finalUrl, const QByteArray &body, const QString &ctype);
    void fetchImages(const QVariantList &imgs);
    void nextImage();
    void setInternet(const QString &state, const QString &url);
    QNetworkRequest makeRequest(const QUrl &u) const;
    static QString errorText(QNetworkReply::NetworkError e, const QUrl &u);

    Sys *m_sys;
    QNetworkAccessManager m_nam, m_probe;
    QNetworkReply *m_reply = nullptr;
    // the small web (gopher://, gemini://): one raw socket at a time
    QPointer<QAbstractSocket> m_sock;
    void startSmall(const QUrl &url, int redirects);
    void smallDone(const QUrl &url, const QByteArray &body, int redirects);
    void ready(QVariantMap doc, const QUrl &url, const QString &kind);
    QString tofuCheck(const QString &host, const QString &fingerprint);   // "" = trusted (or first visit, now remembered)
    int m_gen = 0;
    bool m_wantReader = true, m_wantImages = false;
    QSet<QString> m_plainHosts;           // hosts that don't speak https (captive portals, LAN): don't try the upgrade again
    QList<QPair<QString, int>> m_imgQueue;
    int m_imgActive = 0, m_imgGen = 0;
    QList<QNetworkReply *> m_imgReplies;
    void dropImages();
    QString m_internet = "unknown", m_portalUrl;
    qint64 m_lastProbe = 0;
    bool m_probing = false;
};
