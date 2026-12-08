#include "keys.h"
#include <QDir>
#include <QFile>
#include <QFileSystemWatcher>
#include <QGuiApplication>
#include <QMouseEvent>
#include <fcntl.h>
#include <unistd.h>
#include <sys/ioctl.h>
#include <linux/input.h>
#include <cerrno>
#include <cmath>
#include <cstdlib>

static bool bit(int fd, int type, int code, int max) {
    unsigned long b[(KEY_MAX + 1) / (8 * sizeof(long)) + 1] = {};
    if (ioctl(fd, EVIOCGBIT(type, sizeof b), b) < 0 || code > max) return false;
    return b[code / (8 * sizeof(long))] & (1UL << (code % (8 * sizeof(long))));
}

Keys::Keys(QObject *parent) : QObject(parent) {
    // new devices show up as /dev/input/eventN when a keyboard connects; the node can take a moment to be readable
    auto *w = new QFileSystemWatcher(QStringList{"/dev/input"}, this);
    m_rescan.setSingleShot(true);
    m_rescan.setInterval(600);
    connect(&m_rescan, &QTimer::timeout, this, &Keys::scan);
    connect(w, &QFileSystemWatcher::directoryChanged, this, [this]() { m_rescan.start(); });
    // the cursor redraws at most ~12 times a second (e-ink), and hides after 10 s without the mouse
    m_cursorTick.setSingleShot(true); m_cursorTick.setInterval(80);
    connect(&m_cursorTick, &QTimer::timeout, this, &Keys::cursorChanged);
    m_cursorHide.setSingleShot(true); m_cursorHide.setInterval(10000);
    connect(&m_cursorHide, &QTimer::timeout, this, [this]() { if (!m_held) { m_cursorShown = false; emit cursorChanged(); } });
    scan();
}

QStringList Keys::devices() const {
    QStringList out;
    for (const Dev &d : m_devs) out << d.name;
    return out;
}

