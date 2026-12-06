// doomgeneric platform layer for the rmshell launcher on the reMarkable.
// Frames go to a shared file (/tmp/rmdoom.fb: 16-byte header + 320x200 XRGB),
// keys come from a FIFO (/tmp/rmdoom.keys: 2 bytes per event, pressed + doom key).
// The launcher owns the display and the touchscreen; this process only plays.
#include "doomgeneric.h"
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/prctl.h>
#include <time.h>
#include <unistd.h>

#define FB_PATH "/tmp/rmdoom.fb"
#define KEY_PATH "/tmp/rmdoom.keys"

struct header { uint32_t magic, frame, w, h; };
static struct header *hdr;
static uint32_t *pixels;
static int keyfd = -1;

void DG_Init(void) {
    const size_t sz = sizeof(struct header) + DOOMGENERIC_RESX * DOOMGENERIC_RESY * 4;
    int fd = open(FB_PATH, O_RDWR | O_CREAT, 0644);
    if (fd < 0 || ftruncate(fd, sz) < 0) { perror("rmdoom fb"); exit(1); }
    void *m = mmap(NULL, sz, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (m == MAP_FAILED) { perror("rmdoom mmap"); exit(1); }
    hdr = m; pixels = (uint32_t *)(hdr + 1);
    hdr->w = DOOMGENERIC_RESX; hdr->h = DOOMGENERIC_RESY; hdr->frame = 0; hdr->magic = 0x4d4f4f44;   // "DOOM"
    keyfd = open(KEY_PATH, O_RDONLY | O_NONBLOCK);
    if (keyfd < 0) perror("rmdoom keys");
}

void DG_DrawFrame(void) {
    memcpy(pixels, DG_ScreenBuffer, DOOMGENERIC_RESX * DOOMGENERIC_RESY * 4);
    __sync_synchronize();
    hdr->frame++;
}

void DG_SleepMs(uint32_t ms) { usleep(ms * 1000); }

uint32_t DG_GetTicksMs(void) {
    struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t);
    return (uint32_t)(t.tv_sec * 1000 + t.tv_nsec / 1000000);
}

int DG_GetKey(int *pressed, unsigned char *key) {
    unsigned char b[2];
    if (keyfd >= 0 && read(keyfd, b, 2) == 2) { *pressed = b[0]; *key = b[1]; return 1; }
    return 0;
}

void DG_SetWindowTitle(const char *title) { (void)title; }

int main(int argc, char **argv) {
    prctl(PR_SET_PDEATHSIG, SIGTERM);              // never outlive the launcher
    doomgeneric_Create(argc, argv);
    for (;;) doomgeneric_Tick();
}
