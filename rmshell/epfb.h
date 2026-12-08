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
// push/popGlobalScreenMode are gone from libqsgepaper on some OS versions (3.28): look them up at run time,
// so a missing symbol only turns fast refresh off instead of stopping the program from loading.
#include <dlfcn.h>
inline bool epPushMode(EPFramebuffer *fb, EPScreenMode m) {
    using Fn = void (*)(EPFramebuffer *, EPScreenMode);
    static Fn f = (Fn)dlsym(RTLD_DEFAULT, "_ZN13EPFramebuffer20pushGlobalScreenModeE12EPScreenMode");
    if (f && fb) f(fb, m);
    return f && fb;
}
inline void epPopMode(EPFramebuffer *fb) {
    using Fn = void (*)(EPFramebuffer *);
    static Fn f = (Fn)dlsym(RTLD_DEFAULT, "_ZN13EPFramebuffer19popGlobalScreenModeEv");
    if (f && fb) f(fb);
}
// what the engine shows: RGB32, 960×1696 (954 visible columns). Its place inside EPFramebuffer differs between
// OS versions (+0xb0 on the ones we know), so it is found once by probing, and nullptr means "not found":
// callers then repaint through the scene graph (slower ink, no crash). Defined in pen.cpp.
QImage *epTarget();
