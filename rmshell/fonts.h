// Fonts besides the two built-in ones: the ones that ship with OpenMove (qml/fonts, read only) and your own
// .ttf/.otf/.ttc files in <RMSHELL_HOME>/fonts/user, uploaded from the phone page or copied over USB. Your own are
// loaded at start and whenever the folder changes. Settings › Fonts picks which family the launcher uses for text
// (serif role) and for labels and buttons (sans role).
#pragma once
#include <QObject>
#include <QHash>
#include <QStringList>
#include <QVariantList>
#include <QFileSystemWatcher>
#include <QTimer>

class Fonts : public QObject {
    Q_OBJECT
    Q_PROPERTY(QStringList families READ families NOTIFY changed)   // the two built-in families, then the included and uploaded ones (sorted)
    Q_PROPERTY(QStringList included READ included CONSTANT)          // families that ship with OpenMove
    Q_PROPERTY(QVariantList uploaded READ uploaded NOTIFY changed)  // [{file, family, size}] in the user folder, family "" if unreadable
    Q_PROPERTY(QString dir READ dir CONSTANT)
public:
    Fonts(const QString &home, const QString &includedDir, QObject *parent = nullptr);
    QStringList included() const { return m_included; }
    QStringList families() const;
    QVariantList uploaded() const;
    QString dir() const { return m_dir; }
    QStringList familiesOf(const QString &file) const { return m_families.value(file); }
    Q_INVOKABLE bool remove(const QString &file);   // delete one uploaded font file
    Q_INVOKABLE void rescan();                      // load new files, unload removed ones
    static bool isFontName(const QString &name);    // a plain file name ending in .ttf/.otf/.ttc
    static QString sniffExtension(const QByteArray &head);   // "ttf", "otf", "ttc" or "" from the first bytes
signals:
    void changed();
private:
    QString m_dir;
    QStringList m_included;
    QHash<QString, int> m_ids;               // file -> QFontDatabase id (-1: could not be read)
    QHash<QString, QStringList> m_families;  // file -> families it adds
    QFileSystemWatcher m_watch;
    QTimer m_later;
};
