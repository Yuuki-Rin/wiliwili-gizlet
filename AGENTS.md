# AGENTS.md — wiliwili for Gizlet OS

This repository holds the Gizlet OS port of **wiliwili v1.6.0** (upstream:
<https://github.com/xfangfang/wiliwili>, GPL-3.0, author xfangfang). It is an
unofficial community port; keep the upstream credits and GPL notices visible.

## Layout

| Path | Contents |
| --- | --- |
| `gizlet.toml` | Gizlet Store metadata: id, version, description, controls, about, cover |
| `patches/gizlet-port.patch` | The source changes against upstream wiliwili v1.6.0 (`88e5876`) |
| `launch/launch.c` | Source of `bin/launch`, the KMSDRM/ALSA launcher |
| `tools/pack_gzl.py` | Builds the `.gzl` from a staged app tree (Python 3.11+) |
| `assets/keymap_xbox_swap_ab.ttf` | Xbox keymap font from upstream `keymap_xbox.ttf` with only the cmap glyphs for A/B (`E0E0`/`E0E1`) swapped; used for hints when `GIZLET_SWAP_AB=1`. X/Y are untouched. |
| `store/` | Cover source + cover.png, about pages, screenshots |
| `ci/` | GitHub Actions / arm64 build pipeline: deps, wiliwili, stage, pack |
| `.github/workflows/build-gizlet.yml` | `ubuntu-24.04-arm` CI: builds the `.gzl` artifact; on push to `main` also uploads it as the next dev build via `hosted-build.yml` |
| `dist/` | Built `.gzl` (ignored by Git) |
| `BUILDING.md` | Build host, dependency versions, build flags, packaging and verification |

The full wiliwili source is **not** vendored here. `ci/build-wiliwili.sh`
clones upstream wiliwili at the pinned commit `88e5876` (yoga, v1.6.0), applies
`patches/gizlet-port.patch` and copies `assets/keymap_xbox_swap_ab.ttf` into
`resources/font/`; the SDL/GLFW submodules are left out because the system
libSDL2 is used. Build entry point: `ci/build.sh`
(GitHub Actions uses the same script). Upstream repo:
<https://github.com/xfangfang/wiliwili>.

## Key facts

- Gizlet id is `io.github.gizlet-ports.wiliwili`; it must never change after
  publishing. Version is 0.1.5. Store route: **hosted gizlet** (no GitHub CI).
- Build defines `GIZLET_PORT`: 960×544 logical UI, 720P default/max quality,
  fullscreen on, software decode (`player_low_quality=1`, `player_hwdec=0`),
  upstream defaults `app_swap_abxy=0` and keymap `"xbox"` (options:
  Xbox/PlayStation/keyboard). The old `"switch"` keymap option, its font and the
  i18n overlay are gone.
- **Button mapping is owned by Gizlet OS.** `gizlet-inputd` exposes a virtual
  Xbox 360 pad and the launcher exports `GIZLET_SWAP_AB=0|1` (`1` when the
  system swapped A/B, so confirm is the physical B button).
  - Gizlet OS 0.36 and earlier also export `SDL_GAMECONTROLLERCONFIG` with the
    mapping already applied. Leave that env untouched; wiliwili must NOT swap
    A/B or X/Y itself (`app_swap_abxy` stays 0).
  - Gizlet OS 0.37 (commit 8785357) removed the SDL mapping env and switched
    the vpad to standard xpad wire codes (b0=south, b1=east, b2=west, b3=north).
    `launch/launch.c` then synthesizes `SDL_GAMECONTROLLERCONFIG` from
    `GIZLET_SWAP_AB`: `0` → `a:b1,b:b0,x:b3,y:b2`, `1` →
    `a:b0,b:b1,x:b3,y:b2` (CRC and zero-CRC vpad GUIDs, full mapping tail).
    It checks `SDL_GAMECONTROLLERCONFIG` first, so an existing OS mapping is
    never overwritten.
  - `config_helper.cpp` reads `GIZLET_SWAP_AB` for hint fonts: with `1` the
    font is `keymap_xbox_swap_ab.ttf` (A/B labels swapped only; X/Y unchanged),
    with `0` it is `keymap_xbox.ttf`.
  When `GIZLET_SWAP_AB` is present, a saved `app_swap_abxy=true` is forced to
  false, a saved `keymap="switch"` migrates to `"xbox"`, and the "键位交换"
  toggle is hidden in settings. Per-controller `swap_ab` in inputd is applied
  before the virtual pad and cannot be seen by apps, so hints follow only the
  global `GIZLET_SWAP_AB`.
- **Playback holds gizlet-power's `awake` lease.** `MPVCore::disableDimming(bool)`
  is called with `video_playing` (mpv `core-idle` inverted) and on exit.
  Under `GIZLET_PORT` it calls `gizlet_power::setAwake()` from the added
  `wiliwili/source/utils/gizlet_power.cpp`: it connects to
  `$GIZLET_POWER_SOCKET` (default `/run/gizlet/power.sock`), sends `awake\n`
  and keeps the socket open. `setAwake(false)` sends `release\n` and closes;
  process exit closes the socket and gizlet-power drops the lease by itself.
  Missing socket is a silent no-op. `awake` prevents idle dimming/sleep and
  keeps the screen on, while the power key still sleeps. Do not send
  `screen off`: background/locked-screen listening is not supported.
- App entry is `bin/launch`: it sets `LD_LIBRARY_PATH=$GIZLET_APP_DIR/lib`,
  `SDL_VIDEODRIVER=kmsdrm`, `SDL_AUDIODRIVER=alsa`, supplies the SDL vpad
  mapping on Gizlet OS 0.37+ (see above), then execs
  `$GIZLET_RUNTIME_1/bin/gizlet-run $GIZLET_APP_DIR/bin/wiliwili`.
- Only 20 non-Runtime-1 libs are bundled in `lib/`; never bundle libc, libstdc++,
  SDL2, Mesa, ALSA or PipeWire (Runtime 1 provides them).
- The 640×480 panel has Nintendo-style BA YX labels (A right, B bottom). Do not
  reintroduce an unconditional wiliwili-side swap: it double-swaps with the
  system SDL mapping (the 0.1.2 bug).
- GitHub repository: <https://github.com/Yuuki-Rin/wiliwili-gizlet> (standalone,
  public, default branch `main`), bound to the hosted gizlet. Pushing to `main`
  runs the `build-gizlet` workflow: `build` -> `upload` (OIDC via
  `gizlet/.github/.github/workflows/hosted-build.yml@latest`) and the `.gzl`
  becomes the next dev build `v0.1.5-dev.N`; N is the gizlet's global build
  number and does not reset when the version changes. PRs / `workflow_dispatch`
  build only.
  `stable` is NOT switched automatically: use `gizlet-publish.py stable --build N`
  or the publish console. Manual `gizlet-publish.py upload` remains possible.
- Publishing is done with the official `gizlet-publish.py` (skill) using a
  hosted `gizlet.io/yuuki-rin/wiliwili` (owner handle `Yuuki-Rin`; the key is
  lower case). Do not upload without the owner's confirmation.
- Store screenshots must be real 4:3 captures at 1024×768 (not upscaled
  640×480 photos); cover is `store/cover.png` 1920×1080.

## Verification

Run the official `gizlet-dev` checker from the skill:

```
python <skill>/skills/gizlet-dev/scripts/check-project.py .
```

Fix its errors before upload. `.gzl` structure: manifest schema 3, app, entry
`bin/launch`, CHECKSUMS includes manifest.json + every file. Package is not a
git-tracked artifact; keep `dist/` ignored.
