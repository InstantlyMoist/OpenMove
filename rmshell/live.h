// Live data for the launcher: AI release tracker, nearby P2000 alerts, article reader.
#pragma once
#include <QObject>
#include <QVariantList>
#include <QHash>
#include <QDateTime>
#include <QTimer>
#include <QNetworkAccessManager>

class Live : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList ai READ ai NOTIFY aiChanged)
    Q_PROPERTY(QString aiUpdated READ aiUpdated NOTIFY aiChanged)
    Q_PROPERTY(QVariantList p2000 READ p2000 NOTIFY p2000Changed)
    Q_PROPERTY(QString p2000Status READ p2000Status NOTIFY p2000Changed)
    Q_PROPERTY(QVariantMap weather READ weather NOTIFY weatherChanged)
public:
    explicit Live(QObject *parent = nullptr);
    QVariantList ai() const { return m_ai; }
    QString aiUpdated() const { return m_aiUpdated; }
    QVariantList p2000() const { return m_p2000; }
    QString p2000Status() const { return m_p2000Status; }
    QVariantMap weather() const { return m_weather; }

    Q_INVOKABLE void refreshAi();
    Q_INVOKABLE void readP2000();
    Q_INVOKABLE void refreshWeather();
    Q_INVOKABLE void refreshRain();
    Q_INVOKABLE void fetchPlace(double lat, double lon);   // other places: result via placeWeather
    Q_INVOKABLE void fetchArticle(const QString &url);
    Q_INVOKABLE QString ago(const QString &iso) const;   // "5 min", "3 h", "2 d"

signals:
    void aiChanged();
    void p2000Changed();
    void weatherChanged();
    void placeWeather(double lat, double lon, const QVariantMap &w);   // empty w: fetch failed
    void articleReady(const QString &url, const QString &text, bool ok);

private:
    struct Source { QString name, url, kind; int take; };
    struct Cached { QByteArray etag, lastModified; QVariantList items; };
    void sourceDone(const Source &s, QNetworkReply *r);
    void publishAi();
    QNetworkAccessManager m_nam;
    QList<Source> m_sources;
    QHash<QString, Cached> m_cache;
    QVariantList m_ai, m_p2000;
    QString m_aiUpdated, m_p2000Status;
    int m_pending = 0, m_failed = 0;
    QTimer m_aiTimer, m_p2000Timer, m_weatherTimer, m_rainTimer;
    QVariantMap m_weather;
};

// Headless collector: `rmshell --p2000` polls the P2000 feed and keeps the
// alerts near home in p2000.json (the feed only holds the last few minutes).
int runP2000Collector(int argc, char **argv);
int runArticleTest(int argc, char **argv);

// Readable text of a news page (schema.org articleBody or the <article> paragraphs), paragraphs separated by blank lines.
QString extractArticle(const QByteArray &html, const QByteArray &contentType);
