#include "live.h"
#include <QCoreApplication>
#include <QNetworkReply>
#include <QXmlStreamReader>
#include <QTextDocumentFragment>
#include <QRegularExpression>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QUrlQuery>
#include <QFile>
#include <QDir>
#include <QFileInfo>
#include <QSet>
#include <QtMath>
#include <QTimeZone>
#include <cstdio>
#include <cmath>
#include <unistd.h>

static const char *DIR = "/home/root/rmshell";
static const QByteArray UA = "rmshell/1.0 (e-ink launcher)";

static QByteArray slurp(const QString &p) {
    QFile f(p); return f.open(QIODevice::ReadOnly) ? f.readAll() : QByteArray();
}
static void writeAtomic(const QString &p, const QByteArray &data) {
    const QString t = p + ".tmp";
    QFile f(t);
    if (f.open(QIODevice::WriteOnly) && f.write(data) == data.size()) {
        f.close();
        ::rename(QFile::encodeName(t).constData(), QFile::encodeName(p).constData());
    }
}
static QNetworkRequest req(const QString &url) {
    QNetworkRequest r{QUrl(url)};
    r.setHeader(QNetworkRequest::UserAgentHeader, UA);
    r.setTransferTimeout(20000);
    return r;
}
static QString plain(const QString &html, int maxLen = 0) {
    QString t = QTextDocumentFragment::fromHtml(html).toPlainText().simplified();
    if (maxLen && t.size() > maxLen) {
        t.truncate(maxLen);
        int sp = t.lastIndexOf(' ');
        if (sp > maxLen * 2 / 3) t.truncate(sp);
        t += QStringLiteral("…");
    }
    return t;
}
static QDateTime parseDate(const QString &in) {
    QString s = in.trimmed();
    s.replace(QRegularExpression(" (GMT|UTC|UT|Z)$"), " +0000");      // RFC 822 zone names Qt rejects
    for (auto f : {Qt::RFC2822Date, Qt::ISODate, Qt::ISODateWithMs}) {
        QDateTime d = QDateTime::fromString(s, f);
        if (d.isValid()) return d;
    }
    return {};
}

// ── AI release tracker ──────────────────────────────────────────────────────
Live::Live(QObject *parent) : QObject(parent) {
    // name|url|rss or hf|items to take    (override in /home/root/rmshell/ai.conf)
    QByteArray conf = slurp(QString(DIR) + "/ai.conf");
    for (const QByteArray &raw : conf.split('\n')) {
        const QString l = QString::fromUtf8(raw).trimmed();
        if (l.isEmpty() || l.startsWith('#')) continue;
        const QStringList p = l.split('|');
        if (p.size() >= 3) m_sources << Source{p[0].trimmed(), p[1].trimmed(), p[2].trimmed(), p.value(3, "3").toInt()};
    }
    // last known list, so the home screen is never empty at start-up
    const QJsonObject o = QJsonDocument::fromJson(slurp(QString(DIR) + "/ai.json")).object();
    m_ai = o.value("items").toArray().toVariantList();
    m_aiUpdated = o.value("updated").toString();

    m_aiTimer.setInterval(5 * 60 * 1000);
    connect(&m_aiTimer, &QTimer::timeout, this, &Live::refreshAi);
    m_aiTimer.start();
    QTimer::singleShot(1500, this, &Live::refreshAi);

    m_weatherTimer.setInterval(15 * 60 * 1000);
    connect(&m_weatherTimer, &QTimer::timeout, this, &Live::refreshWeather);
    m_weatherTimer.start();
    QTimer::singleShot(2500, this, &Live::refreshWeather);
    m_rainTimer.setInterval(5 * 60 * 1000);
    connect(&m_rainTimer, &QTimer::timeout, this, &Live::refreshRain);
    m_rainTimer.start();
    QTimer::singleShot(3500, this, &Live::refreshRain);

    m_p2000Timer.setInterval(20 * 1000);
    connect(&m_p2000Timer, &QTimer::timeout, this, &Live::readP2000);
    m_p2000Timer.start();
    readP2000();
}

static QVariantList parseRss(const QByteArray &xml, const QString &source, int take) {
    QVariantList out;
    QXmlStreamReader x(xml);
    QVariantMap cur; bool in = false;
    while (!x.atEnd() && out.size() < take) {
        x.readNext();
        if (x.isStartElement()) {
            const QString n = x.name().toString();
            if (n == "item" || n == "entry") { cur = {{"source", source}}; in = true; }
            else if (!in) continue;
            else if (n == "title" && !cur.contains("title")) cur["title"] = plain(x.readElementText(QXmlStreamReader::IncludeChildElements), 200);
            else if (n == "link" && !cur.contains("link")) {
                const QString href = x.attributes().value("href").toString();
                cur["link"] = href.isEmpty() ? x.readElementText().trimmed() : href;
            } else if ((n == "description" || n == "summary" || n == "content") && !cur.contains("summary"))
                cur["summary"] = plain(x.readElementText(QXmlStreamReader::IncludeChildElements), 600);
            else if ((n == "pubDate" || n == "published" || n == "updated" || n == "date") && !cur.contains("when")) {
                QDateTime d = parseDate(x.readElementText());
                if (d.isValid()) cur["when"] = d.toUTC().toString(Qt::ISODate);
            }
        } else if (x.isEndElement() && (x.name() == u"item" || x.name() == u"entry")) {
            if (in && !cur.value("title").toString().isEmpty()) out << cur;
            in = false;
        }
    }
    return out;
}

