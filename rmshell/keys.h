#pragma once
// Keyboards and page turners (Bluetooth or USB): read their input devices directly and hand QML
// characters (text) and named keys (key). The built-in power button, cover sensor, pen and touch
// (host and I2C buses) are left alone.
//   keys.text("a")         a character to insert (layout and Shift applied)
//   keys.key("backspace")  backspace, enter, escape, tab, left, right, up, down, pageup, pagedown, home, end, delete,
//                          next, prev (media and volume keys: what page turners and camera remotes send)
#include <QObject>
#include <QSocketNotifier>
#include <QStringList>
#include <QTimer>
#include <QMap>
#include <QWindow>

class Keys : public QObject {
    Q_OBJECT
    Q_PROPERTY(QStringList devices READ devices NOTIFY devicesChanged)   // names of the connected keyboards/remotes
    Q_PROPERTY(QString layout READ layout WRITE setLayout NOTIFY devicesChanged)   // qwerty, azerty, qwertz
    // mouse: a cursor QML draws; clicks and drags are delivered to the window as mouse events
    Q_PROPERTY(int cursorX READ cursorX NOTIFY cursorChanged)
    Q_PROPERTY(int cursorY READ cursorY NOTIFY cursorChanged)
    Q_PROPERTY(bool cursorShown READ cursorShown NOTIFY cursorChanged)
public:
    explicit Keys(QObject *parent = nullptr);
    QStringList devices() const;
    QString layout() const { return m_layout; }
    void setLayout(const QString &l) { m_layout = l; }
    QString translate(int code, bool shift, bool caps, bool altgr) const;   // public for tests
    void setWindow(QWindow *w) { m_window = w; }
    int cursorX() const { return int(m_cx); }
    int cursorY() const { return int(m_cy); }
    bool cursorShown() const { return m_cursorShown; }
signals:
    void text(const QString &ch);
    void key(const QString &name);
    void devicesChanged();
    void cursorChanged();
    void activity();          // any key or mouse input: counts as using the tablet (auto-sleep)
private:
    struct Dev { int fd; QString name; QSocketNotifier *n; bool shift = false, ctrl = false, alt = false, altgr = false; int wheel = 0; };
    void scan();
    void handle(Dev &d, int code, int value);
    void move(int dx, int dy);
    void button(bool down);
    QWindow *m_window = nullptr;
    qreal m_cx = 477, m_cy = 848;
    bool m_cursorShown = false, m_held = false;
    int m_heldFd = -1;
    QTimer m_cursorTick, m_cursorHide;
    QMap<QString, Dev> m_devs;   // by /dev/input/eventN
    QTimer m_rescan;
    QString m_layout = "qwerty";
    bool m_caps = false;
};
