// Test harness: `rmshell --browser-parse` without the rest of the launcher (see tests/browser-parse.sh).
#include "browserparse.h"
#include <QByteArray>
int main(int argc, char **argv) {
    if (argc < 2) return 2;
    QByteArray a0 = "x", a1 = "--browser-parse";
    char *av[64]; av[0] = a0.data(); av[1] = a1.data();
    int n = 2; for (int i = 1; i < argc && n < 63; i++) av[n++] = argv[i];
    return runBrowserParse(n, av);
}
