#include "tabletfiles.h"
#include <QFile>
#include <QFileInfo>
#include <QDir>
#include <QByteArray>

static const int MAX_PIECE = 1024 * 1024;

TabletFiles::TabletFiles(QObject *parent) : QObject(parent) {
    const QByteArray env = qgetenv("RMSHELL_HOME");
    QString h = env.isEmpty() ? QString("/home/root/rmshell") : QString::fromLocal8Bit(env);
    while (h.size() > 1 && h.endsWith('/')) h.chop(1);
    m_home = QDir::cleanPath(h);
}

bool TabletFiles::inside(const QString &p) const {
    if (p.isEmpty() || p.contains(QChar(0))) return false;
    const QString c = QDir::cleanPath(p);
    return c.startsWith(m_home + "/") && !c.contains("/../");
}

double TabletFiles::size(const QString &path) const {
    if (!inside(path)) return -1;
    const QFileInfo fi(path);
    return fi.isFile() ? double(fi.size()) : -1;
}

QString TabletFiles::readB64(const QString &path, double offset, int length) const {
    if (!inside(path) || length <= 0 || length > MAX_PIECE || offset < 0) return QString();
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly) || !f.seek(qint64(offset))) return QString();
    return QString::fromLatin1(f.read(length).toBase64());
}

bool TabletFiles::appendB64(const QString &path, const QString &data) {
    if (!inside(path)) return false;
    if (data.size() > MAX_PIECE * 4 / 3 + 8) return false;
    const QByteArray raw = QByteArray::fromBase64(data.toLatin1());
    if (raw.isEmpty() || raw.size() > MAX_PIECE) return false;
    QDir().mkpath(QFileInfo(path).absolutePath());
    QFile f(path);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Append)) return false;
    return f.write(raw) == raw.size();
}

bool TabletFiles::moveFile(const QString &from, const QString &to) {
    if (!inside(from) || !inside(to)) return false;
    QDir().mkpath(QFileInfo(to).absolutePath());
    if (QFile::exists(to)) QFile::remove(to);
    return QFile::rename(from, to);
}

bool TabletFiles::removeFile(const QString &path) {
    if (!inside(path)) return false;
    return QFile::remove(path);
}

bool TabletFiles::mkpath(const QString &dir) {
    if (!inside(dir)) return false;
    return QDir().mkpath(dir);
}
