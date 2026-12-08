#include "llm.h"
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QFile>
#include <QDebug>
#include <csignal>
#include <sys/prctl.h>

static const char *DIR = "/home/root/rmshell/llm";
static const int PORT = 8089;
static QUrl url(const QString &path) { return QUrl(QString("http://127.0.0.1:%1%2").arg(PORT).arg(path)); }

Llm::Llm(QObject *parent) : QObject(parent) {
    m_health.setInterval(400);
    connect(&m_health, &QTimer::timeout, this, &Llm::pollHealth);
    m_idle.setSingleShot(true);
    m_idle.setInterval(5 * 60 * 1000);                     // free ~450 MB after 5 idle minutes
    connect(&m_idle, &QTimer::timeout, this, [this] { if (m_status == "ready") shutdown(); });
    connect(&m_proc, &QProcess::finished, this, [this](int code, QProcess::ExitStatus) {
        qInfo() << "[llm] server exited" << code << m_log.right(600).constData();
        m_health.stop();
        bool wasLoading = m_status == "loading" || m_pending;
        m_pending = false;
        setStatus("off");
        if (wasLoading && code != 0) emit failed("The AI engine stopped while starting");
    });
    QFile f(QString(DIR) + "/choice");
    if (f.open(QIODevice::ReadOnly)) {
        const QByteArray c = f.readAll().trimmed();
        if (c == "smart" && hasSmart()) m_model = "smart";
        else if (c == "best" && hasBest()) m_model = "best";
    }
    m_proc.setProcessChannelMode(QProcess::MergedChannels);
    m_proc.setChildProcessModifier([] { prctl(PR_SET_PDEATHSIG, SIGTERM); });   // never outlive the launcher
    connect(&m_proc, &QProcess::readyRead, this, [this] { m_log += m_proc.readAll(); if (m_log.size() > 4000) m_log = m_log.right(2000); });
}

Llm::~Llm() { shutdown(); }

bool Llm::hasSmart() const { return QFile::exists(QString(DIR) + "/smart.gguf"); }
bool Llm::hasBest() const { return QFile::exists(QString(DIR) + "/best.gguf"); }

void Llm::setModel(const QString &m) {
    QString want = (m == "smart" && hasSmart()) ? "smart" : (m == "best" && hasBest()) ? "best" : "fast";
    if (want == m_model) return;
    shutdown();
    m_model = want;
    QFile f(QString(DIR) + "/choice"); if (f.open(QIODevice::WriteOnly)) f.write(want.toUtf8());
    emit statusChanged();
}

bool Llm::available() const {
    return QFile::exists(QString(DIR) + "/llama-server") && QFile::exists(QString(DIR) + "/model.gguf");
}

void Llm::startServer() {
    if (m_proc.state() != QProcess::NotRunning) return;
    // screenshot mode: no AI server (and no killall), unless RMSHELL_SHOT_LLM=1 (for AI demo recordings)
    if (!qEnvironmentVariableIsEmpty("RMSHELL_SHOT") && qEnvironmentVariableIsEmpty("RMSHELL_SHOT_LLM")) return;
    if (!available()) { setStatus("missing"); emit failed("AI model not installed"); return; }
    QProcess::execute("/bin/sh", {"-c", "killall llama-server 2>/dev/null; true"});   // leftover from a crash
    m_proc.setWorkingDirectory(DIR);
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    env.insert("HOME", "/home/root");                  // llama.cpp segfaults without HOME (systemd doesn't set it)
    env.insert("LLAMA_CACHE", QString(DIR) + "/cache");
    m_proc.setProcessEnvironment(env);
    m_proc.start(QString(DIR) + "/llama-server", {
        "-m", m_model == "smart" ? "smart.gguf" : m_model == "best" ? "best.gguf" : "model.gguf", "-c", "2048", "-t", "2", "-np", "1",
        "--host", "127.0.0.1", "--port", QString::number(PORT), "--no-webui", "--log-disable" });
    if (!m_proc.waitForStarted(3000)) {                // not executable, wrong file: say so instead of loading forever
        m_pending = false;
        setStatus("off");
        emit failed("The AI engine couldn't start: " + m_proc.errorString());
        return;
    }
    setStatus("loading");
    m_health.start();
}

