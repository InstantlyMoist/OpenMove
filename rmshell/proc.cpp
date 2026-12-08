#include "proc.h"
#include <QThread>
#include <QDir>
#include <QFileInfo>
#include <QStorageInfo>
#include <QNetworkReply>
#include <cstdio>

LineProcess::LineProcess(QObject *parent) : QObject(parent) {
    m_quiet.setSingleShot(true);
    m_quiet.setInterval(150);
    connect(&m_quiet, &QTimer::timeout, this, [this]() { flush(true); });
}
LineProcess::~LineProcess() { stop(); }

bool LineProcess::start(const QString &program, const QStringList &args, const QString &workDir) {
    stop();
    m_proc = new QProcess(this);
    m_proc->setProcessChannelMode(QProcess::MergedChannels);
    if (!workDir.isEmpty()) m_proc->setWorkingDirectory(workDir);
    connect(m_proc, &QProcess::readyRead, this, [this]() { m_buf += m_proc->readAll(); flush(false); m_quiet.start(); });
    connect(m_proc, &QProcess::finished, this, [this](int code) {
        m_buf += m_proc->readAll(); flush(true);
        m_proc->deleteLater(); m_proc = nullptr;
        emit runningChanged(); emit finished(code);
    });
    m_proc->start(program, args);
    if (!m_proc->waitForStarted(3000)) {
        fprintf(stderr, "[rmshell] proc: can't start %s\n", qPrintable(program));
        m_proc->deleteLater(); m_proc = nullptr;
        emit finished(-1);
        return false;
    }
    emit runningChanged();
    return true;
}

void LineProcess::flush(bool all) {
    int nl;
    while ((nl = m_buf.indexOf('\n')) >= 0) {
        emit line(QString::fromUtf8(m_buf.left(nl)).remove('\r'));
        m_buf.remove(0, nl + 1);
    }
    if (all && !m_buf.isEmpty()) { emit partial(QString::fromUtf8(m_buf).remove('\r')); m_buf.clear(); }
}

void LineProcess::write(const QString &text) {
    if (m_proc && m_proc->state() == QProcess::Running) m_proc->write((text + "\n").toUtf8());
}

void LineProcess::stop() {
    if (!m_proc) return;
    QProcess *p = m_proc; m_proc = nullptr;
    p->disconnect(this);
    if (p->state() != QProcess::NotRunning) { p->terminate(); if (!p->waitForFinished(1500)) p->kill(); p->waitForFinished(500); }
    p->deleteLater();
    m_buf.clear();
    emit runningChanged();
}

bool LineProcess::exists(const QString &path) { return QFileInfo::exists(path); }
bool LineProcess::removePath(const QString &path) {
    if (path.isEmpty() || !path.startsWith("/home/root/") || path.contains("..")) return false;   // add-on folders only
    // never a whole home, app or library folder, even through a bad (empty) name
    static const QStringList keep{"/home/root", "/home/root/rmshell", "/home/root/rmnews", "/home/root/rmshell/data",
                                  "/home/root/.local", "/home/root/.local/share", "/home/root/.local/share/remarkable",
                                  "/home/root/.local/share/remarkable/xochitl", "/home/root/.config", "/home/root/.ssh"};
    if (keep.contains(QDir::cleanPath(path))) { fprintf(stderr, "[rmshell] removePath: refused %s\n", qPrintable(path)); return false; }
    QFileInfo fi(path);
    return fi.isDir() ? QDir(path).removeRecursively() : QFile::remove(path);
}
QStringList LineProcess::listDir(const QString &dir, const QStringList &patterns) {
    return QDir(dir).entryList(patterns, QDir::Files, QDir::Name | QDir::IgnoreCase);
}
double LineProcess::freeBytes(const QString &dir) {
    QString d = dir;
    while (!d.isEmpty() && !QFileInfo::exists(d)) d = QFileInfo(d).path();
    return double(QStorageInfo(d.isEmpty() ? "/home" : d).bytesAvailable());
}

FileDownload::FileDownload(QObject *parent) : QObject(parent) {}

