// rmgb: a Game Boy / Game Boy Color emulator for the rmshell launcher, built on the SameBoy core (MIT).
// Same pattern as rmdoom: the launcher owns the screen, the touchscreen and the e-ink updates.
//   rmgb <rom> <save dir> <boot rom dir>
// Frames go to a shared file (/tmp/rmgb.fb: 16-byte header + 160x144 XRGB),
// buttons come from a FIFO (/tmp/rmgb.keys: 2 bytes per event, pressed + code):
//   0-7 the Game Boy buttons (right, left, up, down, A, B, Select, Start), 100 save state, 101 load state.
// With RMGB_AUDIO=1 the sound goes to stdout as 48 kHz stereo S16_LE (the launcher pipes it to the headphones).
// The cartridge's save memory is written to <save dir>/<rom name>.sav every 30 s and on exit.
#define _GNU_SOURCE
#include <Core/gb.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define W 160
#define H 144
struct header { uint32_t magic, frame, w, h; };
static struct header *hdr;
static uint32_t *screen, pixels[W * H];
static volatile sig_atomic_t quit;
static int audio;
static int16_t abuf[4096];
static int afill;

static uint32_t rgb(GB_gameboy_t *gb, uint8_t r, uint8_t g, uint8_t b) { (void)gb; return 0xff000000u | (r << 16) | (g << 8) | b; }
static void vblank(GB_gameboy_t *gb, GB_vblank_type_t t) {
    (void)gb; (void)t;
    memcpy(screen, pixels, sizeof pixels);
    __sync_synchronize();
    hdr->frame++;
}
static void flush_audio(void) {
    if (afill && write(1, abuf, afill * 2) < 0 && errno != EAGAIN) audio = 0;   // a full pipe drops sound, never stalls the game
    afill = 0;
}
static void sample(GB_gameboy_t *gb, GB_sample_t *s) {
    (void)gb;
    if (!audio) return;
    abuf[afill++] = s->left; abuf[afill++] = s->right;
    if (afill >= (int)(sizeof abuf / sizeof abuf[0])) flush_audio();
}
static void onsig(int s) { (void)s; quit = 1; }

static void path_for(char *out, size_t n, const char *dir, const char *rom, const char *ext) {
    const char *base = strrchr(rom, '/'); base = base ? base + 1 : rom;
    char name[256]; snprintf(name, sizeof name, "%s", base);
    char *dot = strrchr(name, '.'); if (dot) *dot = 0;
    snprintf(out, n, "%s/%s%s", dir, name, ext);
}

int main(int argc, char **argv) {
    if (argc < 4) { fprintf(stderr, "usage: rmgb <rom> <save dir> <boot rom dir>\n"); return 2; }
    const char *rom = argv[1], *saves = argv[2], *boot = argv[3];
    audio = getenv("RMGB_AUDIO") && !strcmp(getenv("RMGB_AUDIO"), "1");
    if (audio) fcntl(1, F_SETFL, fcntl(1, F_GETFL) | O_NONBLOCK);
    signal(SIGTERM, onsig); signal(SIGINT, onsig); signal(SIGHUP, onsig); signal(SIGPIPE, SIG_IGN);

    // Game Boy Color games (header byte 0x143 bit 7) on a Color, the rest on the original grey Game Boy
    FILE *f = fopen(rom, "rb");
    if (!f) { fprintf(stderr, "rmgb: can't open %s\n", rom); return 1; }
    unsigned char head[0x150] = {0};
    size_t got = fread(head, 1, sizeof head, f); fclose(f);
    const int color = got > 0x143 && (head[0x143] & 0x80);

    size_t fbsize = sizeof(struct header) + sizeof pixels;
    int fd = open("/tmp/rmgb.fb", O_RDWR | O_CREAT | O_TRUNC, 0600);
    if (fd < 0 || ftruncate(fd, fbsize) < 0) { perror("rmgb: framebuffer"); return 1; }
    hdr = mmap(NULL, fbsize, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (hdr == MAP_FAILED) { perror("rmgb: mmap"); return 1; }
    screen = (uint32_t *)(hdr + 1);
    hdr->w = W; hdr->h = H; hdr->frame = 0; hdr->magic = 0x594f4247;   // "GBOY"
    int keys = open("/tmp/rmgb.keys", O_RDONLY | O_NONBLOCK);

    GB_gameboy_t *gb = GB_init(GB_alloc(), color ? GB_MODEL_CGB_E : GB_MODEL_DMG_B);
    char p[1024];
    snprintf(p, sizeof p, "%s/%s", boot, color ? "cgb_boot.bin" : "dmg_boot.bin");
    if (GB_load_boot_rom(gb, p)) { fprintf(stderr, "rmgb: no boot rom %s\n", p); return 1; }
    if (GB_load_rom(gb, rom)) { fprintf(stderr, "rmgb: can't load %s\n", rom); return 1; }
    GB_set_pixels_output(gb, pixels);
    GB_set_rgb_encode_callback(gb, rgb);
    GB_set_vblank_callback(gb, vblank);
    GB_set_sample_rate(gb, 48000);
    GB_apu_set_sample_callback(gb, sample);
    char sav[1024], state[1024];
    mkdir(saves, 0755);
    path_for(sav, sizeof sav, saves, rom, ".sav");
    path_for(state, sizeof state, saves, rom, ".state");
    GB_load_battery(gb, sav);

    struct timespec next; clock_gettime(CLOCK_MONOTONIC, &next);
    time_t lastSave = time(NULL);
    while (!quit) {
        unsigned char ev[2];
        while (keys >= 0 && read(keys, ev, 2) == 2) {
            if (ev[1] < 8) GB_set_key_state(gb, (GB_key_t)ev[1], ev[0]);
            else if (ev[1] == 100 && ev[0]) { GB_save_state(gb, state); GB_save_battery(gb, sav); }
            else if (ev[1] == 101 && ev[0]) GB_load_state(gb, state);
        }
        GB_run_frame(gb);
        // its return value (emulated time) is reset by the core's own syncing, so pace at the hardware's frame time:
        // 70224 clocks at 4.194304 MHz (Color double speed still shows one frame per 70224 normal-speed clocks)
        const long ns = 16742706;
        flush_audio();
        next.tv_nsec += ns;
        while (next.tv_nsec >= 1000000000L) { next.tv_nsec -= 1000000000L; next.tv_sec++; }
        struct timespec now; clock_gettime(CLOCK_MONOTONIC, &now);
        if (now.tv_sec > next.tv_sec + 1) next = now;            // fell far behind (suspend): don't race to catch up
        clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &next, NULL);
        if (time(NULL) - lastSave >= 30) { GB_save_battery(gb, sav); lastSave = time(NULL); }
    }
    GB_save_battery(gb, sav);
    GB_free(gb);
    return 0;
}
