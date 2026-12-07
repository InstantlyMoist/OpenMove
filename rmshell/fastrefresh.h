// Fast screen updates while the user interacts (scrolling, page turns, typing), then one clean pass.
// Off by default: setting display.fastRefresh, or RMSHELL_FASTREFRESH=1 (=0 forces off).
// Mechanism (reverse engineered from libqsgepaper.so, see docs/configuration.md): the scene graph picks a
// waveform per region from an EPScreenModeMap; EPFramebuffer keeps a stack of whole-panel overrides
// (pushGlobalScreenMode/popGlobalScreenMode). On touch/key input we push EPAnimation (the fastest
// waveform, ~315 ms vs ~720 ms for UI); SETTLE_MS after the last input we pop it and redraw the whole
// panel once with EPUI, which clears the ghosting the fast waveform leaves.
#pragma once
#include <QObject>
#include <QEvent>
#include <QTimer>
#include <QGuiApplication>
#include <QVariantMap>
#include "epfb.h"
#include "sys.h"

class FastRefresh : public QObject {
public:
    static constexpr int SETTLE_MS = 1000;
    FastRefresh(Sys *sys, QObject *parent) : QObject(parent), m_sys(sys) {
        m_timer.setSingleShot(true);
        m_timer.setInterval(SETTLE_MS);
        connect(&m_timer, &QTimer::timeout, this, [this] { settle(); });
        connect(sys, &Sys::configChanged, this, [this] { apply(); });
        apply();
    }
    bool eventFilter(QObject *o, QEvent *e) override {
        switch (e->type()) {
        case QEvent::MouseButtonPress: case QEvent::MouseButtonRelease: case QEvent::MouseMove:
        case QEvent::TouchBegin: case QEvent::TouchUpdate: case QEvent::TouchEnd: case QEvent::KeyPress:
            begin(); break;
        default: break;
        }
        return QObject::eventFilter(o, e);
    }
private:
    bool wanted() const {
        const QByteArray env = qgetenv("RMSHELL_FASTREFRESH");
        if (!env.isEmpty()) return env != "0";
        return m_sys->config().value("display").toMap().value("fastRefresh").toBool();
    }
    void apply() {
        const bool on = wanted();
        if (on == m_on) return;
        m_on = on;
        if (on) qApp->installEventFilter(this);
        else { qApp->removeEventFilter(this); m_timer.stop(); settle(false); }
    }
    void begin() {
        EPFramebuffer *fb = EPFramebuffer::instance();
        if (!fb) return;
        if (!m_pushed) { fb->pushGlobalScreenMode(EPAnimation); m_pushed = true; }
        m_timer.start();
    }
    void settle(bool clean = true) {
        EPFramebuffer *fb = EPFramebuffer::instance();
        if (!fb || !m_pushed) return;
        fb->popGlobalScreenMode();
        m_pushed = false;
        if (clean) fb->swapBuffers(QRect(0, 0, 954, 1696), EPUI, {});   // the engine target already holds the page
    }
    Sys *m_sys;
    QTimer m_timer;
    bool m_on = false, m_pushed = false;
};
