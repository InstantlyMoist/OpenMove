#include "gb.h"
#include "epfb.h"
#include <QProcess>
#include <QPainter>
#include <QFile>
#include <QDir>
#include <QFileInfo>
#include <QSaveFile>
#include <QNetworkReply>
#include <QDateTime>
#include <cstdio>
#include <fcntl.h>
#include <unistd.h>
#include <sys/mman.h>
#include <sys/stat.h>

static const char *FB = "/tmp/rmgb.fb", *KEYS = "/tmp/rmgb.keys";
struct GbHeader { uint32_t magic, frame, w, h; };

// free games: homebrew whose authors allow sharing, downloaded from their own releases on request
static const struct { const char *file, *url; } FREE_GAMES[] = {
    {"Libbet and the Magic Floor.gb", "https://github.com/pinobatch/libbet/releases/download/v0.08/libbet.gb"},   // zlib, Damian Yerrick
    {"uCity.gbc", "https://github.com/AntonioND/ucity/releases/download/v1.3/ucity.gbc"},                         // GPL-3.0, Antonio Niño Díaz
};

GbView::GbView(QQuickItem *parent) : QQuickPaintedItem(parent) {
    m_dir = (qEnvironmentVariableIsEmpty("RMSHELL_HOME") ? QString("/home/root/rmshell") : qEnvironmentVariable("RMSHELL_HOME")) + "/gb";
    QDir().mkpath(m_dir + "/roms");
    QDir().mkpath(m_dir + "/saves");
    m_poll.setInterval(15);
    connect(&m_poll, &QTimer::timeout, this, &GbView::poll);
    rescan();
}
GbView::~GbView() { stop(); }

bool GbView::installed() const { return QFile::exists(m_dir + "/rmgb") && QFile::exists(m_dir + "/boot/dmg_boot.bin"); }
void GbView::setMode(int m) { if (m != m_mode) { m_mode = m; m_last.clear(); m_lastFrame = 0; emit modeChanged(); } }

void GbView::rescan() {
    QVariantList list;
    const QFileInfoList files = QDir(m_dir + "/roms").entryInfoList({"*.gb", "*.gbc", "*.GB", "*.GBC"}, QDir::Files, QDir::Name | QDir::IgnoreCase);
    for (const QFileInfo &fi : files) {
        bool color = false;
        QFile f(fi.filePath());
        if (f.open(QIODevice::ReadOnly) && f.seek(0x143)) { char c = 0; f.getChar(&c); color = (uchar(c) & 0x80) != 0; }
        const QString base = fi.completeBaseName();
        const bool saved = QFile::exists(m_dir + "/saves/" + base + ".sav") || QFile::exists(m_dir + "/saves/" + base + ".state");
        list << QVariantMap{{"file", fi.fileName()}, {"name", QString(base).replace('_', ' ')}, {"color", color}, {"saved", saved}};
    }
    m_games = list;
    emit gamesChanged();
}

void GbView::start(const QString &file) {
    if (m_proc || !installed() || file.contains('/') || !QFile::exists(m_dir + "/roms/" + file)) return;
    ::unlink(FB); ::unlink(KEYS);
    ::mkfifo(KEYS, 0600);
    m_keyFd = ::open(KEYS, O_RDWR | O_NONBLOCK | O_CLOEXEC);   // RDWR: never blocks, keeps the pipe open
    m_rom = file;
    m_proc = new QProcess(this);
    m_proc->setWorkingDirectory(m_dir);
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    const bool audioInstalled = QFile::exists(QFileInfo(m_dir).path() + "/audio/rootfs/usr/bin/aplay");
    if (audioInstalled) env.insert("RMGB_AUDIO", "1");
    m_proc->setProcessEnvironment(env);
    m_proc->setProcessChannelMode(QProcess::SeparateChannels);
    m_proc->setReadChannel(QProcess::StandardOutput);
    connect(m_proc, &QProcess::readyReadStandardOutput, this, [this]() {
        const QByteArray pcm = m_proc->readAllStandardOutput();          // the game's sound: on to the headphones, or dropped
        if (m_sound && !m_audio && QDateTime::currentMSecsSinceEpoch() >= m_audioNext) startSound();
        if (m_audio && m_audio->state() == QProcess::Running && m_audio->bytesToWrite() < 192000) m_audio->write(pcm);
    });
    connect(m_proc, &QProcess::readyReadStandardError, this, [this]() { fprintf(stderr, "[rmshell] gb: %s", m_proc->readAllStandardError().constData()); });
    connect(m_proc, &QProcess::finished, this, [this]() { stop(); emit finished(); });
    connect(m_proc, &QProcess::errorOccurred, this, [this](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) { stop(); emit finished(); } });
    m_proc->start(m_dir + "/rmgb", {m_dir + "/roms/" + file, m_dir + "/saves", m_dir + "/boot"});
    m_last.clear(); m_lastFrame = 0; m_frames = 0; m_fpsClock.start(); m_sincePresent.start();
    m_poll.start();
    emit runningChanged();
}

