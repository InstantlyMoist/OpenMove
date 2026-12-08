#pragma once
// Folder paths for the document apps (Comics, Sheet Music). home is the launcher's data folder
// (/home/root/rmshell, or RMSHELL_HOME for tests). The rmdoc helper (bsdtar + mutool) is in <home>/rmdoc/.
//   DocPaths { id: dp }   dp.home  dp.rmdoc (the rmdoc script)
#include <QObject>
#include <QString>

class DocPaths : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString home READ home CONSTANT)
    Q_PROPERTY(QString rmdoc READ rmdoc CONSTANT)
public:
    explicit DocPaths(QObject *parent = nullptr) : QObject(parent) {}
    QString home() const;
    QString rmdoc() const;
};
