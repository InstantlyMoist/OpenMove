#include "player.h"
#include "bt.h"
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QDateTime>
#include <QNetworkReply>
#include <QRandomGenerator>
#include <QRegularExpression>
#include <QSaveFile>
#include <algorithm>

static QVariantMap trackFrom(const QString &rel, qint64 size) {
    // "Artist - Title.mp3" (the usual download name); otherwise the file name is the title
    QString base = QFileInfo(rel).completeBaseName().replace('_', ' ');
    QString artist, title = base;
    const int dash = base.indexOf(" - ");
    if (dash > 0) { artist = base.left(dash).trimmed(); title = base.mid(dash + 3).trimmed(); }
    else if (rel.contains('/')) artist = rel.section('/', -2, -2);   // Artist/Song.mp3
    return {{"file", rel}, {"title", title}, {"artist", artist}, {"size", size}};
}

Player::Player(const QString &home, Bt *bt, QObject *parent) : QObject(parent), m_home(home), m_music(home + "/music"), m_bt(bt) {
    QDir().mkpath(m_music);
    rescan();
    auto updateHp = [this]() {
        bool hp = false;
        for (const QVariant &v : m_bt->devices()) { const QVariantMap d = v.toMap(); if (d.value("connected").toBool() && d.value("kind") == "audio") hp = true; }
        if (hp != m_headphones) {
            m_headphones = hp; emit headphonesChanged();
            if (m_proc) { m_proc->disconnect(this); m_proc->kill(); m_proc->deleteLater(); m_proc = nullptr; m_buf.clear(); setState("stopped"); }
        }
    };
    connect(m_bt, &Bt::devicesChanged, this, updateHp);
    connect(m_bt, &Bt::audioChanged, this, &Player::availableChanged);
    connect(m_bt, &Bt::stateChanged, this, [this]() { if (m_bt->state() != "on" && m_proc) stop(); });
}

Player::~Player() {
    if (m_proc) { m_proc->disconnect(this); send("Q"); if (!m_proc->waitForFinished(1500)) m_proc->kill(); }
}

bool Player::available() const { return m_bt->audio(); }

void Player::rescan() {
    QVariantList list;
    QDirIterator it(m_music, {"*.mp3", "*.MP3"}, QDir::Files, QDirIterator::Subdirectories);
    while (it.hasNext()) { it.next(); list << trackFrom(QDir(m_music).relativeFilePath(it.filePath()), it.fileInfo().size()); }
    std::sort(list.begin(), list.end(), [](const QVariant &a, const QVariant &b) {
        const QVariantMap x = a.toMap(), y = b.toMap();
        const int c = x.value("artist").toString().compare(y.value("artist").toString(), Qt::CaseInsensitive);
        return c ? c < 0 : x.value("title").toString().compare(y.value("title").toString(), Qt::CaseInsensitive) < 0;
    });
    // keep pointing at the same song
    const QString cur = m_index >= 0 && m_index < m_tracks.size() ? m_tracks[m_index].toMap().value("file").toString() : QString();
    m_tracks = list;
    m_index = -1;
    for (int i = 0; i < m_tracks.size() && !cur.isEmpty(); i++) if (m_tracks[i].toMap().value("file") == cur) m_index = i;
    emit tracksChanged();
}

void Player::setState(const QString &s, const QString &err) {
    if (s == m_state && err == m_error) return;
    m_state = s; m_error = err;
    emit stateChanged();
}

bool Player::ensure() {
    if (m_proc && m_proc->state() != QProcess::NotRunning) return true;
    if (!available()) { setState("error", "Bluetooth audio isn't installed"); return false; }
    if (m_bt->state() != "on") { setState("error", "Bluetooth is off"); return false; }
    m_proc = new QProcess(this);
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    env.insert("OM_MUSIC", m_music);
    m_proc->setProcessEnvironment(env);
    m_proc->setProcessChannelMode(QProcess::MergedChannels);
    connect(m_proc, &QProcess::readyRead, this, [this]() {
        m_buf += m_proc->readAll();
        int nl;
        while ((nl = m_buf.indexOf('\n')) >= 0) {
            const QString line = QString::fromUtf8(m_buf.left(nl)).trimmed();
            m_buf.remove(0, nl + 1);
            if (!line.isEmpty()) onLine(line);
        }
    });
    connect(m_proc, &QProcess::finished, this, [this](int code) {
        fprintf(stderr, "[rmshell] player: mpg123 ended (%d)\n", code);
        m_proc->deleteLater(); m_proc = nullptr; m_buf.clear();
        if (m_state == "playing" || m_state == "loading" || m_state == "paused") setState("stopped");
    });
    m_proc->start("/bin/sh", {m_bt->audioScript(), "remote"});
    if (!m_proc->waitForStarted(3000)) { setState("error", "The player didn't start"); return false; }
    send(QString("V %1").arg(m_volume));
    return true;
}

