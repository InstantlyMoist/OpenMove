#pragma once
// TabletFiles: file helpers for Tablet Link (sending and receiving files in base64 chunks over LanLink).
//   TabletFiles { id: tf }
//   tf.home                          the launcher's data folder (/home/root/rmshell, or RMSHELL_HOME)
//   tf.size(path)                    file size in bytes, -1 if missing
//   tf.readB64(path, offset, length) base64 of one piece of a file (at most 1 MB)
//   tf.appendB64(path, base64)       decode and append to a file (creates folders)
//   tf.moveFile(from, to)            rename, replacing "to" (creates folders)
//   tf.removeFile(path)
//   tf.mkpath(dir)
// Every path must be inside tf.home; anything else is refused.
#include <QObject>

class TabletFiles : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString home READ home CONSTANT)
public:
    explicit TabletFiles(QObject *parent = nullptr);
    QString home() const { return m_home; }
    Q_INVOKABLE double size(const QString &path) const;
    Q_INVOKABLE QString readB64(const QString &path, double offset, int length) const;
    Q_INVOKABLE bool appendB64(const QString &path, const QString &data);
    Q_INVOKABLE bool moveFile(const QString &from, const QString &to);
    Q_INVOKABLE bool removeFile(const QString &path);
    Q_INVOKABLE bool mkpath(const QString &dir);
private:
    bool inside(const QString &p) const;
    QString m_home;
};
