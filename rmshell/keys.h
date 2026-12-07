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

class Keys : public QObject {
    Q_OBJECT
    Q_PROPERTY(QStringList devices READ devices NOTIFY devicesChanged)   // names of the connected keyboards/remotes
    Q_PROPERTY(QString layout READ layout WRITE setLayout NOTIFY devicesChanged)   // qwerty, azerty, qwertz
public:
    explicit Keys(QObject *parent = nullptr);
    QStringList devices() const;
    QString layout() const { return m_layout; }
    void setLayout(const QString &l) { m_layout = l; }
    QString translate(int code, bool shift, bool caps, bool altgr) const;   // public for tests
signals:
    void text(const QString &ch);
    void key(const QString &name);
    void devicesChanged();
private:
    struct Dev { int fd; QString name; QSocketNotifier *n; bool shift = false, ctrl = false, alt = false, altgr = false; };
    void scan();
    void handle(Dev &d, int code, int value);
    QMap<QString, Dev> m_devs;   // by /dev/input/eventN
    QTimer m_rescan;
    QString m_layout = "qwerty";
    bool m_caps = false;
};