static QVariantList parseHf(const QByteArray &json, const QString &source, int take) {
    // newest first; collapse a family (Qwen4-35B-A3B, -FP8, -GGUF, …) into its base name
    QList<QVariantMap> fams;
    for (const QJsonValue &v : QJsonDocument::fromJson(json).array()) {
        const QJsonObject m = v.toObject();
        const QString id = m.value("id").toString(), name = id.section('/', 1);
        if (name.isEmpty()) continue;
        const QString fam = name.section('-', 0, 1).toLower();
        bool merged = false;
        for (QVariantMap &f : fams)
            if (f["fam"].toString() == fam) {
                if (name.size() < f["title"].toString().size()) { f["title"] = name; f["link"] = "https://huggingface.co/" + id; }
                merged = true;
            }
        if (merged) continue;
        if (fams.size() >= take) continue;
        const QString what = m.value("pipeline_tag").toString().replace('-', ' ');
        fams << QVariantMap{{"fam", fam}, {"source", source}, {"title", name}, {"link", "https://huggingface.co/" + id},
                            {"when", parseDate(m.value("createdAt").toString()).toUTC().toString(Qt::ISODate)},
                            {"summary", QString("New open-weights model from %1 on Hugging Face%2.")
                                            .arg(id.section('/', 0, 0), what.isEmpty() ? "" : " (" + what + ")")}};
    }
    QVariantList out;
    for (QVariantMap f : fams) { f.remove("fam"); out << f; }
    return out;
}

// OpenRouter's public model list: every new API model (closed and open), with its release time
static QVariantList parseOpenRouter(const QByteArray &json, int take) {
    QList<QJsonObject> models;
    QSet<QString> ids;
    const QJsonArray data = QJsonDocument::fromJson(json).object().value("data").toArray();
    for (const QJsonValue &v : data) ids.insert(v.toObject().value("id").toString());
    for (const QJsonValue &v : data) {
        QJsonObject m = v.toObject();
        QString id = m.value("id").toString();
        if (id.endsWith(":free") && !ids.contains(id.chopped(5))) {     // a model only offered free still counts
            id.chop(5); m["id"] = id;
            m["name"] = m.value("name").toString().remove(QRegularExpression(" \\(free\\)$"));
        }
        if (id.startsWith('~') || id.contains(':') || id.startsWith("stealth/") || id.startsWith("openrouter/")) continue;
        models << m;
    }
    std::sort(models.begin(), models.end(), [](const QJsonObject &a, const QJsonObject &b) {
        return a.value("created").toDouble() > b.value("created").toDouble();
    });
    QVariantList out;
    for (const QJsonObject &m : models.mid(0, take)) {
        const QString id = m.value("id").toString(), name = m.value("name").toString();
        QString maker = name.contains(": ") ? name.section(": ", 0, 0) : id.section('/', 0, 0);
        if (!maker.isEmpty() && maker[0].isLower()) maker[0] = maker[0].toUpper();
        const QString title = name.contains(": ") ? name.section(": ", 1) : name;
        QString summary = plain(m.value("description").toString(), 700);
        const int ctx = m.value("context_length").toInt();
        if (ctx) summary += QString("\n\nContext window: %1K tokens.").arg(ctx / 1000);
        if (m.value("is_open_weight").toBool()) summary += " Open weights.";
        out << QVariantMap{{"source", maker}, {"title", title}, {"summary", summary},
                           {"link", "https://openrouter.ai/" + id},
                           {"when", QDateTime::fromSecsSinceEpoch(qint64(m.value("created").toDouble()), Qt::UTC).toString(Qt::ISODate)}};
    }
    return out;
}

void Live::refreshAi() {
    if (m_pending) return;
    m_pending = m_sources.size();
    for (const Source &s : m_sources) {
        QNetworkRequest r = req(s.url);
        const Cached &c = m_cache[s.url];
        if (!c.etag.isEmpty()) r.setRawHeader("If-None-Match", c.etag);
        if (!c.lastModified.isEmpty()) r.setRawHeader("If-Modified-Since", c.lastModified);
        QNetworkReply *rep = m_nam.get(r);
        connect(rep, &QNetworkReply::finished, this, [this, s, rep]() { sourceDone(s, rep); });
    }
}

void Live::sourceDone(const Source &s, QNetworkReply *r) {
    r->deleteLater();
    const int code = r->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    Cached &c = m_cache[s.url];
    if (r->error() == QNetworkReply::NoError && code == 200) {
        const QByteArray body = r->readAll();
        QVariantList items = s.kind == "hf" ? parseHf(body, s.name, s.take)
                           : s.kind == "openrouter" ? parseOpenRouter(body, s.take) : parseRss(body, s.name, s.take);
        if (!items.isEmpty()) {
            c.items = items;
            c.etag = r->rawHeader("ETag");
            c.lastModified = r->rawHeader("Last-Modified");
        }
    } else if (code != 304) {
        fprintf(stderr, "[rmshell] ai: %s: %s\n", qPrintable(s.name), qPrintable(r->errorString()));
        ++m_failed;
    }
    if (--m_pending == 0) {
        if (m_failed == m_sources.size()) QTimer::singleShot(60 * 1000, this, &Live::refreshAi);   // offline (e.g. at boot)
        m_failed = 0;
        publishAi();
    }
}

