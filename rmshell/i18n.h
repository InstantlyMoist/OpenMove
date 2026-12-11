// Languages. Each language is one JSON file named after its code, e.g. nl.json:
//   { "_name": "Nederlands", "Settings": "Instellingen", "Battery %1%": "Accu %1%", ... }
// Keys are the English text. %1..%9 are filled in by t(); a key with them is also a template that a finished
// English sentence (made in a JavaScript library, say) is matched against. Files are read from the OpenMove
// languages folder (qml/i18n) and from <RMSHELL_HOME>/i18n, so a new language is just a new file. Anything
// missing stays English. A key may end in ##context ("Check##poker") when one English word needs two translations;
// the context is never shown.
#pragma once
#include <QObject>
#include <QHash>
#include <QList>
#include <QRegularExpression>
#include <QStringList>
#include <QVariantList>

class I18n : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString lang READ lang WRITE setLang NOTIFY langChanged)   // "en" or a file's code
    Q_PROPERTY(QVariantList languages READ languages CONSTANT)          // [{code, name, done}] English first, done = share translated
    Q_PROPERTY(QString userDir READ userDir CONSTANT)                    // where your own language files go
public:
    I18n(const QStringList &dirs, QObject *parent = nullptr);
    QString lang() const { return m_lang; }
    void setLang(const QString &code);
    QVariantList languages() const { return m_languages; }
    QString userDir() const { return m_dirs.value(m_dirs.size() - 1); }
    Q_INVOKABLE QString t(const QString &s, const QVariantList &args = {}) const;
signals:
    void langChanged();
private:
    struct Tmpl { QRegularExpression re; QString out; };
    QStringList m_dirs;
    QString m_lang = "en";
    QVariantList m_languages;
    QHash<QString, QString> m_dict;
    QList<Tmpl> m_tmpls;
    mutable QHash<QString, QString> m_cache;   // template matches, per language
    QString fileFor(const QString &code) const;
};
