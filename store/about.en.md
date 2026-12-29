# wiliwili for Gizlet OS

**About this open-source port**

wiliwili was created by **xfangfang**: <https://github.com/xfangfang/wiliwili> (GPL-3.0).

This is an unofficial, community-made port for **Gizlet OS handhelds
(Allwinner H700 / RG35XX Pro, 640×480)**. It is not affiliated with the
original author or with Bilibili. The port patch, build notes and installation
instructions are shipped with the project (`patches/gizlet-port.patch`,
`BUILDING.md`, `README.md`).

## What it does

- **QR-code login** with the Bilibili phone app (no keyboard needed)
- Browse recommendations, trending, following feed, anime, movies and live pages
- Play **720P / 480P** videos with wiliwili's danmaku, comments, favourites
  and history features (anything that needs text input is unavailable on this handheld)
- Defaults tuned for a 640×480 screen: 544p logical UI scale, fullscreen
- **Button mapping follows Gizlet OS**: works with both Gizlet OS 0.36 and the
  standard Xbox input layout introduced in 0.37. The on-screen hints name the
  physical buttons — A confirms / B goes back normally, and B confirms / A goes
  back when the system "Swap A/B" option is on; X/Y match the handheld's labels
- **Stays awake while playing**: playback holds Gizlet OS's `awake` power
  lease, so the device does not dim or idle-sleep; pausing, stopping or
  leaving the app releases it (the power key still sleeps the device)

## Controls

| Button | Action |
| --- | --- |
| D-pad | Move focus / navigate lists |
| A | Confirm, open, play or pause |
| B | Back to the previous page |
| X | Refresh or switch view; toggle danmaku while playing |
| Y | Switch tabs or show info; toggle the player OSD |
| L / R | Previous / next item; rewind / fast-forward while playing |
| Start | Open the video quality selector while playing |
| Fn / Home (system) | Quit the app back to the Gizlet Launcher |

The table lists the logical controller buttons. With the system "Swap A/B"
option enabled, the physical B button confirms and A goes back, as the hints
at the bottom of the screen show.

## Porting notes and limitations

- **Software decoding only**: 720P H.264 is expected to run on the H700's
  4×Cortex-A53, 480P is safer; 1080P/60 is not tuned for and is not offered by
  default. Lower the quality to 480P in the player settings if playback stutters.
- There is **no on-screen keyboard in this first release**: search, comments,
  sending danmaku or password login cannot be used. After QR login, browsing
  and playback work normally.
- No background audio or locked-screen listening: Fn exit stops playback.
  The `awake` lease covers active playback only.
- Only a Gizlet OS / Linux aarch64 package (Runtime 1) is provided.
- Requires a Gizlet OS with gizlet-inputd and the `GIZLET_SWAP_AB` /
  `SDL_GAMECONTROLLERCONFIG` launch environment (December 2026 input update).
  Hints follow the global A/B setting. A per-controller "Swap A/B (This Pad)"
  override is applied by inputd to the input itself; apps cannot see that
  per-controller override, so the hints do not change for it.

## Licenses

- Upstream wiliwili: **GPL-3.0**. The port patch is offered under the same license.
- Corresponding source: upstream wiliwili v1.6.0 (commit `88e5876`) plus
  `patches/gizlet-port.patch`; tools and dependency versions are listed in
  `BUILDING.md`.
- Bundled third-party libraries: FFmpeg (LGPL), libmpv / mpv (GPL build),
  libplacebo (LGPL), libass, libfontconfig, libharfbuzz, libfribidi, libcurl,
  libssh, libldap, librtmp and others; each remains under its upstream license.
- Icon and cover: wiliwili's SVG icon (`resources/svg/cn.xfangfang.wiliwili.svg`,
  GPL-3.0), composed into a 1920×1080 cover by `store/make_cover.py`.
- The Xbox keymap font comes from wiliwili's `resources/font/keymap_xbox.ttf`
  (Xbox/PS gamepad font modified from Dean Tersigni's freeware Controller Font).
  `keymap_xbox_swap_ab.ttf` is derived from that font by swapping only the A/B
  glyph mappings; X/Y are unchanged.
- This app bundles no video, music or live content; all content is provided
  over the network by Bilibili.