void Live::publishAi() {
    QVariantList all;
    for (const Cached &c : std::as_const(m_cache)) all += c.items;
    if (all.isEmpty()) return;                  // offline: keep what we had
    const QDateTime cutoff = QDateTime::currentDateTimeUtc().addDays(-120);
    QVariantList fresh;
    for (const QVariant &v : all)
        if (parseDate(v.toMap().value("when").toString()) > cutoff) fresh << v;
    std::sort(fresh.begin(), fresh.end(), [](const QVariant &a, const QVariant &b) {
        return a.toMap().value("when").toString() > b.toMap().value("when").toString();
    });
    QSet<QString> seen;
    QVariantList unique;
    for (const QVariant &v : fresh) {
        QString key = v.toMap().value("title").toString().toLower();
        key.remove(QRegularExpression("[^a-z0-9]"));
        if (!seen.contains(key)) { seen.insert(key); unique << v; }
    }
    fresh = unique;
    if (fresh.size() > 40) fresh = fresh.mid(0, 40);
    const bool same = fresh == m_ai;
    m_ai = fresh;
    m_aiUpdated = QDateTime::currentDateTimeUtc().toString(Qt::ISODate);
    static QDateTime lastWrite;            // identical items: only touch the flash about once an hour
    if (!same || !lastWrite.isValid() || lastWrite.secsTo(QDateTime::currentDateTimeUtc()) > 3600) {
        lastWrite = QDateTime::currentDateTimeUtc();
        writeAtomic(QString(DIR) + "/ai.json", QJsonDocument(QJsonObject{
            {"updated", m_aiUpdated}, {"items", QJsonArray::fromVariantList(m_ai)}}).toJson(QJsonDocument::Compact));
    }
    emit aiChanged();
}

QString Live::ago(const QString &iso) const {
    const QDateTime d = parseDate(iso);
    if (!d.isValid()) return QString();
    const qint64 s = d.secsTo(QDateTime::currentDateTimeUtc());
    if (s < 60) return "now";
    if (s < 3600) return QString("%1 min").arg(s / 60);
    if (s < 86400) return QString("%1 h").arg(s / 3600);
    return QString("%1 d").arg(s / 86400);
}

// ── weather (Open-Meteo, no key; location rounded to ~1 km) ────────────────
static QString weatherText(int c) {
    if (c == 0) return "Clear";
    if (c == 1) return "Mostly clear";
    if (c == 2) return "Partly cloudy";
    if (c == 3) return "Overcast";
    if (c == 45 || c == 48) return "Fog";
    if (c >= 51 && c <= 55) return "Drizzle";
    if (c == 56 || c == 57) return "Freezing drizzle";
    if (c == 61) return "Light rain";
    if (c == 63) return "Rain";
    if (c == 65) return "Heavy rain";
    if (c == 66 || c == 67) return "Freezing rain";
    if (c >= 71 && c <= 75) return "Snow";
    if (c == 77) return "Snow grains";
    if (c >= 80 && c <= 82) return "Showers";
    if (c == 85 || c == 86) return "Snow showers";
    if (c == 95) return "Thunderstorm";
    if (c == 96 || c == 99) return "Thunder & hail";
    return QString();
}

// Home location: config.json "location" (set in Settings); older installs: first two numbers of p2000.conf
static bool homeLocation(double &lat, double &lon) {
    const QJsonObject loc = QJsonDocument::fromJson(slurp(QString(DIR) + "/config.json")).object().value("location").toObject();
    lat = loc.value("lat").toDouble(); lon = loc.value("lon").toDouble();
    if (lat != 0 || lon != 0) return true;
    const QStringList c = QString::fromUtf8(slurp(QString(DIR) + "/p2000.conf")).simplified().split(' ');
    lat = c.value(0).toDouble(); lon = c.value(1).toDouble();
    return lat != 0 || lon != 0;
}
static bool inNetherlands(double lat, double lon) { return lat > 50.7 && lat < 53.7 && lon > 3.3 && lon < 7.3; }

static const char *WX_URL = "https://api.open-meteo.com/v1/forecast?latitude=%1&longitude=%2"
                            "&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m"
                            "&hourly=temperature_2m,precipitation_probability,weather_code"
                            "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_probability_max"
                            "&timezone=auto&forecast_days=7&forecast_hours=12";