void GbView::stop() {
    m_poll.stop();
    stopSound();
    m_last.clear();
    if (m_proc) {
        QProcess *p = m_proc; m_proc = nullptr;
        p->disconnect(this);
        if (p->state() != QProcess::NotRunning) { p->terminate(); if (!p->waitForFinished(2000)) p->kill(); p->waitForFinished(500); }   // TERM: it saves first
        p->deleteLater();
        emit runningChanged();
        rescan();
    }
    if (m_map) { ::munmap(m_map, m_mapSize); m_map = nullptr; }
    if (m_fbFd >= 0) { ::close(m_fbFd); m_fbFd = -1; }
    if (m_keyFd >= 0) { ::close(m_keyFd); m_keyFd = -1; }
}

void GbView::setSound(bool s) {
    if (s == m_sound) return;
    m_sound = s;
    if (!s) stopSound();
    emit soundChanged();
}
void GbView::startSound() {
    const QString home = QFileInfo(m_dir).path();
    m_audio = new QProcess(this);
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    env.insert("OM_AUDIO", home + "/audio");
    m_audio->setProcessEnvironment(env);
    m_audio->setProcessChannelMode(QProcess::ForwardedErrorChannel);
    connect(m_audio, &QProcess::finished, this, [this]() {
        // no headphones (or they went away): try again in a few seconds while sound is on
        if (m_audio) { m_audio->deleteLater(); m_audio = nullptr; }
        m_audioNext = QDateTime::currentMSecsSinceEpoch() + 5000;
    });
    m_audio->start("/bin/sh", {home + "/audio-run.sh", "pcm"});
}
void GbView::stopSound() {
    if (!m_audio) return;
    QProcess *a = m_audio; m_audio = nullptr;
    a->disconnect(this);
    a->closeWriteChannel();
    if (!a->waitForFinished(800)) a->kill();
    a->deleteLater();
}

void GbView::key(int code, bool down) {
    if (m_keyFd < 0) return;
    unsigned char b[2] = {(unsigned char)(down ? 1 : 0), (unsigned char)code};
    if (::write(m_keyFd, b, 2) != 2) {}
}
void GbView::saveState() { key(100, true); say("Saved."); QTimer::singleShot(2500, this, [this]() { if (m_message == "Saved.") say(""); }); }
void GbView::loadState() {
    if (!QFile::exists(m_dir + "/saves/" + QFileInfo(m_rom).completeBaseName() + ".state")) { say("Nothing saved yet: tap Save first."); return; }
    key(101, true); say("");
}

