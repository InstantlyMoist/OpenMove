#include "engine.h"
#include <QFile>
#include <QDebug>
#include <csignal>
#include <sys/prctl.h>

static const char *kPath = "/home/root/rmshell/stockfish/stockfish";

Engine::Engine(QObject *parent) : QObject(parent) {
    m_idle.setSingleShot(true);
    m_idle.setInterval(180000);
    connect(&m_idle, &QTimer::timeout, this, [this] { if (!m_busy && m_p) { QProcess *p = m_p; m_p = nullptr; m_ready = false; p->disconnect(this); p->write("quit\n"); if (!p->waitForFinished(1500)) p->kill(); p->deleteLater(); } });
}
Engine::~Engine() { if (m_p) { m_p->kill(); m_p->waitForFinished(1000); } }
bool Engine::available() const { return QFile::exists(kPath); }

void Engine::ensure() {
    if (m_p) return;
    m_p = new QProcess(this);
    m_p->setProgram(kPath);
    m_p->setChildProcessModifier([] { prctl(PR_SET_PDEATHSIG, SIGTERM); });
    connect(m_p, &QProcess::readyReadStandardOutput, this, &Engine::onOutput);
    connect(m_p, &QProcess::finished, this, [this](int code, QProcess::ExitStatus) {
        bool was = m_busy; m_busy = false; m_ready = false; m_skip = 0;
        if (m_p) { m_p->deleteLater(); m_p = nullptr; }
        if (was) { emit busyChanged(); emit failed(QString("engine exited (%1)").arg(code)); }
    });
    m_skip = 0;
    m_p->start();
    if (!m_p->waitForStarted(3000)) { emit failed("could not start Stockfish"); m_p->deleteLater(); m_p = nullptr; return; }
    send("uci");
    send("setoption name Threads value 2");
    send("setoption name Hash value 32");
    send("isready");
}
void Engine::send(const QString &line) { if (m_p) m_p->write((line + "\n").toUtf8()); }

void Engine::go(const QString &fen, int movetimeMs, int elo) {
    if (!available()) { emit failed("Stockfish not installed"); return; }
    ensure();
    if (!m_p) return;
    m_idle.stop();
    if (m_busy) { if (m_ready && m_pending.isEmpty()) { send("stop"); ++m_skip; } }
    m_busy = true; m_score = 0; m_mate = 0; emit busyChanged();
    QString cmd;
    if (elo > 0) cmd += QString("setoption name UCI_LimitStrength value true\nsetoption name UCI_Elo value %1\n").arg(qBound(1320, elo, 3190));
    else cmd += "setoption name UCI_LimitStrength value false\n";
    cmd += "ucinewgame\nposition fen " + fen + "\n" + QString("go movetime %1").arg(qBound(50, movetimeMs, 30000));
    if (m_ready) send(cmd); else m_pending = cmd;
}
void Engine::stop() { if (m_busy) send("stop"); }

void Engine::onOutput() {
    m_buf += m_p->readAllStandardOutput();
    int nl;
    while ((nl = m_buf.indexOf('\n')) >= 0) {
        QString line = QString::fromUtf8(m_buf.left(nl)).trimmed();
        m_buf.remove(0, nl + 1);
        if (line == "readyok") { m_ready = true; if (!m_pending.isEmpty()) { send(m_pending); m_pending.clear(); } continue; }
        if (line.startsWith("info ") && line.contains(" score ")) {
            const QStringList t = line.split(' ');
            int k = t.indexOf("score");
            if (k >= 0 && k + 2 < t.size()) {
                if (t[k + 1] == "cp") { m_score = t[k + 2].toInt(); m_mate = 0; }
                else if (t[k + 1] == "mate") { m_mate = t[k + 2].toInt(); }
            }
        } else if (line.startsWith("bestmove")) {
            if (m_skip > 0) { --m_skip; continue; }
            const QStringList t = line.split(' ');
            m_busy = false; emit busyChanged();
            m_idle.start();
            emit bestMove(t.size() > 1 ? t[1] : QString(), m_score, m_mate);
        }
    }
}