// Open-Meteo forecast reply -> the map QML shows (empty when the reply is unusable); shared by home and extra places
static QVariantMap parseWeather(const QJsonObject &o) {
    const QJsonObject cur = o.value("current").toObject(), day = o.value("daily").toObject();
    if (cur.isEmpty()) return {};
    auto first = [&](const char *k) { return day.value(k).toArray().first(); };
    const QJsonObject hr = o.value("hourly").toObject();
    QVariantList hourly, daily;
    const QJsonArray ht = hr.value("time").toArray();
    for (int i = 0; i < ht.size(); ++i)
        hourly << QVariantMap{{"hour", ht[i].toString().section('T', 1).left(2)},
                              {"temp", qRound(hr.value("temperature_2m").toArray()[i].toDouble())},
                              {"rain", hr.value("precipitation_probability").toArray()[i].toInt()},
                              {"text", weatherText(hr.value("weather_code").toArray()[i].toInt())}};
    const QJsonArray dt = day.value("time").toArray();
    for (int i = 0; i < dt.size(); ++i)
        daily << QVariantMap{{"date", dt[i].toString()},
                             {"high", qRound(day.value("temperature_2m_max").toArray()[i].toDouble())},
                             {"low", qRound(day.value("temperature_2m_min").toArray()[i].toDouble())},
                             {"rain", day.value("precipitation_probability_max").toArray()[i].toInt()},
                             {"text", weatherText(day.value("weather_code").toArray()[i].toInt())}};
    return {
        {"temp", qRound(cur.value("temperature_2m").toDouble())},
        {"feels", qRound(cur.value("apparent_temperature").toDouble())},
        {"wind", qRound(cur.value("wind_speed_10m").toDouble())},
        {"text", weatherText(cur.value("weather_code").toInt())},
        {"high", qRound(first("temperature_2m_max").toDouble())},
        {"low", qRound(first("temperature_2m_min").toDouble())},
        {"rain", first("precipitation_probability_max").toInt()},
        {"sunrise", first("sunrise").toString().section('T', 1)},
        {"sunset", first("sunset").toString().section('T', 1)},
        {"hourly", hourly}, {"daily", daily}};
}

void Live::refreshWeather() {
    double lat, lon;
    if (!homeLocation(lat, lon)) return;
    QNetworkReply *r = m_nam.get(req(QString(WX_URL).arg(lat, 0, 'f', 2).arg(lon, 0, 'f', 2)));
    connect(r, &QNetworkReply::finished, this, [this, r]() {
        r->deleteLater();
        QVariantMap nw = r->error() == QNetworkReply::NoError ? parseWeather(QJsonDocument::fromJson(r->readAll()).object()) : QVariantMap();
        if (nw.isEmpty()) {
            QTimer::singleShot(60 * 1000, this, &Live::refreshWeather);
            return;
        }
        nw["rain2h"] = m_weather.value("rain2h");
        if (nw == m_weather) return;
        m_weather = nw;
        emit weatherChanged();
    });
}

// Any other place (Weather page): same data as the home weather plus its rain next 2 hours, delivered by placeWeather
// (empty map on failure); the home data and timers are untouched.
void Live::fetchPlace(double lat, double lon) {
    QNetworkReply *r = m_nam.get(req(QString(WX_URL).arg(lat, 0, 'f', 2).arg(lon, 0, 'f', 2) + "&minutely_15=precipitation&forecast_minutely_15=8"));
    connect(r, &QNetworkReply::finished, this, [this, r, lat, lon]() {
        r->deleteLater();
        const QJsonObject o = QJsonDocument::fromJson(r->readAll()).object();
        QVariantMap w = r->error() == QNetworkReply::NoError ? parseWeather(o) : QVariantMap();
        if (!w.isEmpty()) {
            const QJsonObject m = o.value("minutely_15").toObject();
            const QJsonArray t = m.value("time").toArray(), p = m.value("precipitation").toArray();
            QVariantList steps;
            for (int i = 0; i < t.size(); ++i)
                steps << QVariantMap{{"time", t[i].toString().section('T', 1)}, {"mmh", p[i].toDouble() * 4}};
            w["rain2h"] = steps;
        }
        emit placeWeather(lat, lon, w);
    });
}

void Live::refreshRain() {
    double lat, lon;
    if (!homeLocation(lat, lon)) return;
    if (!inNetherlands(lat, lon)) {
        // everywhere else: Open-Meteo's 15-minute precipitation for the next two hours
        QNetworkReply *r = m_nam.get(req(QString("https://api.open-meteo.com/v1/forecast?latitude=%1&longitude=%2"
                                                 "&minutely_15=precipitation&forecast_minutely_15=8&timezone=auto")
                                             .arg(lat, 0, 'f', 2).arg(lon, 0, 'f', 2)));
        connect(r, &QNetworkReply::finished, this, [this, r]() {
            r->deleteLater();
            const QJsonObject m = QJsonDocument::fromJson(r->readAll()).object().value("minutely_15").toObject();
            const QJsonArray t = m.value("time").toArray(), p = m.value("precipitation").toArray();
            QVariantList steps;
            for (int i = 0; i < t.size(); ++i)   // mm per 15 min -> mm/h
                steps << QVariantMap{{"time", t[i].toString().section('T', 1)}, {"mmh", p[i].toDouble() * 4}};
            if (steps.isEmpty() || steps == m_weather.value("rain2h").toList()) return;
            m_weather["rain2h"] = steps;
            emit weatherChanged();
        });
        return;
    }
    QNetworkReply *r = m_nam.get(req(QString("https://gpsgadget.buienradar.nl/data/raintext?lat=%1&lon=%2").arg(lat, 0, 'f', 2).arg(lon, 0, 'f', 2)));
    connect(r, &QNetworkReply::finished, this, [this, r]() {
        r->deleteLater();
        if (r->error() != QNetworkReply::NoError) return;
        QVariantList steps;
        for (const QByteArray &line : r->readAll().split('\n')) {
            const QList<QByteArray> p = line.trimmed().split('|');
            if (p.size() != 2) continue;
            const int v = p[0].toInt();
            const double mmh = v <= 0 ? 0 : std::pow(10.0, (v - 109) / 32.0);
            steps << QVariantMap{{"time", QString::fromLatin1(p[1])}, {"mmh", mmh}};
        }
        if (steps.isEmpty() || steps == m_weather.value("rain2h").toList()) return;
        m_weather["rain2h"] = steps;
        emit weatherChanged();
    });
}

