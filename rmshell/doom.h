// DoomView: runs rmdoom (doomgeneric) as a child process, shows its frames by
// writing straight into the e-ink engine target with the fast Animation waveform,
// and forwards key presses to it through a FIFO.
#pragma once
#include <QQuickPaintedItem>
#include <QImage>
#include <QTimer>
#include <QElapsedTimer>
class QProcess;

class DoomView : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
    Q_PROPERTY(int mode READ mode WRITE setMode NOTIFY modeChanged)      // 0 fast b/w dither, 1 fast grey, 2 quality grey
    Q_PROPERTY(int fps READ fps NOTIFY fpsChanged)
    Q_PROPERTY(QString wad READ wad NOTIFY runningChanged)
public:
    explicit DoomView(QQuickItem *parent = nullptr);
    ~DoomView() override;
    void paint(QPainter *p) override;
    bool running() const { return m_proc != nullptr; }
    int mode() const { return m_mode; }
    void setMode(int m);
    int fps() const { return m_fps; }
    QString wad() const { return m_wad; }
    Q_INVOKABLE void start();
    Q_INVOKABLE void stop();
    Q_INVOKABLE void key(int code, bool down);
signals:
    void runningChanged();
    void modeChanged();
    void fpsChanged();
    void finished();
private:
    void poll();
    void render(const uint32_t *px, int w, int h);
    QProcess *m_proc = nullptr;
    int m_keyFd = -1, m_fbFd = -1;
    void *m_map = nullptr;
    size_t m_mapSize = 0;
    uint32_t m_lastFrame = 0;
    QTimer m_poll;
    QElapsedTimer m_sincePresent, m_fpsClock;
    int m_frames = 0, m_fps = 0, m_mode = 0;
    QImage m_frame;
    QString m_wad;
};
