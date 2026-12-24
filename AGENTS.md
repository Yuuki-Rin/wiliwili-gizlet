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
| `assets/keymap_switch.ttf` | Switch `keymap_switch.ttf` (from keymap_xbox.ttf, cmap glyphs A/B and X/Y swapped) |
| `overlay/resources/i18n/` | The wiliwili i18n JSONs with `setting/app/others/keymap/switch = "Switch"` |
| `store/` | Cover source + cover.png, about pages, screenshots |
| `ci/` | GitHub Actions / arm64 build pipeline: deps, wiliwili, stage, pack |
| `.github/workflows/build-gizlet.yml` | `ubuntu-24.04-arm` CI: builds the `.gzl` artifact; on push to `main` also uploads it as the next dev build via `hosted-build.yml` |
| `dist/` | Built `.gzl` (ignored by Git) |
| `BUILDING.md` | Build host, dependency versions, build flags, packaging and verification |

The full wiliwili source is **not** vendored here. `ci/build-wiliwili.sh`
clones upstream wiliwili at the pinned commit `88e5876` (yoga, v1.6.0), applies
`patches/gizlet-port.patch`, copies `assets/keymap_switch.ttf` into
`resources/font/` and overlays the i18n JSONs; the SDL/GLFW submodules are left
out because the system libSDL2 is used. Build entry point: `ci/build.sh`
(GitHub Actions uses the same script). Upstream repo:
<https://github.com/xfangfang/wiliwili>.

## Key facts

- Gizlet id is `io.github.gizlet-ports.wiliwili`; it must never change after
  publishing. Version is 0.1.2. Store route: **hosted gizlet** (no GitHub CI).
- Build defines `GIZLET_PORT`: 960×544 logical UI, 720P default/max quality,
  fullscreen on, software decode (`player_low_quality=1`, `player_hwdec=0`),
  `app_swap_abxy=1`, default keymap icon `"switch"` (keymap option list has
  Xbox/PlayStation/keyboard/Switch; the new font is `keymap_switch.ttf`).
- App entry is `bin/launch`: it sets `LD_LIBRARY_PATH=$GIZLET_APP_DIR/lib`,
  `SDL_VIDEODRIVER=kmsdrm`, `SDL_AUDIODRIVER=alsa`, then execs
  `$GIZLET_RUNTIME_1/bin/gizlet-run $GIZLET_APP_DIR/bin/wiliwili`.
- Only 20 non-Runtime-1 libs are bundled in `lib/`; never bundle libc, libstdc++,
  SDL2, Mesa, ALSA or PipeWire (Runtime 1 provides them).
- The 640×480 panel has Nintendo-style BA YX labels (A right, B bottom);
  SDL positional A is the south button, so the port swaps A/B and X/Y.
- GitHub repository: <https://github.com/Yuuki-Rin/wiliwili-gizlet> (standalone,
  public, default branch `main`), bound to the hosted gizlet. Pushing to `main`
  runs the `build-gizlet` workflow: `build` -> `upload` (OIDC via
  `gizlet/.github/.github/workflows/hosted-build.yml@latest`) and the `.gzl`
  becomes the next dev build `v0.1.2-dev.N`. PRs / `workflow_dispatch` build only.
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