static const char *POLL_FILE = "/run/rmshell/p2000.poll";

// ── nearby P2000 (written by the collector) ─────────────────────────────────
void Live::readP2000() {
    const QJsonObject o = QJsonDocument::fromJson(slurp(QString(DIR) + "/p2000.json")).object();
    QVariantList items = o.value("items").toArray().toVariantList();
    QDateTime last = parseDate(o.value("lastPoll").toString());
    const QDateTime beat = parseDate(QString::fromUtf8(slurp(POLL_FILE)).trimmed());     // heartbeat lives on tmpfs
    if (beat.isValid() && (!last.isValid() || beat > last)) last = beat;
    QString st;
    if (!last.isValid()) st = "P2000 collector not running";
    else if (last.secsTo(QDateTime::currentDateTimeUtc()) > 180) st = "P2000 feed offline since " + last.toLocalTime().toString("HH:mm");
    else {
        const int r = o.value("radius").toInt();
        st = (r >= 1000 ? QString("within %1 km").arg(QString::number(r / 1000.0, 'g', 3)) : QString("within %1 m").arg(r)) + " · last 7 days";
    }
    if (items != m_p2000 || st != m_p2000Status) { m_p2000 = items; m_p2000Status = st; emit p2000Changed(); }
}

// ── article reader: pull the readable paragraphs out of a news page ─────────
static QString findArticleBody(const QJsonValue &v) {      // schema.org NewsArticle.articleBody
    if (v.isArray()) { for (const QJsonValue &e : v.toArray()) { QString t = findArticleBody(e); if (!t.isEmpty()) return t; } }
    else if (v.isObject()) {
        const QJsonObject o = v.toObject();
        if (o.value("articleBody").isString()) return o.value("articleBody").toString();
        for (const QJsonValue &e : o) { QString t = findArticleBody(e); if (!t.isEmpty()) return t; }
    }
    return QString();
}

static void stripBlocks(QString &s, const QString &tag) {        // <tag ...>...</tag>, case-insensitive; an unclosed one is left alone
    const QString open = "<" + tag, close = "</" + tag;
    int from = 0;
    while ((from = s.indexOf(open, from, Qt::CaseInsensitive)) >= 0) {
        const int after = from + open.size();
        if (after < s.size() && (s[after].isLetterOrNumber() || s[after] == '-')) { from = after; continue; }   // <scripture>, not <script>
        int e = s.indexOf(close, after, Qt::CaseInsensitive);
        if (e < 0) { from = after; continue; }
        e = s.indexOf('>', e);
        s.remove(from, (e < 0 ? s.size() : e + 1) - from);
    }
}

QString extractArticle(const QByteArray &htmlIn, const QByteArray &contentType) {   // also used by the Browser app (reader mode fallback)
    const QByteArray html = htmlIn.left(1500000);
    QString s = contentType.toLower().contains("iso-8859-1") ? QString::fromLatin1(html) : QString::fromUtf8(html);
    const auto CI = QRegularExpression::CaseInsensitiveOption | QRegularExpression::DotMatchesEverythingOption;
    QString ld;
    QRegularExpressionMatchIterator li = QRegularExpression("<script[^>]*application/ld\\+json[^>]*>(.*?)</script>", CI).globalMatch(s);
    while (li.hasNext() && ld.isEmpty()) {
        const QJsonDocument d = QJsonDocument::fromJson(li.next().captured(1).toUtf8());
        ld = findArticleBody(d.isArray() ? QJsonValue(d.array()) : QJsonValue(d.object())).trimmed();
    }
    if (ld.contains('<')) ld = QTextDocumentFragment::fromHtml(ld).toPlainText().trimmed();
    stripBlocks(s, "script"); stripBlocks(s, "style");
    s.remove(QRegularExpression("<(noscript|svg|nav|footer|aside|form|button|figcaption)\\b[^>]*>.*?</\\1>", CI));
    const int a = s.indexOf(QRegularExpression("<article\\b", QRegularExpression::CaseInsensitiveOption));
    const int b = s.lastIndexOf("</article>", -1, Qt::CaseInsensitive);
    if (a >= 0 && b > a) s = s.mid(a, b - a);
    QStringList paras;
    QRegularExpressionMatchIterator it = QRegularExpression("<(p|h2|h3|li|blockquote)\\b[^>]*>(.*?)</\\1>", CI).globalMatch(s);
    while (it.hasNext()) {
        const QRegularExpressionMatch m = it.next();
        const QString tag = m.captured(1).toLower(), t = plain(m.captured(2));
        const bool heading = tag == "h2" || tag == "h3";
        if ((heading && t.size() >= 8 && t.size() < 140) || (!heading && t.size() >= (tag == "li" ? 60 : 45)))
            if (paras.isEmpty() || paras.last() != t) paras << (heading ? "▍" + t : t);
    }
    const QString fromHtml = paras.join("\n\n");
    if (ld.size() > 300 && ld.size() > fromHtml.size() / 2) {
        ld.replace(QRegularExpression("\\n{3,}"), "\n\n");
        if (!ld.contains('\n')) {                 // one long block: paragraphs of three sentences
            const QStringList sentences = ld.split(QRegularExpression("(?<=[.!?\"”])\\s+(?=[A-Z‘“\"])"));
            QStringList out;
            for (int i = 0; i < sentences.size(); i += 3) out << sentences.mid(i, 3).join(' ');
            ld = out.join("\n\n");
        }
        return ld;
    }
    return fromHtml;
}

