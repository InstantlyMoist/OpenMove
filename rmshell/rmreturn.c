/* rmreturn — bring the rmshell launcher back from xochitl with a three-finger hold.
 *
 * Reads the multitouch screen (MT protocol B) without grabbing it, so xochitl
 * still gets every touch. When >= 3 fingers stay down for HOLD_MS while
 * xochitl is running, starts rmshell.service (which conflicts with xochitl).
 */
#define _GNU_SOURCE
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

#define HOLD_MS   1000
#define MAX_SLOTS 16
#define BITS_LONG (8 * sizeof(long))
#define TEST_BIT(b, a) ((a[(b) / BITS_LONG] >> ((b) % BITS_LONG)) & 1)

static long long now_ms(void) {
    struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1000LL + t.tv_nsec / 1000000;
}

/* touchscreen = has ABS_MT_SLOT + ABS_MT_TRACKING_ID and is not a pen digitizer */
static int open_touch(void) {
    DIR *d = opendir("/dev/input");
    if (!d) return -1;
    struct dirent *e; int found = -1;
    while (found < 0 && (e = readdir(d))) {
        if (strncmp(e->d_name, "event", 5)) continue;
        char p[300]; snprintf(p, sizeof p, "/dev/input/%s", e->d_name);
        int fd = open(p, O_RDONLY | O_CLOEXEC | O_NONBLOCK);
        if (fd < 0) continue;
        unsigned long abs[ABS_MAX / BITS_LONG + 1] = {0}, key[KEY_MAX / BITS_LONG + 1] = {0};
        ioctl(fd, EVIOCGBIT(EV_ABS, sizeof abs), abs);
        ioctl(fd, EVIOCGBIT(EV_KEY, sizeof key), key);
        if (TEST_BIT(ABS_MT_SLOT, abs) && TEST_BIT(ABS_MT_TRACKING_ID, abs) && !TEST_BIT(BTN_TOOL_PEN, key)) {
            char name[128] = "?"; ioctl(fd, EVIOCGNAME(sizeof name), name);
            fprintf(stderr, "rmreturn: touchscreen %s (%s)\n", p, name);
            found = fd;
        } else close(fd);
    }
    closedir(d);
    return found;
}

static int xochitl_active(void) {
    return system("/bin/systemctl -q is-active xochitl.service") == 0;
}

int main(void) {
    int fd;
    while ((fd = open_touch()) < 0) { fprintf(stderr, "rmreturn: no touchscreen yet\n"); sleep(5); }
    int slot = 0, ids[MAX_SLOTS];
    for (int i = 0; i < MAX_SLOTS; i++) ids[i] = -1;
    long long held_since = 0; int fired = 0;
    for (;;) {
        struct pollfd p = { .fd = fd, .events = POLLIN };
        int r = poll(&p, 1, 50);
        if (r > 0) {
            struct input_event ev;
            ssize_t n;
            while ((n = read(fd, &ev, sizeof ev)) == (ssize_t)sizeof ev) {
                if (ev.type != EV_ABS) continue;
                if (ev.code == ABS_MT_SLOT) slot = (ev.value >= 0 && ev.value < MAX_SLOTS) ? ev.value : 0;
                else if (ev.code == ABS_MT_TRACKING_ID) ids[slot] = ev.value;
            }
            if (n < 0 && errno != EAGAIN && errno != EINTR) { perror("rmreturn: read"); return 1; }  /* systemd restarts us */
        }
        int down = 0;
        for (int i = 0; i < MAX_SLOTS; i++) down += ids[i] >= 0;
        if (down >= 3) {
            if (!held_since) held_since = now_ms();
            if (!fired && now_ms() - held_since >= HOLD_MS) {
                fired = 1;
                if (access("/home/root/rmshell/rmshell", X_OK) == 0 && xochitl_active()) {
                    fprintf(stderr, "rmreturn: three-finger hold -> launcher\n");
                    if (system("/bin/systemctl --no-block start rmshell.service") != 0) {}
                }
            }
        } else { held_since = 0; fired = 0; }
    }
    return 1;
}
