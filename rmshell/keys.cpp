#include "keys.h"
#include <QDir>
#include <QFile>
#include <QFileSystemWatcher>
#include <fcntl.h>
#include <unistd.h>
#include <sys/ioctl.h>
#include <linux/input.h>
#include <cerrno>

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
        const bool keys = bit(fd, 0, EV_KEY, EV_MAX) &&
            (bit(fd, EV_KEY, KEY_A, KEY_MAX) || bit(fd, EV_KEY, KEY_PAGEDOWN, KEY_MAX) || bit(fd, EV_KEY, KEY_RIGHT, KEY_MAX)
             || bit(fd, EV_KEY, KEY_VOLUMEUP, KEY_MAX) || bit(fd, EV_KEY, KEY_NEXTSONG, KEY_MAX) || bit(fd, EV_KEY, KEY_SPACE, KEY_MAX));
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
            if (r < 0 && errno != EAGAIN) {          // gone (disconnected)
                fprintf(stderr, "[rmshell] keys: %s disconnected\n", qPrintable(it->name));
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

void Keys::handle(Dev &d, int code, int value) {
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