void GbView::poll() {
    if (!m_map) {
        m_fbFd = ::open(FB, O_RDONLY | O_CLOEXEC);
        if (m_fbFd < 0) return;
        struct stat st; ::fstat(m_fbFd, &st);
        if (st.st_size < (off_t)sizeof(GbHeader) + 160 * 144 * 4) { ::close(m_fbFd); m_fbFd = -1; return; }
        m_mapSize = st.st_size;
        m_map = ::mmap(nullptr, m_mapSize, PROT_READ, MAP_SHARED, m_fbFd, 0);
        if (m_map == MAP_FAILED) { m_map = nullptr; ::close(m_fbFd); m_fbFd = -1; return; }
    }
    const GbHeader *h = static_cast<const GbHeader *>(m_map);
    if (h->magic != 0x594f4247 || h->frame == m_lastFrame) return;
    const int minGap = m_mode == 2 ? 350 : 80;           // let the panel finish the previous update
    if (m_sincePresent.elapsed() < minGap) return;
    const uint32_t *px = reinterpret_cast<const uint32_t *>(h + 1);
    // skip frames identical to the one on screen (menus, text): no needless flashing
    const QByteArray now(reinterpret_cast<const char *>(px), 160 * 144 * 4);
    m_lastFrame = h->frame;
    if (now == m_last && !m_frame.isNull()) return;
    m_last = now;
    render(px, h->w, h->h);
    m_sincePresent.restart();
    m_frames++;
    if (m_fpsClock.elapsed() >= 2000) { m_fps = qRound(m_frames * 1000.0 / m_fpsClock.elapsed()); m_frames = 0; m_fpsClock.restart(); emit fpsChanged(); }
}

void GbView::render(const uint32_t *px, int w, int h) {
    const int W = int(width()), H = int(height());
    if (W <= 0 || H <= 0) return;
    if (m_frame.size() != QSize(W, H)) m_frame = QImage(W, H, QImage::Format_RGB32);
    static const uint8_t bayer[4][4] = {{0, 8, 2, 10}, {12, 4, 14, 6}, {3, 11, 1, 9}, {15, 7, 13, 5}};
    for (int y = 0; y < H; y++) {
        const uint32_t *src = px + (y * h / H) * w;
        uint32_t *dst = reinterpret_cast<uint32_t *>(m_frame.scanLine(y));
        for (int x = 0; x < W; x++) {
            const uint32_t c = src[x * w / W];
            if (m_mode == 2) { dst[x] = 0xff000000u | c; continue; }
            int l = (((c >> 16) & 255) * 77 + ((c >> 8) & 255) * 150 + (c & 255) * 29) >> 8;
            if (m_mode == 0) l = l * 17 / 16 > bayer[(y / 2) & 3][(x / 2) & 3] * 16 + 8 ? 255 : 0;
            dst[x] = 0xff000000u | (l << 16) | (l << 8) | l;
        }
    }
    QImage *target = epTarget();
    EPFramebuffer *fb = EPFramebuffer::instance();
    if (!target || !fb) { update(); return; }
    const QPoint o = mapToScene(QPointF(0, 0)).toPoint();
    { QPainter p(target); p.drawImage(o, m_frame); }
    fb->swapBuffers(QRect(o, m_frame.size()), m_mode == 2 ? EPContent : EPAnimation, {});
}

void GbView::paint(QPainter *p) {
    if (m_frame.isNull()) p->fillRect(boundingRect(), QColor("#c8c8c0"));
    else p->drawImage(0, 0, m_frame);
}

void GbView::downloadFreeGames() {
    if (m_dl) return;
    for (const auto &g : FREE_GAMES) {
        const QString path = m_dir + "/roms/" + g.file;
        if (QFile::exists(path)) continue;
        m_dl++;
        QNetworkRequest rq{QUrl(g.url)};
        rq.setRawHeader("User-Agent", "OpenMove");
        rq.setTransferTimeout(60000);
        rq.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
        QNetworkReply *r = m_net.get(rq);
        connect(r, &QNetworkReply::finished, this, [this, r, path]() {
            r->deleteLater();
            const QByteArray data = r->readAll();
            if (r->error() == QNetworkReply::NoError && data.size() >= 32768 && data.size() <= 8 * 1024 * 1024) {
                QSaveFile f(path);
                if (f.open(QIODevice::WriteOnly)) { f.write(data); f.commit(); }
            } else fprintf(stderr, "[rmshell] gb: download failed: %s\n", qPrintable(r->errorString()));
            if (--m_dl == 0) { rescan(); say(m_games.isEmpty() ? "Couldn't download the games. Check Wi-Fi and try again." : ""); }
            else say(QString("Downloading… %1 left").arg(m_dl));
        });
    }
    if (m_dl) say(QString("Downloading… %1 left").arg(m_dl));
}
