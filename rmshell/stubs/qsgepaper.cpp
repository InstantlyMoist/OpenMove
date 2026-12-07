// Link-time stand-in for reMarkable's libqsgepaper.so, used only when building without a copy of
// the tablet's libraries (CI, release builds). It defines the two symbols OpenMove calls and is
// never shipped: on the tablet the dynamic loader picks up the real library.
#include "../epfb.h"
EPFramebuffer *EPFramebuffer::instance() { return nullptr; }
void EPFramebuffer::swapBuffers(QRect, EPScreenMode, QFlags<EPFramebuffer::UpdateFlag>) {}
void EPFramebuffer::pushGlobalScreenMode(EPScreenMode) {}
void EPFramebuffer::popGlobalScreenMode() {}
