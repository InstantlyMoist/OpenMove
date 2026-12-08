#pragma once
// Small helpers for QML apps that need a native program or a big download.
//
// LineProcess: runs a program and talks to it line by line (text adventures with dfrotz, kiwix-serve, engines).
//   LineProcess { id: p; onLine: (text) => ...; onFinished: (code) => ... }
//   p.start("/home/root/rmshell/if/dfrotz", ["-m", "game.z5"]); p.write("look"); p.stop()
//   Output without a trailing newline (a prompt like ">") arrives as `partial` after 150 ms of quiet.
//
// FileDownload: downloads a URL to a file with progress, resumes a partial download, optional SHA-256 check.
//   FileDownload { id: d; onFinished: (ok, message) => ... }
//   d.start(url, "/home/root/rmshell/wiki/x.zim", "")   // path; expected sha256 or ""
//   d.received / d.total (bytes), d.running, d.cancel()
//   Writes to <path>.part and renames when complete; a later start() with the same path continues the .part.
#include <QObject>
#include <QProcess>
#include <QTimer>
#include <QFile>
#include <QNetworkAccessManager>
#include <QCryptographicHash>
#include <QStringList>
class QNetworkReply;

class LineProcess : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
public:
    explicit LineProcess(QObject *parent = nullptr);
    ~LineProcess() override;
    bool running() const { return m_proc && m_proc->state() != QProcess::NotRunning; }
    Q_INVOKABLE bool start(const QString &program, const QStringList &args, const QString &workDir = QString());
    Q_INVOKABLE void write(const QString &text);          // a newline is added
    Q_INVOKABLE void stop();
    Q_INVOKABLE static bool exists(const QString &path);  // file exists (for "is it installed?")
    Q_INVOKABLE static bool removePath(const QString &path);   // delete a file or a folder (uninstalling an add-on)
    Q_INVOKABLE static QStringList listDir(const QString &dir, const QStringList &patterns);  // file names, sorted
    Q_INVOKABLE static double freeBytes(const QString &dir);
signals:
    void line(const QString &text);
    void partial(const QString &text);
    void finished(int code);
    void runningChanged();
private:
    void flush(bool all);
    QProcess *m_proc = nullptr;
    QByteArray m_buf;
    QTimer m_quiet;
};

class FileDownload : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
    Q_PROPERTY(double received READ received NOTIFY progress)
    Q_PROPERTY(double total READ total NOTIFY progress)
public:
    explicit FileDownload(QObject *parent = nullptr);
    bool running() const { return m_reply != nullptr; }
    double received() const { return double(m_have + m_got); }
    double total() const { return double(m_total); }
    Q_INVOKABLE void start(const QString &url, const QString &path, const QString &sha256);
    Q_INVOKABLE void cancel();                            // keeps the .part to continue later
signals:
    void progress();
    void finished(bool ok, const QString &message);
    void runningChanged();
private:
    void done(bool ok, const QString &msg);
    void finish();
    QNetworkAccessManager m_net;
    QNetworkReply *m_reply = nullptr;
    QFile m_file;
    QString m_path, m_sha;
    qint64 m_have = 0, m_got = 0, m_total = 0, m_lastSpaceCheck = -1;
    int m_status = 0;
};
