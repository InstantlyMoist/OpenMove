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
#include <sys/ioctl.h>
#include <cstdio>
#include <cstring>

#include <QPainter>
#include "epfb.h"

// ── finding the engine's image ──────────────────────────────────────────────
// A wrong guess must not crash, so memory is probed before it is read: write() to a pipe fails with
// EFAULT on an address that isn't mapped, where reading it directly would be a segfault.
static bool readable(const void *p, size_t n) {
    static int fds[2] = {-1, -1};
    if (fds[0] < 0 && ::pipe2(fds, O_CLOEXEC | O_NONBLOCK) != 0) { fds[0] = -1; return false; }
    const ssize_t w = ::write(fds[1], p, n);
    char buf[512];
    while (::read(fds[0], buf, sizeof buf) > 0) {}
    return w == (ssize_t)n;
}

static QImage *imageAt(EPFramebuffer *fb, int off) {
    if (!readable((char *)fb + off, sizeof(void *))) return nullptr;
    QImage *img = *(QImage **)((char *)fb + off);
    if (!img || (quintptr(img) & 7) || !readable(img, sizeof(QImage))) return nullptr;
    void *d = nullptr;                                          // QImage's only data member, its d-pointer, comes last
    memcpy(&d, (char *)img + sizeof(QImage) - sizeof(void *), sizeof d);
    if (!d || (quintptr(d) & 7) || !readable(d, 64)) return nullptr;
    const QImage::Format f = img->format();
    if (f != QImage::Format_RGB32 && f != QImage::Format_ARGB32 && f != QImage::Format_ARGB32_Premultiplied) return nullptr;
    if (img->width() < 954 || img->width() > 1100 || img->height() < 1696 || img->height() > 1800) return nullptr;
    const uchar *bits = img->constBits();
    if (!bits || !readable(bits, 256) || !readable(bits + qsizetype(img->bytesPerLine()) * (img->height() - 1), 256)) return nullptr;
    return img;
}

QImage *epTarget() {
    static int off = -2;                                        // -2: not looked for yet, -1: not found
    EPFramebuffer *fb = EPFramebuffer::instance();
    if (!fb || off == -1) return nullptr;
    if (off >= 0) return *(QImage **)((char *)fb + off);
    QList<int> tries{0xb0};
    for (int o = 0; o <= 0x300; o += 8) if (o != 0xb0) tries << o;
    for (int o : std::as_const(tries))
        if (imageAt(fb, o)) { off = o; fprintf(stderr, "[rmshell] engine image at +0x%x\n", o); return *(QImage **)((char *)fb + o); }
    off = -1;
    fprintf(stderr, "[rmshell] engine image not found: fast ink and game drawing are off\n");
    return nullptr;
}

QQuickItem *g_inkItem = nullptr;
QRectF g_penEcho;
bool g_penEchoing = false;
double g_penPressure = -1;
static int s_pMin = 0, s_pMax = 4096;              // the pen's pressure range, read from the device

PenPointer::PenPointer(QWindow *w, QObject *parent) : QObject(parent), m_win(w) {
    for (const QString &e : QDir("/sys/class/input").entryList({"event*"}, QDir::Dirs | QDir::System | QDir::NoDotAndDotDot)) {
        QFile n("/sys/class/input/" + e + "/device/name");
        if (!n.open(QIODevice::ReadOnly) || !n.readAll().contains("marker")) continue;
        m_fd = ::open(QFile::encodeName("/dev/input/" + e).constData(), O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (m_fd >= 0) fprintf(stderr, "[rmshell] pen pointer on /dev/input/%s\n", qPrintable(e));
        break;
    }
    if (m_fd < 0) return;
    input_absinfo ai;
    if (ioctl(m_fd, EVIOCGABS(ABS_PRESSURE), &ai) == 0 && ai.maximum > ai.minimum) { s_pMin = ai.minimum; s_pMax = ai.maximum; g_penPressure = 0; }
    loadCalibration();
    m_flushTimer.setSingleShot(true);
    connect(&m_flushTimer, &QTimer::timeout, this, [this]() { flushEcho(); });
    m_sinceFlush.start();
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

// Ink echo: inside g_penEcho the stroke is drawn straight into the engine's buffer and pushed with the
// pen waveform (like Notes), so writing shows up at once. QML still gets the mouse events (for
// recognition) and repaints the area through the scene graph afterwards, which replaces the ink.
void PenPointer::echoTo(QPointF p) {
    QImage *t = epTarget();
    if (!t) return;
    const double w = 3.2;
    QPainter tp(t);
    tp.setRenderHint(QPainter::Antialiasing);
    tp.setClipRect(g_penEcho.toAlignedRect());
    tp.setPen(QPen(Qt::black, w, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    if (p == m_last) tp.drawPoint(p); else tp.drawLine(m_last, p);
    tp.end();
    m_pending |= (QRectF(m_last, p).normalized().adjusted(-w, -w, w, w).toAlignedRect() & g_penEcho.toAlignedRect());
    m_last = p;
    if (m_sinceFlush.elapsed() >= 6) flushEcho();
    else if (!m_flushTimer.isActive()) m_flushTimer.start(6);
}

void PenPointer::flushEcho() {
    m_flushTimer.stop();
    if (m_pending.isEmpty()) return;
    if (EPFramebuffer *fb = EPFramebuffer::instance()) fb->swapBuffers(m_pending, EPPen, {});
    m_pending = QRect();
    m_sinceFlush.restart();
}

void PenPointer::read() {
    input_event ev;
    while (::read(m_fd, &ev, sizeof ev) == (ssize_t)sizeof ev) {
        if (ev.type == EV_ABS && ev.code == ABS_X) m_rx = ev.value;
        else if (ev.type == EV_ABS && ev.code == ABS_Y) m_ry = ev.value;
        else if (ev.type == EV_ABS && ev.code == ABS_PRESSURE) g_penPressure = qBound(0.0, double(ev.value - s_pMin) / (s_pMax - s_pMin), 1.0);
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
        m_echo = !m_ink && g_penEcho.contains(p);
        if (m_echo) { m_last = p; echoTo(p); }
        g_penEchoing = m_echo;
        if (!m_ink) send(QEvent::MouseButtonPress, p);
    } else if (m_touch && m_down) {
        const QPointF p = toScene();
        if (m_echo) echoTo(p);
        if (!m_ink) send(QEvent::MouseMove, p);
    } else if (!m_touch && m_down) {
        m_down = false; g_penEchoing = false; g_penPressure = 0;
        if (m_echo) { flushEcho(); m_echo = false; }
        if (!m_ink) send(QEvent::MouseButtonRelease, toScene());
    }
}