void Live::fetchArticle(const QString &url) {
    if (url.isEmpty()) { emit articleReady(url, QString(), false); return; }
    QNetworkRequest r = req(url);
    r.setHeader(QNetworkRequest::UserAgentHeader, "Mozilla/5.0 (Linux; reMarkable) rmshell/1.0");
    r.setRawHeader("Cookie", "CONSENT=YES+");      // skip some consent interstitials
    QNetworkReply *rep = m_nam.get(r);
    connect(rep, &QNetworkReply::downloadProgress, this, [rep](qint64 got, qint64) { if (got > 3 * 1024 * 1024) rep->abort(); });
    connect(rep, &QNetworkReply::finished, this, [this, url, rep]() {
        rep->deleteLater();
        QString text = rep->error() == QNetworkReply::NoError
            ? extractArticle(rep->readAll(), rep->header(QNetworkRequest::ContentTypeHeader).toByteArray()) : QString();
        emit articleReady(url, text, text.size() > 200);
    });
}

// ── P2000 collector (separate process, always running) ──────────────────────
namespace {
struct Alert { QDateTime when; QString msg, kind; int dist; };

class Collector : public QObject {
public:
    Collector() {
        // p2000.conf, first line: "lat lon radius_m [feed_url]"; optional "municipality=Name" line
        // (limits the street lookup for alerts without coordinates to your municipality)
        const QStringList lines = QString::fromUtf8(slurp(QString(DIR) + "/p2000.conf")).split('\n', Qt::SkipEmptyParts);
        const QStringList c = lines.value(0).simplified().split(' ');
        m_lat = c.value(0).toDouble(); m_lon = c.value(1).toDouble();
        m_radius = c.value(2, "1000").toInt();
        m_feed = c.value(3, "http://p2000.brandweer-berkel-enschot.nl/homeassistant/rss.asp");
        for (const QString &ln : lines)
            if (ln.trimmed().startsWith("municipality=")) m_municipality = ln.trimmed().mid(13).trimmed();
            else if (ln.trimmed().startsWith("aliases=")) m_aliases = ln.trimmed().mid(8).toLower().remove(QRegularExpression("[^a-z,]")).split(',', Qt::SkipEmptyParts);
        const QJsonObject o = QJsonDocument::fromJson(slurp(QString(DIR) + "/p2000.json")).object();
        for (const QJsonValue &v : o.value("items").toArray()) {
            const QJsonObject a = v.toObject();
            m_alerts << Alert{parseDate(a.value("when").toString()), a.value("msg").toString(),
                              a.value("kind").toString(), a.value("dist").toInt()};
        }
        connect(&m_timer, &QTimer::timeout, this, &Collector::poll);
        m_timer.start(60 * 1000);
        poll();
    }
    bool configured() const { return m_lat != 0 && m_lon != 0; }

private:
    double m_lat = 0, m_lon = 0; int m_radius = 1000; QString m_feed, m_municipality; QStringList m_aliases;
    QNetworkAccessManager m_nam;
    QTimer m_timer;
    QList<Alert> m_alerts;
    QHash<QString, QDateTime> m_seen;                 // message → first seen
    QHash<QString, QPair<double, double>> m_geo;      // message → geocoded point (0,0 = unknown)
    QDateTime m_lastPoll, m_lastBackup;

    int distance(double lat, double lon) const {
        const double R = 6371000, p1 = qDegreesToRadians(m_lat), p2 = qDegreesToRadians(lat);
        const double dp = p2 - p1, dl = qDegreesToRadians(lon - m_lon);
        const double h = qSin(dp / 2) * qSin(dp / 2) + qCos(p1) * qCos(p2) * qSin(dl / 2) * qSin(dl / 2);
        return int(2 * R * qAsin(qSqrt(h)));
    }
    static QString kindOf(const QString &dienst, const QString &msg) {
        if (dienst.contains("Ambulance", Qt::CaseInsensitive)) return "Ambulance";
        if (dienst.contains("Brandweer", Qt::CaseInsensitive)) return "Brandweer";
        if (dienst.contains("Politie", Qt::CaseInsensitive)) return "Politie";
        if (dienst.contains("KNRM", Qt::CaseInsensitive)) return "KNRM";
        if (QRegularExpression("^(A ?[0-2]|B ?[12])\\b", QRegularExpression::CaseInsensitiveOption).match(msg).hasMatch()) return "Ambulance";
        if (QRegularExpression("^P ?[1-3]\\b").match(msg).hasMatch()) return "Brandweer";
        return "Melding";
    }
    static QString tag(const QString &item, const char *t) {
        QRegularExpressionMatch m = QRegularExpression(QString("<%1>(.*?)</%1>").arg(t),
                                        QRegularExpression::DotMatchesEverythingOption).match(item);
        QString v = m.captured(1).trimmed();
        v.replace("&amp;", "&").replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", "\"").replace("&apos;", "'");
        QRegularExpressionMatch e;                    // numeric entities: &#39; &#x27;
        while ((e = QRegularExpression("&#(x?)([0-9a-fA-F]+);").match(v)).hasMatch())
            v.replace(e.capturedStart(), e.capturedLength(), QChar(e.captured(2).toUInt(nullptr, e.captured(1).isEmpty() ? 10 : 16)));
        return v;
    }

