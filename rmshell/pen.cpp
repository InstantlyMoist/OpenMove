#include "pen.h"
#include <QWindow>
#include <QQuickItem>
#include <QSocketNotifier>
#include <QMouseEvent>
#include <QPointingDevice>
#include <QCoreApplication>
#include <QFile>
#include <QFileInfo>
#include <QDir>
#include <fcntl.h>
#include <unistd.h>
#include <linux/input.h>
#include <cstdio>

QQuickItem *g_inkItem = nullptr;

PenPointer::PenPointer(QWindow *w, QObject *parent) : QObject(parent), m_win(w) {
    for (const QString &e : QDir("/sys/class/input").entryList({"event*"}, QDir::Dirs | QDir::System | QDir::NoDotAndDotDot)) {
        QFile n("/sys/class/input/" + e + "/device/name");
        if (!n.open(QIODevice::ReadOnly) || !n.readAll().contains("marker")) continue;
        m_fd = ::open(QFile::encodeName("/dev/input/" + e).constData(), O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (m_fd >= 0) fprintf(stderr, "[rmshell] pen pointer on /dev/input/%s\n", qPrintable(e));
        break;
    }
    if (m_fd < 0) return;
    loadCalibration();
    m_notifier = new QSocketNotifier(m_fd, QSocketNotifier::Read, this);
    connect(m_notifier, &QSocketNotifier::activated, this, [this]() { read(); });
}

void PenPointer::loadCalibration() {               // same file and format as the Notes calibration
    const QString path = "/home/root/rmshell/pen.conf";
    const qint64 mt = QFileInfo(path).lastModified().toMSecsSinceEpoch();
    if (mt == m_calMtime) return;
    m_calMtime = mt;
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) return;
    const QStringList v = QString::fromUtf8(f.readAll()).simplified().split(' ');
    if (v.size() < 6) return;
    m_axisX = v[0].toInt(); m_axisY = v[1].toInt();
    m_ax = v[2].toDouble(); m_bx = v[3].toDouble(); m_ay = v[4].toDouble(); m_by = v[5].toDouble();
}

QPointF PenPointer::toScene() const {
    const int raw[2] = {m_rx, m_ry};
    return QPointF(m_ax * raw[m_axisX] + m_bx, m_ay * raw[m_axisY] + m_by);
}

void PenPointer::send(int type, QPointF p) {
    const bool press = type == QEvent::MouseButtonPress, release = type == QEvent::MouseButtonRelease;
    QMouseEvent ev(QEvent::Type(type), p, p, m_win->mapToGlobal(p), Qt::LeftButton,
                   release ? Qt::NoButton : Qt::LeftButton, Qt::NoModifier, QPointingDevice::primaryPointingDevice());
    QCoreApplication::sendEvent(m_win, &ev);
    Q_UNUSED(press);
}

void PenPointer::read() {
    input_event ev;
    while (::read(m_fd, &ev, sizeof ev) == (ssize_t)sizeof ev) {
        if (ev.type == EV_ABS && ev.code == ABS_X) m_rx = ev.value;
        else if (ev.type == EV_ABS && ev.code == ABS_Y) m_ry = ev.value;
        else if (ev.type == EV_KEY && ev.code == BTN_TOUCH) m_touch = ev.value;
        else if (ev.type == EV_SYN && ev.code == SYN_REPORT) report();
    }
}

void PenPointer::report() {
    if (m_touch && !m_down) {
        loadCalibration();
        const QPointF p = toScene();
        m_down = true;
        m_ink = g_inkItem && g_inkItem->isVisible() && g_inkItem->mapRectToScene(g_inkItem->boundingRect()).contains(p);         // the canvas draws this stroke itself
        if (!m_ink) send(QEvent::MouseButtonPress, p);
    } else if (m_touch && m_down) {
        if (!m_ink) send(QEvent::MouseMove, toScene());
    } else if (!m_touch && m_down) {
        m_down = false;
        if (!m_ink) send(QEvent::MouseButtonRelease, toScene());
    }
}