void Player::send(const QString &cmd) {
    if (m_proc && m_proc->state() == QProcess::Running) m_proc->write((cmd + "\n").toUtf8());
}

void Player::playTrack(int i) {
    if (i < 0 || i >= m_tracks.size() || !ensure()) return;
    const QVariantMap t = m_tracks[i].toMap();
    m_index = i; m_source = "music";
    m_title = t.value("title").toString(); m_artist = t.value("artist").toString();
    m_pos = 0; m_dur = 0; m_userStop = false; m_sawPlay = false;
    emit trackChanged(); emit positionChanged();
    setState("loading");
    send("L /music/" + t.value("file").toString());
}

void Player::playUrl(const QString &url, const QString &station) {
    if (!url.startsWith("http://") && !url.startsWith("https://")) { setState("error", "Not a web address"); return; }
    if (!ensure()) return;
    m_lastUrl = url;
    m_index = -1; m_source = "radio"; m_artist = station; m_title = "";
    m_pos = 0; m_dur = 0; m_userStop = false; m_sawPlay = false;
    emit trackChanged(); emit positionChanged();
    setState("loading");
    send("L " + url);
}

void Player::toggle() {
    if (m_state == "stopped" || m_state == "error") {
        if (m_source == "radio") { if (!m_lastUrl.isEmpty()) playUrl(m_lastUrl, QString(m_artist)); }
        else if (m_source == "music" && m_index >= 0) playTrack(m_index);
        else if (!m_tracks.isEmpty() && m_source != "radio") playTrack(0);
        return;
    }
    send("P");
}
void Player::stop() { m_userStop = true; send("S"); setState("stopped"); m_pos = 0; emit positionChanged(); }

void Player::next() {
    if (m_tracks.isEmpty() || m_source == "radio") return;
    int n = m_shuffle && m_tracks.size() > 1 ? int(QRandomGenerator::global()->bounded(m_tracks.size())) : m_index + 1;
    if (m_shuffle && n == m_index) n = (n + 1) % m_tracks.size();
    if (n >= m_tracks.size()) n = 0;
    playTrack(n);
}
void Player::prev() {
    if (m_tracks.isEmpty() || m_source == "radio") return;
    if (m_pos > 4) { playTrack(m_index); return; }          // like every player: back to the start first
    playTrack(m_index > 0 ? m_index - 1 : m_tracks.size() - 1);
}
void Player::seek(int d) {
    if (m_source != "music" || (m_state != "playing" && m_state != "paused")) return;
    send(QString("J %1%2s").arg(d >= 0 ? "+" : "-").arg(std::abs(d)));
}
void Player::setVolume(int v) {
    m_volume = qBound(0, v, 100);
    send(QString("V %1").arg(m_volume));
    emit volumeChanged();
}

