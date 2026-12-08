// rmgg: a Sega Game Gear emulator for the rmshell launcher, built on the Gearsystem core (GPL-3, drhelius/Gearsystem).
// Same pattern as rmgb and rmnes: the launcher owns the screen, the buttons and the e-ink updates.
//   rmgg <rom.gg> <save dir>
// Frames go to a shared file (/tmp/rmgg.fb: 16-byte header + 160x144 XRGB), buttons come from a FIFO
// (/tmp/rmgg.keys: 2 bytes per event, pressed + code):
//   0 right, 1 left, 2 up, 3 down, 4 button 1, 5 button 2, 7 Start, 100 save state, 101 load state.
// With EMU_AUDIO=1 the sound goes to stdout as 48 kHz stereo S16_LE (resampled from the core's 44.1 kHz).
// The cartridge's battery RAM is written to <save dir>/<game>.sav every 30 s and on exit.
#include "GearsystemCore.h"
#include "definitions.h"
#include <cerrno>
#include <csignal>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <fcntl.h>
#include <string>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>

#define W GS_RESOLUTION_GG_WIDTH
#define H GS_RESOLUTION_GG_HEIGHT
struct Header { uint32_t magic, frame, w, h; };
static Header *hdr;
static uint32_t *screen;
static uint32_t pixels[W * H];
static volatile sig_atomic_t quit;
static bool audio;
static int afill;
static int16_t abuf[8192];
static uint64_t inFrames, outFrames;      // resampler: input frames (44.1 kHz) and output frames (48 kHz) so far

// the core logs to stdout by default, which would mix into the sound: keep it quiet
bool g_mcp_stdio_mode = true;

static void onsig(int s) { (void)s; quit = 1; }

static void flush_audio() {
    // a full pipe drops sound instead of stalling the game
    if (afill && write(1, abuf, afill * 2) < 0 && errno != EAGAIN) audio = false;
    afill = 0;
}

// 44.1 kHz stereo in, 48 kHz stereo out (nearest sample: the sound is a little crisp, but in time)
static void resample(const int16_t *in, int frames) {
    if (!audio) return;
    for (;;) {
        uint64_t src = outFrames * 44100 / 48000;
        if (src - inFrames >= (uint64_t)frames) break;
        const int16_t *f = in + 2 * (src - inFrames);
        abuf[afill++] = f[0]; abuf[afill++] = f[1];
        outFrames++;
        if (afill >= (int)(sizeof abuf / sizeof abuf[0])) flush_audio();
    }
    inFrames += frames;
}

static void path_for(std::string &out, const std::string &dir, const std::string &rom, const char *ext) {
    std::string base = rom.substr(rom.find_last_of('/') == std::string::npos ? 0 : rom.find_last_of('/') + 1);
    size_t dot = base.find_last_of('.');
    if (dot != std::string::npos) base = base.substr(0, dot);
    out = dir + "/" + base + ext;
}

int main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: rmgg <rom.gg> <save dir>\n"); return 2; }
    const std::string rom = argv[1], saves = argv[2];
    audio = getenv("EMU_AUDIO") && !strcmp(getenv("EMU_AUDIO"), "1");
    if (audio) fcntl(1, F_SETFL, fcntl(1, F_GETFL) | O_NONBLOCK);
    signal(SIGTERM, onsig); signal(SIGINT, onsig); signal(SIGHUP, onsig); signal(SIGPIPE, SIG_IGN);

    const size_t fbsize = sizeof(Header) + sizeof pixels;
    int fd = open("/tmp/rmgg.fb", O_RDWR | O_CREAT | O_TRUNC, 0600);
    if (fd < 0 || ftruncate(fd, fbsize) < 0) { perror("rmgg: framebuffer"); return 1; }
    hdr = static_cast<Header *>(mmap(nullptr, fbsize, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0));
    if (hdr == MAP_FAILED) { perror("rmgg: mmap"); return 1; }
    screen = reinterpret_cast<uint32_t *>(hdr + 1);
    hdr->w = W; hdr->h = H; hdr->frame = 0; hdr->magic = 0x4d454e45;   // "ENEM": same header as rmnes, size in the header
    int keys = open("/tmp/rmgg.keys", O_RDONLY | O_NONBLOCK);

    mkdir(saves.c_str(), 0755);
    std::string sav, state;
    path_for(sav, saves, rom, ".sav");
    path_for(state, saves, rom, ".state");

    GearsystemCore *core = new GearsystemCore();
    core->Init(GS_PIXEL_RGBA8888);
    if (!core->LoadROM(rom.c_str())) { fprintf(stderr, "rmgg: can't load %s\n", rom.c_str()); return 1; }
    GS_RuntimeInfo info;
    if (!core->GetRuntimeInfo(info) || info.screen_width != W || info.screen_height != H) {
        fprintf(stderr, "rmgg: %s is not a Game Gear game\n", rom.c_str());
        return 1;
    }
    core->LoadRam(sav.c_str(), true);

    static uint8_t frame[GS_RESOLUTION_MAX_WIDTH_WITH_OVERSCAN * GS_RESOLUTION_MAX_HEIGHT_WITH_OVERSCAN * 4];
    static int16_t samples[8192];
    uint8_t held = 0, prev = 0;
    time_t lastSave = time(nullptr);
    struct timespec next; clock_gettime(CLOCK_MONOTONIC, &next);
    while (!quit) {
        unsigned char ev[2];
        while (keys >= 0 && read(keys, ev, 2) == 2) {
            if (ev[1] < 8) { if (ev[0]) held |= 1 << ev[1]; else held &= ~(1 << ev[1]); }
            else if (ev[1] == 100 && ev[0]) { core->SaveState(state.c_str()); core->SaveRam(sav.c_str(), true); }
            else if (ev[1] == 101 && ev[0]) core->LoadState(state.c_str());
        }
        // bit -> Game Gear button (right, left, up, down, button 1, button 2, -, start)
        static const GS_Keys map[8] = {Key_Right, Key_Left, Key_Up, Key_Down, Key_1, Key_2, Key_None, Key_Start};
        for (int b = 0; b < 8; b++) {
            if (!map[b]) continue;
            const bool now = held & (1 << b), was = prev & (1 << b);
            if (now && !was) core->KeyPressed(Joypad_1, map[b]);
            else if (!now && was) core->KeyReleased(Joypad_1, map[b]);
        }
        prev = held;

        int count = 0;
        core->RunToVBlank(frame, samples, &count);
        resample(samples, count / 2);
        for (int i = 0; i < W * H; i++) {
            // the core writes RGBA bytes; the screen wants 0xffRRGGBB
            const uint8_t *p = frame + i * 4;
            pixels[i] = 0xff000000u | (uint32_t(p[0]) << 16) | (uint32_t(p[1]) << 8) | p[2];
        }
        memcpy(screen, pixels, sizeof pixels);
        __sync_synchronize();
        hdr->frame++;
        flush_audio();
        // 59.92 frames a second (NTSC), about 16.69 ms each
        next.tv_nsec += 16689300;
        while (next.tv_nsec >= 1000000000L) { next.tv_nsec -= 1000000000L; next.tv_sec++; }
        struct timespec now; clock_gettime(CLOCK_MONOTONIC, &now);
        if (now.tv_sec > next.tv_sec + 1) next = now;          // fell far behind (suspend): don't race to catch up
        clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &next, nullptr);
        if (time(nullptr) - lastSave >= 30) { core->SaveRam(sav.c_str(), true); lastSave = time(nullptr); }
    }
    core->SaveRam(sav.c_str(), true);
    delete core;
    return 0;
}
