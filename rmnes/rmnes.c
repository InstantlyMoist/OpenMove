// rmnes: a Nintendo Entertainment System emulator for the rmshell launcher, built on the agnes core (MIT, kgabis/agnes).
// Same pattern as rmgb: the launcher owns the screen, the buttons and the e-ink updates.
//   rmnes <rom.nes> <save dir>
// Frames go to a shared file (/tmp/rmnes.fb: 16-byte header + 256x240 XRGB), buttons come from a FIFO
// (/tmp/rmnes.keys: 2 bytes per event, pressed + code):
//   0 right, 1 left, 2 up, 3 down, 4 A, 5 B, 6 Select, 7 Start, 100 save state, 101 load state.
// agnes has no sound and no battery save RAM yet: games play silent, progress is kept with Save/Load only.
#define _GNU_SOURCE
#include "agnes.h"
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

#define W AGNES_SCREEN_WIDTH
#define H AGNES_SCREEN_HEIGHT
struct header { uint32_t magic, frame, w, h; };
static struct header *hdr;
static uint32_t *screen, pixels[W * H];
static volatile sig_atomic_t quit;

static void onsig(int s) { (void)s; quit = 1; }

static void path_for(char *out, size_t n, const char *dir, const char *rom, const char *ext) {
    const char *base = strrchr(rom, '/'); base = base ? base + 1 : rom;
    char name[256]; snprintf(name, sizeof name, "%s", base);
    char *dot = strrchr(name, '.'); if (dot) *dot = 0;
    snprintf(out, n, "%s/%s%s", dir, name, ext);
}

static int read_file(const char *path, void **data, size_t *size) {
    FILE *f = fopen(path, "rb");
    if (!f) return 0;
    fseek(f, 0, SEEK_END); long n = ftell(f); fseek(f, 0, SEEK_SET);
    if (n <= 0) { fclose(f); return 0; }
    *data = malloc(n);
    if (!*data) { fclose(f); return 0; }
    *size = fread(*data, 1, n, f) == (size_t)n ? (size_t)n : 0;
    fclose(f);
    return *size > 0;
}

int main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: rmnes <rom.nes> <save dir>\n"); return 2; }
    const char *rom = argv[1], *saves = argv[2];
    signal(SIGTERM, onsig); signal(SIGINT, onsig); signal(SIGHUP, onsig);

    void *data; size_t size;
    if (!read_file(rom, &data, &size)) { fprintf(stderr, "rmnes: can't read %s\n", rom); return 1; }

    size_t fbsize = sizeof(struct header) + sizeof pixels;
    int fd = open("/tmp/rmnes.fb", O_RDWR | O_CREAT | O_TRUNC, 0600);
    if (fd < 0 || ftruncate(fd, fbsize) < 0) { perror("rmnes: framebuffer"); return 1; }
    hdr = mmap(NULL, fbsize, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (hdr == MAP_FAILED) { perror("rmnes: mmap"); return 1; }
    screen = (uint32_t *)(hdr + 1);
    hdr->w = W; hdr->h = H; hdr->frame = 0; hdr->magic = 0x4d454e45;   // "ENEM": any emulator frame, size in the header
    int keys = open("/tmp/rmnes.keys", O_RDONLY | O_NONBLOCK);

    agnes_t *agn = agnes_make();
    if (!agn || !agnes_load_ines_data(agn, data, size)) { fprintf(stderr, "rmnes: %s is not a NES game this emulator can run\n", rom); return 1; }
    free(data);

    mkdir(saves, 0755);
    char state[1024];
    path_for(state, sizeof state, saves, rom, ".state");
    const size_t stateSize = agnes_state_size();
    agnes_state_t *st = malloc(stateSize);

    agnes_input_t pad1 = {0};
    uint8_t held = 0;
    struct timespec next; clock_gettime(CLOCK_MONOTONIC, &next);
    while (!quit) {
        unsigned char ev[2];
        while (keys >= 0 && read(keys, ev, 2) == 2) {
            if (ev[1] < 8) { if (ev[0]) held |= 1 << ev[1]; else held &= ~(1 << ev[1]); }
            else if (ev[1] == 100 && ev[0] && st) {
                agnes_dump_state(agn, st);
                FILE *f = fopen(state, "wb"); if (f) { fwrite(st, 1, stateSize, f); fclose(f); }
            } else if (ev[1] == 101 && ev[0] && st) {
                FILE *f = fopen(state, "rb");
                if (f) { if (fread(st, 1, stateSize, f) == stateSize) agnes_restore_state(agn, st); fclose(f); }
            }
        }
        pad1.right = held & 1; pad1.left = held & 2; pad1.up = held & 4; pad1.down = held & 8;
        pad1.a = held & 16; pad1.b = held & 32; pad1.select = held & 64; pad1.start = held & 128;
        agnes_set_input(agn, &pad1, NULL);
        if (!agnes_next_frame(agn)) { fprintf(stderr, "rmnes: emulation stopped\n"); break; }
        for (int y = 0; y < H; y++)
            for (int x = 0; x < W; x++) {
                agnes_color_t c = agnes_get_screen_pixel(agn, x, y);
                pixels[y * W + x] = 0xff000000u | (c.r << 16) | (c.g << 8) | c.b;
            }
        memcpy(screen, pixels, sizeof pixels);
        __sync_synchronize();
        hdr->frame++;
        // NTSC: 60.0988 frames a second, about 16.64 ms each
        next.tv_nsec += 16639267;
        while (next.tv_nsec >= 1000000000L) { next.tv_nsec -= 1000000000L; next.tv_sec++; }
        struct timespec now; clock_gettime(CLOCK_MONOTONIC, &now);
        if (now.tv_sec > next.tv_sec + 1) next = now;           // fell far behind (suspend): don't race to catch up
        clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &next, NULL);
    }
    free(st);
    agnes_destroy(agn);
    return 0;
}