void Llm::warm() { touch(); if (m_status == "off" || m_status == "missing") startServer(); }

void Llm::pollHealth() {
    QNetworkReply *r = m_nam.get(QNetworkRequest(url("/health")));
    connect(r, &QNetworkReply::finished, this, [this, r] {
        r->deleteLater();
        if (r->error() != QNetworkReply::NoError || m_status != "loading") return;
        m_health.stop();
        setStatus("ready");
        touch();
        if (m_pending) { m_pending = false; send(); }
    });
}

void Llm::ask(const QVariantList &messages, int maxTokens, double temperature) {
    stop();
    QJsonObject body;
    body["messages"] = QJsonArray::fromVariantList(messages);
    body["stream"] = true;
    body["max_tokens"] = maxTokens;
    body["temperature"] = temperature;
    body["cache_prompt"] = true;
    body["repeat_penalty"] = 1.08;
    body["repeat_last_n"] = 128;
    body["chat_template_kwargs"] = QJsonObject{{"enable_thinking", false}};   // Gemma 4 thinks by default: too slow here
    m_pendingBody = QJsonDocument(body).toJson(QJsonDocument::Compact);
    touch();
    if (m_status == "ready") send();
    else { m_pending = true; if (m_status != "loading") startServer(); }
}

void Llm::send() {
    QNetworkRequest req(url("/v1/chat/completions"));
    req.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");
    req.setTransferTimeout(0);
    m_text.clear(); m_buf.clear(); m_tokens = 0;
    m_clock.start();
    setStatus("thinking");
    m_reply = m_nam.post(req, m_pendingBody);
    QNetworkReply *r = m_reply;
    connect(r, &QNetworkReply::readyRead, this, &Llm::readStream);
    connect(r, &QNetworkReply::finished, this, [this, r] {
        r->deleteLater();
        if (r != m_reply) return;
        readStream();
        m_reply = nullptr;
        touch();
        if (m_proc.state() == QProcess::Running) setStatus("ready");
        if (r->error() != QNetworkReply::NoError && r->error() != QNetworkReply::OperationCanceledError && m_text.isEmpty())
            emit failed(r->errorString());
        else emit finished(m_text);
    });
}

void Llm::readStream() {
    if (!m_reply) return;
    m_buf += m_reply->readAll();
    int nl;
    while ((nl = m_buf.indexOf('\n')) >= 0) {
        QByteArray line = m_buf.left(nl).trimmed();
        m_buf.remove(0, nl + 1);
        if (!line.startsWith("data:")) continue;
        line = line.mid(5).trimmed();
        if (line == "[DONE]") continue;
        QJsonObject o = QJsonDocument::fromJson(line).object();
        QJsonObject t = o.value("timings").toObject();
        if (t.contains("predicted_per_second")) { m_speed = t.value("predicted_per_second").toDouble(); emit statusChanged(); }
        QJsonArray ch = o.value("choices").toArray();
        if (ch.isEmpty()) continue;
        QString piece = ch.at(0).toObject().value("delta").toObject().value("content").toString();
        if (piece.isEmpty()) continue;
        m_text += piece; m_tokens++;
        emit token(piece);
    }
}

void Llm::stop() {
    m_pending = false;
    if (m_reply) { QNetworkReply *r = m_reply; m_reply = nullptr; r->abort(); }
    if (m_status == "thinking") setStatus(m_proc.state() == QProcess::Running ? "ready" : "off");
}

void Llm::shutdown() {
    stop();
    m_health.stop();
    if (m_proc.state() != QProcess::NotRunning) {
        setStatus("off");                    // a stop we asked for: the finished handler must not report a failure
        m_pending = false;
        m_proc.terminate();
        if (!m_proc.waitForFinished(1500)) m_proc.kill();
    }
    setStatus("off");
}
