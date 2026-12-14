// Pen as a pointer: the e-ink platform plugin only reads the touchscreen, so the
// marker would do nothing outside Notes. PenPointer reads the marker directly and
// turns pen-down / move / pen-up into mouse events for the whole UI, except over
// an open handwriting canvas (g_inkItem), where the canvas owns the pen.
#pragma once
#include <QObject>
#include <QRectF>
#include <QPointF>
class QWindow;
class QSocketNotifier;

class QQuickItem;
extern QQuickItem *g_inkItem;            // the open handwriting canvas, if any
#include <QRectF>
#include <QRect>
#include <QElapsedTimer>
#include <QTimer>
extern double g_penPressure;             // the pen's pressure 0..1 (0 when lifted), -1 when there is no pen with pressure
extern bool g_penEchoing;                 // a pen stroke is being drawn straight to the panel right now (the pad need not repaint it)
extern QRectF g_penEcho;                 // scene area where the pen's ink is drawn straight to the panel (fast pen waveform)

class PenPointer : public QObject {
public:
    PenPointer(QWindow *w, QObject *parent = nullptr);
private:
    void read();
    void report();
    QPointF toScene() const;
    void loadCalibration();
    void send(int type, QPointF p);
    QWindow *m_win;
    int m_fd = -1;
    QSocketNotifier *m_notifier = nullptr;
    int m_rx = 0, m_ry = 0;
    bool m_touch = false, m_down = false, m_ink = false, m_echo = false;
    QPointF m_last;
    QRect m_pending;
    QElapsedTimer m_sinceFlush;
    QTimer m_flushTimer;
    void echoTo(QPointF p);
    void flushEcho();
    qint64 m_calMtime = 0;
    int m_axisX = 0, m_axisY = 1;
    double m_ax = 954.0 / 6760, m_bx = 0, m_ay = 1696.0 / 11960, m_by = 0;
};
