#include <stdio.h>
#include <fcntl.h>
#include <linux/input.h>
#include <sys/ioctl.h>
#include <unistd.h>
int main(int c, char **v) {
  for (int i = 1; i < c; i++) {
    int fd = open(v[i], O_RDONLY); if (fd < 0) { perror(v[i]); continue; }
    char name[128] = ""; ioctl(fd, EVIOCGNAME(sizeof name), name);
    printf("%s (%s)\n", v[i], name);
    unsigned long bits[ABS_MAX/64+1] = {0}; ioctl(fd, EVIOCGBIT(EV_ABS, sizeof bits), bits);
    for (int a = 0; a < ABS_MAX; a++) if (bits[a/64] >> (a%64) & 1) {
      struct input_absinfo ai; ioctl(fd, EVIOCGABS(a), &ai);
      printf("  abs 0x%02x min %d max %d res %d\n", a, ai.minimum, ai.maximum, ai.resolution);
    }
    unsigned long kb[KEY_MAX/64+1] = {0}; ioctl(fd, EVIOCGBIT(EV_KEY, sizeof kb), kb);
    printf("  keys:"); for (int k = 0; k < KEY_MAX; k++) if (kb[k/64] >> (k%64) & 1) printf(" 0x%x", k); printf("\n");
    unsigned long pb = 0; ioctl(fd, EVIOCGPROP(sizeof pb), &pb); printf("  props 0x%lx\n", pb);
    close(fd);
  }
}
