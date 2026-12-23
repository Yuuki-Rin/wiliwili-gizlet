/*
 * Gizlet OS launcher for wiliwili.
 *
 * The Gizlet Launcher starts this dynamic AArch64 ELF through Runtime 1's
 * gizlet-run.  We point SDL at KMSDRM, put the bundled libs in front of
 * Runtime 1's libraries, and hand over to gizlet-run a second time so the
 * real wiliwili binary is also started with Runtime 1's loader and env.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main(void) {
    const char *app = getenv("GIZLET_APP_DIR");
    const char *rt1 = getenv("GIZLET_RUNTIME_1");
    if (!app || !*app || !rt1 || !*rt1) {
        fputs("wiliwili-launch: GIZLET_APP_DIR and GIZLET_RUNTIME_1 are required\n", stderr);
        return 1;
    }
    if (chdir(app) != 0) {
        perror("wiliwili-launch: chdir");
        return 1;
    }

    char libdir[4096], target[4096], runner[4096];
    if (snprintf(libdir, sizeof(libdir), "%s/lib", app) >= (int)sizeof(libdir) ||
        snprintf(target, sizeof(target), "%s/bin/wiliwili", app) >= (int)sizeof(target) ||
        snprintf(runner, sizeof(runner), "%s/bin/gizlet-run", rt1) >= (int)sizeof(runner)) {
        fputs("wiliwili-launch: path too long\n", stderr);
        return 1;
    }

    setenv("LD_LIBRARY_PATH", libdir, 1);
    setenv("SDL_VIDEODRIVER", "kmsdrm", 1);
    setenv("SDL_AUDIODRIVER", "alsa", 1);
    setenv("MALLOC_ARENA_MAX", "2", 1);
    unsetenv("DISPLAY");
    unsetenv("WAYLAND_DISPLAY");

    char *const argv[] = { runner, target, NULL };
    execv(runner, argv);
    fprintf(stderr, "wiliwili-launch: exec %s: %s\n", runner, strerror(errno));
    return 127;
}