// mpg123 -R output: @R ready, @I info (ID3, ICY), @P 0/1/2 stopped/paused/playing, @F position, @E error
void Player::onLine(const QString &l) {
    if (!l.startsWith("@")) {             // stderr of mpg123 and the ALSA plugin ("D: ... Closing" debug lines)
        if (l.contains("out123 error") || l.contains("failure loading driver") || l.contains("PCM not found")) {
            fprintf(stderr, "[rmshell] player: %s\n", qPrintable(l));
            setState("error", m_headphones ? "The headphones' sound channel isn't ready yet. Wait a few seconds and press play again."
                                           : "Connect Bluetooth headphones or a speaker first");
        }
        return;
    }
    if (l.startsWith("@P ")) {
        const int p = l.mid(3, 1).toInt();
        if (p == 2) { m_sawPlay = true; setState("playing"); }
        else if (p == 1) setState("paused");
        else {
            const bool ended = m_sawPlay && !m_userStop && m_state == "playing";
            setState("stopped");
            if (ended && m_source == "music") {
                if (m_repeat && !m_shuffle && m_index == m_tracks.size() - 1) playTrack(0);
                else if (m_shuffle || m_index < m_tracks.size() - 1) next();
                else if (m_repeat) playTrack(0);
            }
        }
        return;
    }
    if (l.startsWith("@F ")) {
        const QStringList f = l.split(' ');
        if (f.size() >= 5) {
            const int pos = int(f[3].toDouble()), left = int(f[4].toDouble());
            if (pos != m_pos) { m_pos = pos; m_dur = m_source == "radio" ? 0 : pos + left; emit positionChanged(); }
        }
        return;
    }
    if (l.startsWith("@I ")) {
        const QString i = l.mid(3);
        if (i.startsWith("ICY-META:")) {
            static const QRegularExpression re("StreamTitle='(.*?)';");
            const auto m = re.match(i);
            if (m.hasMatch() && m.captured(1) != m_title) { m_title = m.captured(1).trimmed(); emit trackChanged(); }
        } else if (i.startsWith("ICY-NAME:") && m_artist.isEmpty()) {
            m_artist = i.mid(9).trimmed(); emit trackChanged();
        } else if (i.startsWith("ID3v2.title:") && m_source == "music") {
            const QString t = i.mid(12).trimmed(); if (!t.isEmpty() && t != m_title) { m_title = t; emit trackChanged(); }
        } else if (i.startsWith("ID3v2.artist:") && m_source == "music") {
            const QString a = i.mid(13).trimmed(); if (!a.isEmpty() && a != m_artist) { m_artist = a; emit trackChanged(); }
        }
        return;
    }
    if (l.startsWith("@E ")) {
        QString e = l.mid(3);
        fprintf(stderr, "[rmshell] player: %s\n", qPrintable(e));
        if (e.contains("bluealsa is not running")) e = "Audio isn't running: turn Bluetooth off and on";
        else if (e.contains("audio", Qt::CaseInsensitive) || e.contains("output", Qt::CaseInsensitive) || e.contains("PCM"))
            e = m_headphones ? "Couldn't start the sound on your headphones; try again" : "Connect Bluetooth headphones or a speaker first";
        else if (e.contains("resolve") || e.contains("connect") || e.contains("HTTP") || e.contains("http"))
            e = "Couldn't reach that station";
        else if (e.contains("Unknown command")) return;
        setState("error", e);
        return;
    }
}

// sample songs (MusicSamples.js), fetched one after the other into the music folder
void Player::downloadSamples(const QVariantList &list) {
    if (m_dlTotal) return;
    m_dlQueue.clear();
    for (const QVariant &v : list) {
        const QString f = v.toMap().value("file").toString();
        if (!f.isEmpty() && !QFileInfo::exists(m_music + "/" + f)) m_dlQueue << v;
    }
    if (m_dlQueue.isEmpty()) { rescan(); return; }
    m_dlDone = 0; m_dlTotal = m_dlQueue.size();
    downloadNext();
}
void Player::downloadNext() {
    if (m_dlQueue.isEmpty()) { m_dlTotal = 0; m_dlName.clear(); emit downloadingChanged(); rescan(); return; }
    const QVariantMap s = m_dlQueue.takeFirst().toMap();
    static const QRegularExpression safe("^[A-Za-z0-9 _.-]+\\.mp3$");
    const QString file = s.value("file").toString();
    if (!safe.match(file).hasMatch() || file.contains("..")) { m_dlDone++; downloadNext(); return; }
    m_dlName = s.value("title").toString();
    emit downloadingChanged();
    QNetworkRequest req(QUrl(s.value("url").toString()));
    req.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    req.setHeader(QNetworkRequest::UserAgentHeader, "OpenMove");
    req.setTransferTimeout(60000);
    QNetworkReply *r = m_net.get(req);
    connect(r, &QNetworkReply::finished, this, [this, r, file]() {
        r->deleteLater();
        const QByteArray data = r->readAll();
        if (r->error() == QNetworkReply::NoError && data.size() > 10000 && data.size() < 40 * 1024 * 1024) {
            QSaveFile f(m_music + "/" + file);
            if (f.open(QIODevice::WriteOnly)) { f.write(data); f.commit(); }
        } else fprintf(stderr, "[rmshell] player: download failed: %s\n", qPrintable(r->errorString()));
        m_dlDone++;
        downloadNext();
    });
}