void Keys::scan() {
    bool changed = false;
    for (const QString &e : QDir("/dev/input").entryList({"event*"}, QDir::System)) {
        const QString path = "/dev/input/" + e;
        if (m_devs.contains(path)) continue;
        int fd = ::open(QFile::encodeName(path).constData(), O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (fd < 0) continue;
        input_id id{};
        ioctl(fd, EVIOCGID, &id);
        // built-in: power key and hall sensor (host bus 0x19), pen and touch (I2C 0x18 / 0x1c)
        const bool builtin = id.bustype == BUS_HOST || id.bustype == BUS_I2C || id.bustype == 0x1c;
        const bool mouse = bit(fd, 0, EV_REL, EV_MAX) && bit(fd, EV_REL, REL_X, REL_MAX) && bit(fd, EV_REL, REL_Y, REL_MAX);
        const bool keys = mouse || (bit(fd, 0, EV_KEY, EV_MAX) &&
            (bit(fd, EV_KEY, KEY_A, KEY_MAX) || bit(fd, EV_KEY, KEY_PAGEDOWN, KEY_MAX) || bit(fd, EV_KEY, KEY_RIGHT, KEY_MAX)
             || bit(fd, EV_KEY, KEY_VOLUMEUP, KEY_MAX) || bit(fd, EV_KEY, KEY_NEXTSONG, KEY_MAX) || bit(fd, EV_KEY, KEY_SPACE, KEY_MAX)));
        if (builtin || !keys) { ::close(fd); continue; }
        char name[128] = {};
        ioctl(fd, EVIOCGNAME(sizeof name - 1), name);
        Dev d{fd, QString::fromUtf8(name), new QSocketNotifier(fd, QSocketNotifier::Read, this)};
        fprintf(stderr, "[rmshell] keys: %s on %s\n", name, qPrintable(path));
        connect(d.n, &QSocketNotifier::activated, this, [this, path]() {
            auto it = m_devs.find(path);
            if (it == m_devs.end()) return;
            input_event ev;
            ssize_t r;
            while ((r = ::read(it->fd, &ev, sizeof ev)) == (ssize_t)sizeof ev)
                if (ev.type == EV_KEY) handle(*it, ev.code, ev.value);
                else if (ev.type == EV_REL) {
                    if (ev.code == REL_X) move(ev.value, 0);
                    else if (ev.code == REL_Y) move(0, ev.value);
                    else if (ev.code == REL_WHEEL) {           // scroll: a page per notch (both directions add up)
                        it->wheel += ev.value;
                        if (it->wheel >= 1) { it->wheel = 0; emit activity(); emit key("prev"); }
                        else if (it->wheel <= -1) { it->wheel = 0; emit activity(); emit key("next"); }
                    }
                }
            if (r < 0 && errno != EAGAIN) {          // gone (disconnected)
                fprintf(stderr, "[rmshell] keys: %s disconnected\n", qPrintable(it->name));
                if (m_held && m_heldFd == it->fd) { button(false); m_heldFd = -1; }             // let go of a click held on the mouse that went away
                it->n->setEnabled(false); it->n->deleteLater(); ::close(it->fd);
                m_devs.erase(it);
                emit devicesChanged();
            }
        });
        m_devs.insert(path, d);
        changed = true;
    }
    if (changed) emit devicesChanged();
}

// US layout positions; azerty/qwertz move the letters that differ (punctuation follows US, a known simplification)
QString Keys::translate(int code, bool shift, bool caps, bool altgr) const {
    static const QMap<int, QPair<QString, QString>> us = {
        {KEY_1, {"1", "!"}}, {KEY_2, {"2", "@"}}, {KEY_3, {"3", "#"}}, {KEY_4, {"4", "$"}}, {KEY_5, {"5", "%"}},
        {KEY_6, {"6", "^"}}, {KEY_7, {"7", "&"}}, {KEY_8, {"8", "*"}}, {KEY_9, {"9", "("}}, {KEY_0, {"0", ")"}},
        {KEY_MINUS, {"-", "_"}}, {KEY_EQUAL, {"=", "+"}}, {KEY_LEFTBRACE, {"[", "{"}}, {KEY_RIGHTBRACE, {"]", "}"}},
        {KEY_SEMICOLON, {";", ":"}}, {KEY_APOSTROPHE, {"'", "\""}}, {KEY_GRAVE, {"`", "~"}}, {KEY_BACKSLASH, {"\\", "|"}},
        {KEY_COMMA, {",", "<"}}, {KEY_DOT, {".", ">"}}, {KEY_SLASH, {"/", "?"}}, {KEY_SPACE, {" ", " "}},
        {KEY_KP0, {"0", "0"}}, {KEY_KP1, {"1", "1"}}, {KEY_KP2, {"2", "2"}}, {KEY_KP3, {"3", "3"}}, {KEY_KP4, {"4", "4"}},
        {KEY_KP5, {"5", "5"}}, {KEY_KP6, {"6", "6"}}, {KEY_KP7, {"7", "7"}}, {KEY_KP8, {"8", "8"}}, {KEY_KP9, {"9", "9"}},
        {KEY_KPDOT, {".", "."}}, {KEY_KPPLUS, {"+", "+"}}, {KEY_KPMINUS, {"-", "-"}}, {KEY_KPASTERISK, {"*", "*"}}, {KEY_KPSLASH, {"/", "/"}}};
    static const char *row = "qwertyuiopasdfghjklzxcvbnm";
    static const int rowCodes[] = {KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P, KEY_A, KEY_S, KEY_D,
                                   KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_M};
    QString letter;
    for (int i = 0; i < 26; i++) if (rowCodes[i] == code) { letter = QString(QChar(row[i])); break; }
    if (m_layout == "qwertz") {
        if (letter == "y") letter = "z"; else if (letter == "z") letter = "y";
    } else if (m_layout == "azerty") {
        if (letter == "a") letter = "q"; else if (letter == "q") letter = "a";
        else if (letter == "z") letter = "w"; else if (letter == "w") letter = "z";
        else if (letter == "m") return shift ? "?" : ",";
        else if (code == KEY_SEMICOLON) letter = "m";
    }
    if (altgr && letter == "e") return "€";
    if (!letter.isEmpty()) return (shift != caps) ? letter.toUpper() : letter;
    auto it = us.find(code);
    if (it == us.end()) return QString();
    return shift ? it->second : it->first;
}

void Keys::move(int dx, int dy) {
    // a little acceleration: slow moves stay precise, fast ones cross the 954 x 1696 screen quickly
    const qreal f = (std::abs(dx) + std::abs(dy)) > 8 ? 2.4 : 1.4;
    const qreal w = m_window ? m_window->width() : 954, h = m_window ? m_window->height() : 1696;
    m_cx = qBound(0.0, m_cx + dx * f, w - 1);
    m_cy = qBound(0.0, m_cy + dy * f, h - 1);
    m_cursorShown = true;
    m_cursorHide.start();
    if (!m_cursorTick.isActive()) m_cursorTick.start();
    if (m_held && m_window) {
        QMouseEvent e(QEvent::MouseMove, QPointF(m_cx, m_cy), m_window->mapToGlobal(QPointF(m_cx, m_cy)), Qt::NoButton, Qt::LeftButton, Qt::NoModifier);
        QGuiApplication::sendEvent(m_window, &e);
    }
}
void Keys::button(bool down) {
    m_cursorShown = true; m_cursorHide.start(); emit cursorChanged();
    emit activity();
    if (!m_window || down == m_held) return;
    m_held = down;
    QMouseEvent e(down ? QEvent::MouseButtonPress : QEvent::MouseButtonRelease, QPointF(m_cx, m_cy),
                  m_window->mapToGlobal(QPointF(m_cx, m_cy)), Qt::LeftButton, down ? Qt::LeftButton : Qt::NoButton, Qt::NoModifier);
    QGuiApplication::sendEvent(m_window, &e);
}

void Keys::handle(Dev &d, int code, int value) {
    if (code == BTN_LEFT) { if (value != 0 && !m_held) m_heldFd = d.fd; button(value != 0); return; }
    if (code == BTN_RIGHT || code == BTN_SIDE || code == BTN_BACK) { if (value == 1) { emit activity(); emit key("back"); } return; }
    if (code == BTN_MIDDLE || code == BTN_EXTRA || code == BTN_FORWARD) { if (value == 1) { emit activity(); emit key("next"); } return; }
    if (value != 0) emit activity();
    switch (code) {
    case KEY_LEFTSHIFT: case KEY_RIGHTSHIFT: d.shift = value != 0; return;
    case KEY_LEFTCTRL: case KEY_RIGHTCTRL: d.ctrl = value != 0; return;
    case KEY_LEFTALT: d.alt = value != 0; return;
    case KEY_RIGHTALT: d.altgr = value != 0; return;
    case KEY_LEFTMETA: case KEY_RIGHTMETA: return;
    case KEY_CAPSLOCK: if (value == 1) m_caps = !m_caps; return;
    }
    if (value == 0) return;                      // 1 = press, 2 = auto-repeat
    static const QMap<int, QString> named = {
        {KEY_BACKSPACE, "backspace"}, {KEY_ENTER, "enter"}, {KEY_KPENTER, "enter"}, {KEY_ESC, "escape"}, {KEY_TAB, "tab"},
        {KEY_LEFT, "left"}, {KEY_RIGHT, "right"}, {KEY_UP, "up"}, {KEY_DOWN, "down"}, {KEY_PAGEUP, "pageup"},
        {KEY_PAGEDOWN, "pagedown"}, {KEY_HOME, "home"}, {KEY_END, "end"}, {KEY_DELETE, "delete"},
        // page turners, camera shutters and media remotes
        {KEY_NEXTSONG, "next"}, {KEY_PREVIOUSSONG, "prev"}, {KEY_VOLUMEUP, "next"}, {KEY_VOLUMEDOWN, "prev"},
        {KEY_FORWARD, "next"}, {KEY_BACK, "prev"}, {KEY_NEXT, "next"}, {KEY_PREVIOUS, "prev"}, {KEY_PLAYPAUSE, "next"},
        {KEY_CAMERA, "next"}};
    auto it = named.find(code);
    if (it != named.end()) { emit key(it.value()); return; }
    if (d.ctrl || (d.alt && !d.altgr)) return;   // shortcuts: not text
    const QString t = translate(code, d.shift, m_caps, d.altgr);
    if (!t.isEmpty()) emit text(t);
}
