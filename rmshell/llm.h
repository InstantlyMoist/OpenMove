// Local AI: runs llama-server (llama.cpp) on demand and streams chat replies.
#pragma once
#include <QObject>
#include <QProcess>
#include <QTimer>
#include <QElapsedTimer>
#include <QVariantList>
#include <QNetworkAccessManager>
#include <QPointer>
class QNetworkReply;

class Llm : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString status READ status NOTIFY statusChanged)     // off | loading | ready | thinking | missing
    Q_PROPERTY(double speed READ speed NOTIFY statusChanged)        // tokens/s of the last reply
    Q_PROPERTY(bool available READ available CONSTANT)
    Q_PROPERTY(QString model READ model WRITE setModel NOTIFY statusChanged)   // fast (Qwen 0.5B) | smart (Qwen 1.5B) | best (Gemma 4 E2B)
    Q_PROPERTY(bool hasSmart READ hasSmart CONSTANT)
    Q_PROPERTY(bool hasBest READ hasBest CONSTANT)
public:
    explicit Llm(QObject *parent = nullptr);
    ~Llm() override;
    QString status() const { return m_status; }
    double speed() const { return m_speed; }
    bool available() const;
    bool hasSmart() const;
    bool hasBest() const;
    QString model() const { return m_model; }
    void setModel(const QString &m);

    Q_INVOKABLE void warm();                                        // start the server ahead of time
    Q_INVOKABLE void ask(const QVariantList &messages, int maxTokens = 300, double temperature = 0.7);
    Q_INVOKABLE void stop();                                        // abort the current reply
    Q_INVOKABLE void shutdown();

signals:
    void statusChanged();
    void token(const QString &text);
    void finished(const QString &text);
    void failed(const QString &error);

private:
    void setStatus(const QString &s) { if (s != m_status) { m_status = s; emit statusChanged(); } }
    void startServer();
    void pollHealth();
    void send();
    void readStream();
    void touch() { m_idle.start(); }

    QProcess m_proc;
    QNetworkAccessManager m_nam;
    QPointer<QNetworkReply> m_reply;
    QTimer m_health, m_idle;
    QElapsedTimer m_clock;
    QString m_status = "off", m_text, m_model = "fast";
    QByteArray m_buf, m_pendingBody, m_log;
    bool m_pending = false;
    int m_tokens = 0;
    double m_speed = 0;
};
