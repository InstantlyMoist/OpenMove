#include "fonts.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QFontDatabase>
#include <QVariantMap>
#include <algorithm>

static const QStringList BUILT_IN = {"EB Garamond", "Noto Sans"};

Fonts::Fonts(const QString &home, const QString &includedDir, QObject *parent) : QObject(parent), m_dir(home + "/fonts/user") {
    for (const QFileInfo &f : QDir(includedDir).entryInfoList({"*.ttf", "*.otf"}, QDir::Files | QDir::Readable)) {
        const int id = QFontDatabase::addApplicationFont(f.filePath());
        if (id >= 0) for (const QString &fam : QFontDatabase::applicationFontFamilies(id)) if (!m_included.contains(fam)) m_included << fam;
    }
    QDir().mkpath(m_dir);
    m_later.setSingleShot(true);
    m_later.setInterval(800);   // a copy over USB or a slow upload writes in pieces: wait until it settles
    connect(&m_later, &QTimer::timeout, this, &Fonts::rescan);
    connect(&m_watch, &QFileSystemWatcher::directoryChanged, this, [this]() { m_later.start(); });
    if (QFileInfo(m_dir).isDir()) m_watch.addPath(m_dir);
    rescan();
}

bool Fonts::isFontName(const QString &n) {
    if (n.isEmpty() || n.contains('/') || n.contains('\\') || n.startsWith('.')) return false;
    const QString s = QFileInfo(n).suffix().toLower();
    return s == "ttf" || s == "otf" || s == "ttc";
}

QString Fonts::sniffExtension(const QByteArray &h) {
    if (h.size() < 4) return QString();
    if (h.startsWith(QByteArray("\x00\x01\x00\x00", 4)) || h.startsWith("true")) return "ttf";
    if (h.startsWith("OTTO")) return "otf";
    if (h.startsWith("ttcf")) return "ttc";
    return QString();
}

void Fonts::rescan() {
    if (m_watch.directories().isEmpty() && QFileInfo(m_dir).isDir()) m_watch.addPath(m_dir);
    QStringList now;
    for (const QFileInfo &f : QDir(m_dir).entryInfoList(QDir::Files | QDir::Readable))
        if (isFontName(f.fileName()) && f.size() > 0) now << f.fileName();
    bool any = false;
    for (const QString &file : m_ids.keys())
        if (!now.contains(file)) {
            if (m_ids.value(file) >= 0) QFontDatabase::removeApplicationFont(m_ids.value(file));
            m_ids.remove(file); m_families.remove(file); any = true;
        }
    for (const QString &file : now)
        if (!m_ids.contains(file)) {
            const int id = QFontDatabase::addApplicationFont(m_dir + "/" + file);
            m_ids.insert(file, id);
            m_families.insert(file, id >= 0 ? QFontDatabase::applicationFontFamilies(id) : QStringList());
            any = true;
        }
    if (any) emit changed();
}

QStringList Fonts::families() const {
    QStringList extra;
    for (const QString &f : m_included) if (!BUILT_IN.contains(f) && !extra.contains(f)) extra << f;
    for (const QStringList &l : m_families)
        for (const QString &f : l) if (!BUILT_IN.contains(f) && !extra.contains(f)) extra << f;
    std::sort(extra.begin(), extra.end(), [](const QString &a, const QString &b) { return a.compare(b, Qt::CaseInsensitive) < 0; });
    return BUILT_IN + extra;
}

QVariantList Fonts::uploaded() const {
    QStringList files = m_ids.keys();
    std::sort(files.begin(), files.end(), [](const QString &a, const QString &b) { return a.compare(b, Qt::CaseInsensitive) < 0; });
    QVariantList out;
    for (const QString &f : files)
        out << QVariantMap{{"file", f}, {"family", m_families.value(f).value(0)}, {"size", QFileInfo(m_dir + "/" + f).size()}};
    return out;
}

bool Fonts::remove(const QString &file) {
    if (!isFontName(file) || !QFile::exists(m_dir + "/" + file)) return false;
    const bool ok = QFile::remove(m_dir + "/" + file);
    rescan();
    return ok;
}
