// GbView: runs rmgb (the SameBoy Game Boy / Game Boy Color core) as a child process, like DoomView: shows its
// frames by writing straight into the e-ink engine target, forwards buttons through a FIFO, and pipes its sound
// to the headphones (audio-run.sh pcm) when `sound` is on.
// Files (in <home>/gb): rmgb, boot/*.bin, roms/*.gb|*.gbc (the games), saves/<game>.sav|.state.
#pragma once
#include <QQuickPaintedItem>
#include <QImage>
#include <QTimer>
#include <QElapsedTimer>
#include <QVariantList>
#include <QNetworkAccessManager>
class QProcess;

class GbView : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
    Q_PROPERTY(bool installed READ installed CONSTANT)                    // rmgb and the boot ROMs are there
    Q_PROPERTY(int mode READ mode WRITE setMode NOTIFY modeChanged)      // 0 fast b/w, 1 fast grey, 2 colour (slower)
    Q_PROPERTY(int fps READ fps NOTIFY fpsChanged)
    Q_PROPERTY(QString rom READ rom NOTIFY runningChanged)
    Q_PROPERTY(QVariantList games READ games NOTIFY gamesChanged)        // [{file, name, color, saved}]
    Q_PROPERTY(bool sound READ sound WRITE setSound NOTIFY soundChanged) // send the sound to the headphones
    Q_PROPERTY(QString message READ message NOTIFY messageChanged)       // download progress, errors
    Q_PROPERTY(bool downloading READ downloading NOTIFY messageChanged)
    Q_PROPERTY(QString romFolder READ romFolder CONSTANT)
public:
    explicit GbView(QQuickItem *parent = nullptr);
    ~GbView() override;
    void paint(QPainter *p) override;
    bool running() const { return m_proc != nullptr; }
    bool installed() const;
    int mode() const { return m_mode; }
    void setMode(int m);
    int fps() const { return m_fps; }
    QString rom() const { return m_rom; }
    QVariantList games() const { return m_games; }
    bool sound() const { return m_sound; }
    void setSound(bool s);
    QString message() const { return m_message; }
    bool downloading() const { return m_dl > 0; }
    QString romFolder() const { return m_dir + "/roms"; }
    Q_INVOKABLE void start(const QString &file);
    Q_INVOKABLE void stop();
    Q_INVOKABLE void key(int code, bool down);     // 0-7: right, left, up, down, A, B, Select, Start
    Q_INVOKABLE void saveState();
    Q_INVOKABLE void loadState();
    Q_INVOKABLE void rescan();
    Q_INVOKABLE void downloadFreeGames();          // homebrew games that may be shared, from their authors' releases
signals:
    void runningChanged();
    void modeChanged();
    void fpsChanged();
    void gamesChanged();
    void soundChanged();
    void messageChanged();
    void finished();
private:
    void poll();
    void render(const uint32_t *px, int w, int h);
    void startSound();
    void stopSound();
    void say(const QString &m) { m_message = m; emit messageChanged(); }
    QString m_dir;
    QProcess *m_proc = nullptr, *m_audio = nullptr;
    int m_keyFd = -1, m_fbFd = -1;
    void *m_map = nullptr;
    size_t m_mapSize = 0;
    uint32_t m_lastFrame = 0;
    QByteArray m_last;                  // the picture on screen, to skip identical frames
    QTimer m_poll;
    QElapsedTimer m_sincePresent, m_fpsClock;
    int m_frames = 0, m_fps = 0, m_mode = 1, m_dl = 0;
    bool m_sound = false;
    qint64 m_audioNext = 0;       // when to try the headphones again
    QImage m_frame;
    QString m_rom, m_message;
    QVariantList m_games;
    QNetworkAccessManager m_net;
};