    void poll() {
        if (!m_lastBackup.isValid() || m_lastBackup.secsTo(QDateTime::currentDateTimeUtc()) >= 240) pollBackup();      // backup: every ~4 min, or when the feed fails
        QNetworkReply *r = m_nam.get(req(m_feed));
        connect(r, &QNetworkReply::finished, this, [this, r]() {
            r->deleteLater();
            if (r->error() != QNetworkReply::NoError) {
                fprintf(stderr, "p2000: %s\n", qPrintable(r->errorString()));
                if (!m_lastBackup.isValid() || m_lastBackup.secsTo(QDateTime::currentDateTimeUtc()) >= 30) pollBackup();
                return;
            }
            m_lastPoll = QDateTime::currentDateTimeUtc();
            const QString xml = QString::fromUtf8(r->readAll());
            QRegularExpressionMatchIterator it = QRegularExpression("<item>(.*?)</item>",
                                                     QRegularExpression::DotMatchesEverythingOption).globalMatch(xml);
            bool changed = false;
            while (it.hasNext()) {
                const QString item = it.next().captured(1);
                const QString msg = tag(item, "message").simplified();
                if (msg.isEmpty() || m_seen.contains(msg)) {
                    // a later capcode of the same alert may carry the coordinates
                    // (also when only a street lookup is pending for it: feed coordinates are exact)
                    if (!msg.isEmpty() && m_geo.value(msg, {0, 0}) == QPair<double, double>(0, 0) && !tag(item, "lat").isEmpty()) consider(item, msg, changed);
                    continue;
                }
                m_seen.insert(msg, QDateTime::currentDateTimeUtc());
                consider(item, msg, changed);
            }
            // forget messages after 2 h, alerts after 7 days
            const QDateTime now = QDateTime::currentDateTimeUtc();
            for (auto i = m_seen.begin(); i != m_seen.end();) {
                if (i.value().secsTo(now) > 7200) { m_geo.remove(i.key()); i = m_seen.erase(i); } else ++i;
            }
            const qsizetype before = m_alerts.size();
            m_alerts.removeIf([&](const Alert &a) { return a.when.secsTo(now) > 7 * 86400; });
            save(changed || before != m_alerts.size());
        });
    }

    void consider(const QString &item, const QString &msg, bool &changed) {
        QDateTime when = parseDate(tag(item, "pubDate"));
        if (!when.isValid()) when = QDateTime::currentDateTimeUtc();
        considerMsg(when, msg, kindOf(tag(item, "Dienst"), msg), tag(item, "lat").toDouble(), tag(item, "lon").toDouble(), changed);
    }

    void considerMsg(const QDateTime &when, const QString &msg, const QString &kind, double lat, double lon, bool &changed) {
        if (lat != 0 && lon != 0) {
            m_geo.insert(msg, {lat, lon});
            if (add(when, msg, kind, distance(lat, lon))) changed = true;
        } else if (!m_geo.contains(msg) && inMunicipality(msg)) {
            m_geo.insert(msg, {0, 0});
            geocode(when, msg, kind);
        }
    }

    // Backup source (same messages, no coordinates): p2000-online.net's latest 60, all regions
    void pollBackup() {
        m_lastBackup = QDateTime::currentDateTimeUtc();
        QNetworkRequest rq = req("https://www.p2000-online.net/p2000.py?brandweer=1&ambulance=1&politie=1&knrm=1&aantal=60");
        rq.setHeader(QNetworkRequest::UserAgentHeader, "Mozilla/5.0 (Linux; reMarkable) rmshell/1.0");
        QNetworkReply *r = m_nam.get(rq);
        connect(r, &QNetworkReply::finished, this, [this, r]() {
            r->deleteLater();
            if (r->error() != QNetworkReply::NoError) { fprintf(stderr, "p2000 backup: %s\n", qPrintable(r->errorString())); return; }
            m_lastPoll = QDateTime::currentDateTimeUtc();
            const QString html = QString::fromUtf8(r->readAll());
            static const QTimeZone nl("Europe/Amsterdam");
            QRegularExpressionMatchIterator it = QRegularExpression(
                "<td class=\"DT\">([^<]*)</td><td class=\"(\\w+)\">[^<]*</td><td class=\"Regio\">[^<]*</td><td class=\"Md\">([^<]*)</td>").globalMatch(html);
            bool changed = false;
            while (it.hasNext()) {
                const QRegularExpressionMatch m = it.next();
                QString msg = m.captured(3);
                msg.replace("&amp;", "&").replace("&#39;", "'").replace("&quot;", "\"").replace("&lt;", "<").replace("&gt;", ">");
                msg = msg.simplified();
                if (msg.isEmpty() || m_seen.contains(msg)) continue;
                m_seen.insert(msg, QDateTime::currentDateTimeUtc());
                const QDateTime local = QDateTime::fromString(m.captured(1).trimmed(), "dd-MM-yyyy HH:mm:ss");
                const QDateTime when = local.isValid() ? QDateTime(local.date(), local.time(), nl).toUTC() : QDateTime::currentDateTimeUtc();
                const QString c = m.captured(2);
                const QString kind = c == "Am" ? "Ambulance" : c == "Br" ? "Brandweer" : c == "Po" ? "Politie" : c == "Kn" ? "KNRM" : kindOf("", msg);
                considerMsg(when, msg, kind, 0, 0, changed);
            }
            save(changed);                           // also the heartbeat (tmpfs)
        });
    }

