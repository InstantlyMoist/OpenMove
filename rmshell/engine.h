#pragma once
// Stockfish (UCI) as a child process, for the Chess app. Started on first use, stopped after 3 idle minutes.
#include <QObject>
#include <QProcess>
#include <QTimer>
class Engine : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool available READ available CONSTANT)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
public:
    explicit Engine(QObject *parent = nullptr);
    ~Engine() override;
    bool available() const;
    bool busy() const { return m_busy; }
    // Search a FEN position. elo 0 = full strength; otherwise UCI_LimitStrength at that Elo (1320..3190).
    Q_INVOKABLE void go(const QString &fen, int movetimeMs, int elo);
    Q_INVOKABLE void stop();
signals:
    void bestMove(const QString &uci, int scoreCp, int mate);   // score from the side to move
    void failed(const QString &why);
    void busyChanged();
private:
    void ensure();
    void send(const QString &line);
    void onOutput();
    QProcess *m_p = nullptr;
    QTimer m_idle;
    QByteArray m_buf;
    bool m_busy = false;
    int m_skip = 0;
    int m_score = 0, m_mate = 0;
    QString m_pending;   // command queued until "readyok"
    bool m_ready = false;
};
