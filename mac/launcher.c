// Neo Video Director for Mac: the app's own small starter.
// First start (nothing installed yet): opens Terminal with the installer so you can watch it.
// After that: starts the app (Python + the agent) without any window of its own.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <libgen.h>
#include <limits.h>
#include <mach-o/dyld.h>

int main(int argc, char **argv) {
    char exe[PATH_MAX], real[PATH_MAX], res[PATH_MAX], script[PATH_MAX];
    uint32_t n = sizeof(exe);
    if (_NSGetExecutablePath(exe, &n) != 0 || !realpath(exe, real)) return 1;
    char *dir = dirname(real);                       /* .../Neo Video Director.app/Contents/MacOS */
    snprintf(res, sizeof(res), "%s/../Resources", dir);
    snprintf(script, sizeof(script), "%s/start.sh", res);
    execl("/bin/bash", "bash", script, (char *)NULL);
    return 1;
}