    bool add(const QDateTime &when, const QString &msg, const QString &kind, int dist) {
        if (dist > m_radius) return false;
        for (const Alert &a : std::as_const(m_alerts))
            if (a.msg == msg && qAbs(a.when.secsTo(when)) < 3600) return false;
        m_alerts.prepend(Alert{when.toUTC(), msg, kind, dist});
        std::sort(m_alerts.begin(), m_alerts.end(), [](const Alert &a, const Alert &b) { return a.when > b.when; });
        fprintf(stderr, "p2000: %d m: %s\n", dist, qPrintable(msg));
        return true;
    }

    // Does the message name the home municipality (p2000.conf "municipality=", plus "aliases=" short forms)? Without one set, no street lookups.
    bool inMunicipality(const QString &msg) const {
        if (m_municipality.isEmpty()) return false;
        auto squash = [](QString s) { return s.toLower().remove(QRegularExpression("[^a-z]")); };
        const QString m = squash(msg), name = squash(m_municipality);
        if (name.size() >= 3 && m.contains(name)) return true;
        for (const QString &a : m_aliases) if (a.size() >= 3 && m.contains(a)) return true;   // short forms in pager messages
        return false;
    }

    // No coordinates in the feed: find the street via PDOK (Dutch government geocoder),
    // accepting a hit only if that street name really occurs in the message.
    void geocode(const QDateTime &when, const QString &msg, const QString &kind) {
        QStringList words;
        for (const QString &w : msg.split(' ', Qt::SkipEmptyParts))
            if (!w.contains(QRegularExpression("\\d")) || QRegularExpression("^\\d{4}[A-Z]{2}$").match(w).hasMatch()) words << w;
        QUrl u("https://api.pdok.nl/bzk/locatieserver/search/v3_1/free");
        QUrlQuery q;
        q.addQueryItem("q", words.join(' '));
        q.addQueryItem("fq", "type:(weg OR postcode OR adres)");
        if (!m_municipality.isEmpty()) q.addQueryItem("fq", "gemeentenaam:\"" + m_municipality + "\"");
        q.addQueryItem("rows", "1");
        q.addQueryItem("fl", "straatnaam,postcode,centroide_ll");
        u.setQuery(q);
        QNetworkReply *r = m_nam.get(req(u.toString()));
        connect(r, &QNetworkReply::finished, this, [this, r, when, msg, kind]() {
            r->deleteLater();
            const QJsonObject d = QJsonDocument::fromJson(r->readAll()).object()
                                      .value("response").toObject().value("docs").toArray().first().toObject();
            const QString street = d.value("straatnaam").toString(), pc = d.value("postcode").toString();
            const bool match = (!street.isEmpty() && msg.contains(street, Qt::CaseInsensitive))
                            || (!pc.isEmpty() && msg.contains(pc, Qt::CaseInsensitive));
            QRegularExpressionMatch m = QRegularExpression("POINT\\(([-\\d.]+) ([-\\d.]+)\\)").match(d.value("centroide_ll").toString());
            if (!match || !m.hasMatch()) return;
            const double lon = m.captured(1).toDouble(), lat = m.captured(2).toDouble();
            m_geo.insert(msg, {lat, lon});
            if (add(when, msg, kind, distance(lat, lon))) save(true);
        });
    }

    void save(bool changed) {
        QDir().mkpath("/run/rmshell");        // heartbeat on tmpfs: the flash is only written for real changes
        QFile hb(POLL_FILE);
        if (hb.open(QIODevice::WriteOnly | QIODevice::Truncate)) hb.write(m_lastPoll.toString(Qt::ISODate).toUtf8());
        if (!changed && QFileInfo::exists(QString(DIR) + "/p2000.json")) return;
        QJsonArray arr;
        for (const Alert &a : std::as_const(m_alerts).mid(0, 80))
            arr.append(QJsonObject{{"when", a.when.toString(Qt::ISODate)}, {"msg", a.msg}, {"kind", a.kind}, {"dist", a.dist}});
        writeAtomic(QString(DIR) + "/p2000.json", QJsonDocument(QJsonObject{
            {"lastPoll", m_lastPoll.toString(Qt::ISODate)}, {"radius", m_radius}, {"items", arr}}).toJson(QJsonDocument::Compact));
    }
};
}

int runArticleTest(int argc, char **argv) {       // rmshell --article URL
    QCoreApplication app(argc, argv);
    Live live;
    QObject::connect(&live, &Live::articleReady, [&](const QString &, const QString &text, bool ok) {
        printf("ok=%d chars=%lld\n%s\n", ok, (long long)text.size(), qPrintable(text.left(900)));
        app.exit(ok ? 0 : 1);
    });
    live.fetchArticle(QString::fromLocal8Bit(argv[2]));
    return app.exec();
}

int runP2000Collector(int argc, char **argv) {
    QCoreApplication app(argc, argv);
    Collector c;
    if (!c.configured()) { fprintf(stderr, "p2000: set 'lat lon radius' in %s/p2000.conf\n", DIR); return 0; }   // not set up yet: stop quietly (Settings restarts it)
    return app.exec();
}
