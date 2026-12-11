#include "i18n.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QLocale>
#include <QJsonDocument>
#include <QJsonObject>
#include <QVariantMap>
#include <algorithm>

static QJsonObject readLang(const QString &path) {
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) return {};
    return QJsonDocument::fromJson(f.readAll()).object();
}

I18n::I18n(const QStringList &dirs, QObject *parent) : QObject(parent), m_dirs(dirs) {
    // the list: every <code>.json with a "_name", later folders win; English (the source text) first
    QHash<QString, QVariantMap> found;
    int total = 0;
    for (const QString &d : m_dirs)
        for (const QFileInfo &f : QDir(d).entryInfoList({"*.json"}, QDir::Files | QDir::Readable)) {
            const QString code = f.completeBaseName();
            if (code == "en" || code.startsWith('_')) continue;
            const QJsonObject o = readLang(f.filePath());
            const QString name = o.value("_name").toString();
            if (name.isEmpty()) continue;
            int n = 0;
            for (auto it = o.begin(); it != o.end(); ++it) if (!it.key().startsWith('_') && !it.value().toString().isEmpty()) ++n;
            found.insert(code, QVariantMap{{"code", code}, {"name", name}, {"count", n}});
        }
    for (const QVariantMap &m : found) total = qMax(total, m.value("count").toInt());
    QList<QVariantMap> list = found.values();
    std::sort(list.begin(), list.end(), [](const QVariantMap &a, const QVariantMap &b) { return a.value("name").toString().compare(b.value("name").toString(), Qt::CaseInsensitive) < 0; });
    m_languages << QVariantMap{{"code", "en"}, {"name", "English"}, {"done", 1.0}};
    for (QVariantMap m : list) { m["done"] = total ? m.value("count").toDouble() / total : 0.0; m_languages << m; }
}

QString I18n::fileFor(const QString &code) const {
    QString path;
    for (const QString &d : m_dirs) if (QFile::exists(d + "/" + code + ".json")) path = d + "/" + code + ".json";
    return path;
}

void I18n::setLang(const QString &code) {
    const QString c = code.isEmpty() ? "en" : code;
    if (c == m_lang) return;
    m_dict.clear(); m_tmpls.clear(); m_cache.clear();
    m_lang = "en";
    const QString path = c == "en" ? QString() : fileFor(c);
    if (!path.isEmpty()) {
        m_lang = c;
        const QJsonObject o = readLang(path);
        static const QRegularExpression ph("%([1-9])");
        for (auto it = o.begin(); it != o.end(); ++it) {
            const QString k = it.key(), v = it.value().toString();
            if (k.startsWith('_') || v.isEmpty()) continue;
            m_dict.insert(k, v);
            if (!k.contains(ph)) continue;
            // "You win by %1 points" -> ^You win by (.+?) points$, so a finished English sentence finds it too
            QString pat; int last = 0; QList<int> order;
            auto m = ph.globalMatch(k);
            while (m.hasNext()) {
                const auto x = m.next();
                pat += QRegularExpression::escape(k.mid(last, x.capturedStart() - last)) + "(.+?)";
                order << x.captured(1).toInt();
                last = x.capturedEnd();
            }
            pat += QRegularExpression::escape(k.mid(last));
            QString out = v;   // the translation with %n renumbered to the capture order
            for (int i = 0; i < order.size(); ++i) out.replace("%" + QString::number(order[i]), QString(QChar(0xE000 + i)));
            for (int i = 0; i < order.size(); ++i) out.replace(QChar(0xE000 + i), "\\" + QString::number(i + 1));
            m_tmpls << Tmpl{QRegularExpression("^" + pat + "$", QRegularExpression::DotMatchesEverythingOption), out};
        }
        // longer (more specific) templates first
        std::sort(m_tmpls.begin(), m_tmpls.end(), [](const Tmpl &a, const Tmpl &b) { return a.re.pattern().size() > b.re.pattern().size(); });
    }
    // day and month names in Qt.formatDate / toLocaleString follow the language (English keeps the British style)
    QLocale::setDefault(QLocale(m_lang == "en" ? QStringLiteral("en_GB") : m_lang));
    emit langChanged();
}

QString I18n::t(const QString &s, const QVariantList &args) const {
    QString out = s;
    if (m_lang != "en" && !s.isEmpty()) {
        auto it = m_dict.constFind(s);
        if (it != m_dict.constEnd()) out = it.value();
        else if (args.isEmpty()) {
            auto c = m_cache.constFind(s);
            if (c != m_cache.constEnd()) out = c.value();
            else {
                for (const Tmpl &tm : m_tmpls) {
                    const auto m = tm.re.match(s);
                    if (!m.hasMatch()) continue;
                    out = tm.out;
                    for (int i = m.lastCapturedIndex(); i >= 1; --i) {
                        // the filled-in part may itself be translatable ("Monday", "Easy")
                        const QString part = m.captured(i);
                        out.replace("\\" + QString::number(i), m_dict.value(part, part));
                    }
                    break;
                }
                if (m_cache.size() > 4000) m_cache.clear();   // clocks and scores make endless new strings
                m_cache.insert(s, out);
            }
        }
    }
    // "Check##poker": a context after ## tells apart words that translate differently; it's never shown
    const int ctx = out.indexOf(QLatin1String("##"));
    if (ctx >= 0) out.truncate(ctx);
    for (int i = args.size(); i >= 1; --i) out.replace("%" + QString::number(i), args.at(i - 1).toString());
    return out;
}