void FileDownload::start(const QString &url, const QString &path, const QString &sha256) {
    if (m_reply) return;
    m_path = path; m_sha = sha256.toLower(); m_got = 0; m_total = 0; m_status = 0; setProperty("noSpace", false);
    QDir().mkpath(QFileInfo(path).path());
    m_file.setFileName(path + ".part");
    if (!m_file.open(QIODevice::ReadWrite)) { done(false, "Can't write to " + QFileInfo(path).path()); return; }
    m_have = m_file.size();
    m_lastSpaceCheck = -1;
    m_file.seek(m_have);
    QNetworkRequest rq{QUrl(url)};
    rq.setRawHeader("User-Agent", "OpenMove");
    rq.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    rq.setTransferTimeout(120000);
    if (m_have > 0) rq.setRawHeader("Range", "bytes=" + QByteArray::number(m_have) + "-");
    m_reply = m_net.get(rq);
    emit runningChanged();
    connect(m_reply, &QNetworkReply::metaDataChanged, this, [this]() {
        const int status = m_status = m_reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (m_have > 0 && status == 200) { m_file.resize(0); m_file.seek(0); m_have = 0; }   // server ignored Range: start over
    });
    connect(m_reply, &QNetworkReply::readyRead, this, [this]() {
        const QByteArray b = m_reply->readAll();
        if (m_status >= 400) return;                       // an error page, not the file
        if (m_file.write(b) != b.size()) { setProperty("noSpace", true); m_reply->abort(); return; }
        m_got += b.size();
    });
    connect(m_reply, &QNetworkReply::downloadProgress, this, [this](qint64 got, qint64 total) {
        Q_UNUSED(got);
        if (total > 0) m_total = m_have + total;
        if (m_total > 0 && (m_lastSpaceCheck < 0 || m_got - m_lastSpaceCheck >= 8 * 1024 * 1024)) {      // statvfs: first signal, then every ~8 MB
            m_lastSpaceCheck = m_got;
            if (QStorageInfo(QFileInfo(m_path).path()).bytesAvailable() < (m_total - m_have - m_got) + 50 * 1024 * 1024) {
                setProperty("noSpace", true); m_reply->abort(); return;
            }
        }
        emit progress();
    });
    connect(m_reply, &QNetworkReply::finished, this, [this]() {
        QNetworkReply *r = m_reply; m_reply = nullptr;
        r->deleteLater();
        const QByteArray rest = r->readAll();
        if (m_status < 400) { m_file.write(rest); m_got += rest.size(); }
        m_file.close();
        emit runningChanged();
        // 416: the .part already holds everything (stopped between the last byte and the rename): check it and finish
        const bool whole = m_status == 416 && m_have > 0;
        if (whole) m_total = m_have;
        else if (r->error() == QNetworkReply::OperationCanceledError) { done(false, property("noSpace").toBool() ? "Not enough free space on the tablet." : "Stopped. Start again to continue where it left off."); return; }
        if (!whole && r->error() != QNetworkReply::NoError) { done(false, "Download failed: " + r->errorString() + ". Start again to continue."); return; }
        if (m_sha.isEmpty()) { finish(); return; }
        // the checksum of a big file takes seconds: hash on a worker thread, finish when it is done
        const QString part = m_path + ".part";
        auto *t = QThread::create([this, part] {
            QFile f(part);
            QCryptographicHash h(QCryptographicHash::Sha256);
            if (f.open(QIODevice::ReadOnly)) h.addData(&f);
            const QString hex = QString::fromLatin1(h.result().toHex());
            QMetaObject::invokeMethod(this, [this, hex] {
                if (hex != m_sha) { QFile::remove(m_path + ".part"); done(false, "The download is damaged (checksum mismatch). Try again."); return; }
                finish();
            }, Qt::QueuedConnection);
        });
        connect(t, &QThread::finished, t, &QObject::deleteLater);
        t->start();
    });
}

void FileDownload::finish() {
    QFile::remove(m_path);
    if (!QFile::rename(m_path + ".part", m_path)) { done(false, "Couldn't save " + m_path); return; }
    done(true, "Done");
}

void FileDownload::cancel() { if (m_reply) m_reply->abort(); }

void FileDownload::done(bool ok, const QString &msg) {
    if (m_file.isOpen()) m_file.close();
    emit progress();
    emit finished(ok, msg);
}
