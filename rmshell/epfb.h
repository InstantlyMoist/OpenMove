// The vendor e-ink engine in libqsgepaper.so (reverse engineered; see port/README.md).
#pragma once
#include <QRect>
#include <QFlags>
#include <QImage>

enum EPScreenMode : int { EPPen = 0, EPMono = 1, EPAnimation = 2, EPUI = 3, EPContent = 4 };
class EPFramebuffer {
public:
    enum UpdateFlag { NoFlag = 0 };
    static EPFramebuffer *instance();
    void swapBuffers(QRect, EPScreenMode, QFlags<UpdateFlag>);
    void pushGlobalScreenMode(EPScreenMode);   // whole-panel mode override for scene graph updates (a stack)
    void popGlobalScreenMode();
};
// what the engine shows: RGB32, 960×1696 (954 visible columns)
inline QImage *epTarget() {
    EPFramebuffer *fb = EPFramebuffer::instance();
    return fb ? *(QImage **)((char *)fb + 0xb0) : nullptr;
}
