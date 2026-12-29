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

/*
 * Gizlet OS 0.37 stopped exporting SDL_GAMECONTROLLERCONFIG: its virtual Xbox
 * 360 pad now uses the standard xpad wire layout (b0 = physical south, b1 =
 * physical east, b2 = physical west, b3 = physical north). wiliwili's UI is
 * built around the handheld's labels (A east, B south, X north, Y west), so
 * when the system has no mapping of its own, supply one that:
 *   - keeps A/B on the side selected by GIZLET_SWAP_AB (0 = physical A on
 *     confirm / B on back, 1 = B on confirm / A on back), and
 *   - maps X/Y to the handheld's labels: X is the physical north button
 *     (b3) and Y is the physical west button (b2).
 * Older Gizlet OS releases already set SDL_GAMECONTROLLERCONFIG for us and
 * must be left untouched.
 */
static const char VPAD_CRC[]  = "030081b85e0400008e02000010010000,Microsoft X-Box 360 pad,";
static const char VPAD_ZERO[] = "030000005e0400008e02000010010000,Microsoft X-Box 360 pad,";
static const char VPAD_TAIL[] =
    "leftshoulder:b4,rightshoulder:b5,lefttrigger:a2,righttrigger:a5,"
    "back:b6,start:b7,leftstick:b9,rightstick:b10,"
    "dpup:h0.1,dpdown:h0.4,dpleft:h0.8,dpright:h0.2,"
    "guide:b8,leftx:a0,lefty:a1,rightx:a3,righty:a4,platform:Linux,";

static int install_vpad_mapping(void) {
    const char *swap     = getenv("GIZLET_SWAP_AB");
    const char *existing = getenv("SDL_GAMECONTROLLERCONFIG");
    if (!swap || !*swap || (existing && *existing)) return 0;

    const char *face = strcmp(swap, "1") == 0
                           ? "a:b0,b:b1,x:b3,y:b2,"
                           : "a:b1,b:b0,x:b3,y:b2,";
    char mapping[1024];
    int len = snprintf(mapping, sizeof(mapping), "%s%s%s\n%s%s%s", VPAD_CRC, face, VPAD_TAIL, VPAD_ZERO, face,
                       VPAD_TAIL);
    if (len < 0 || (size_t)len >= sizeof(mapping)) {
        errno = EOVERFLOW;
        return -1;
    }
    return setenv("SDL_GAMECONTROLLERCONFIG", mapping, 1);
}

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
    if (install_vpad_mapping() != 0) {
        perror("wiliwili-launch: SDL_GAMECONTROLLERCONFIG");
        return 1;
    }

    char *const argv[] = { runner, target, NULL };
    execv(runner, argv);
    fprintf(stderr, "wiliwili-launch: exec %s: %s\n", runner, strerror(errno));
    return 127;
}
