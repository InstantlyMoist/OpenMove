// EmuView: runs a small emulator program (rmnes, rmgg...) as a child process, like GbView: shows its frames by
// writing straight into the e-ink engine target, forwards buttons through a FIFO, and pipes its sound to the
// headphones (audio-run.sh pcm) when `sound` is on and the program makes sound (`hasSound`).
// Files, in <home>/<folder>: <program> (the static binary), roms/*.<romExt> (the games), saves/<game>.sav|.state.
// The program writes its frames to /tmp/<program>.fb: a 16-byte header (magic 0x4d454e45, frame counter, width,
// height) then width x height XRGB pixels. Its buttons come from /tmp/<program>.keys: 2 bytes per event (pressed, code).
#pragma once
#include <QQuickPaintedItem>
#include <QImage>
#include <QTimer>
#include <QElapsedTimer>
#include <QVariantList>
#include <QNetworkAccessManager>
class QProcess;

class EmuView : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(QString folder READ folder WRITE setFolder NOTIFY folderChanged)     // <home>/<folder>, e.g. "nes"
    Q_PROPERTY(QString program READ program WRITE setProgram NOTIFY folderChanged)  // binary name, e.g. "rmnes"
    Q_PROPERTY(QString romExt READ romExt WRITE setRomExt NOTIFY folderChanged)     // "nes" or "gg"
    Q_PROPERTY(bool hasSound READ hasSound WRITE setHasSound NOTIFY folderChanged)  // the program makes sound
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
    Q_PROPERTY(bool installed READ installed NOTIFY folderChanged)                 // the program is there
    Q_PROPERTY(int mode READ mode WRITE setMode NOTIFY modeChanged)                // 0 fast b/w, 1 fast grey, 2 colour (slower)
    Q_PROPERTY(int fps READ fps NOTIFY fpsChanged)
    Q_PROPERTY(QString rom READ rom NOTIFY runningChanged)
    Q_PROPERTY(QVariantList games READ games NOTIFY gamesChanged)                  // [{file, name, saved}]
    Q_PROPERTY(bool sound READ sound WRITE setSound NOTIFY soundChanged)           // send the sound to the headphones
    Q_PROPERTY(QString message READ message NOTIFY messageChanged)                 // download progress, errors
    Q_PROPERTY(bool downloading READ downloading NOTIFY messageChanged)
    Q_PROPERTY(QString romFolder READ romFolder NOTIFY folderChanged)
public:
    explicit EmuView(QQuickItem *parent = nullptr);
    ~EmuView() override;
    void paint(QPainter *p) override;
    QString folder() const { return m_folder; }
    void setFolder(const QString &f);
    QString program() const { return m_program; }
    void setProgram(const QString &p);
    QString romExt() const { return m_romExt; }
    void setRomExt(const QString &e);
    bool hasSound() const { return m_hasSound; }
    void setHasSound(bool s);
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
    QString romFolder() const;
    Q_INVOKABLE void start(const QString &file);
    Q_INVOKABLE void stop();
    Q_INVOKABLE void key(int code, bool down);      // program buttons, as the program defines them
    Q_INVOKABLE void saveState();
    Q_INVOKABLE void loadState();
    Q_INVOKABLE void rescan();
    // [{file, url}]: homebrew games from their authors' own pages, saved into the rom folder when missing
    Q_INVOKABLE void downloadGames(const QVariantList &items);
signals:
    void runningChanged();
    void modeChanged();
    void fpsChanged();
    void gamesChanged();
    void soundChanged();
    void messageChanged();
    void folderChanged();
    void finished();
private:
    void poll();
    void render(const uint32_t *px, int w, int h);
    void startSound();
    void stopSound();
    void say(const QString &m) { m_message = m; emit messageChanged(); }
    QString m_folder, m_program = "rmnes", m_romExt = "nes", m_home;
    bool m_hasSound = false;
    QProcess *m_proc = nullptr, *m_audio = nullptr;
    int m_keyFd = -1, m_fbFd = -1;
    void *m_map = nullptr;
    size_t m_mapSize = 0;
    uint32_t m_lastFrame = 0;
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
