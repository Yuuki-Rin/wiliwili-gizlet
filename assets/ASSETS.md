# Third-party assets

| Asset | Source | License / attribution |
| --- | --- | --- |
| `icon.png`, `store/logo-source.png`, `store/cover.png` | `resources/svg/cn.xfangfang.wiliwili.svg` from upstream wiliwili v1.6.0, rendered with resvg; cover composed by `store/make_cover.py` | GPL-3.0 (wiliwili; author xfangfang) |
| `assets/keymap_switch.ttf` | Derived from upstream `resources/font/keymap_xbox.ttf`; cmap glyphs A↔B, X↔Y swapped | Upstream: Xbox/PS gamepad font modified from Dean Tersigni's Controller Font (freeware, see wiliwili `resources/font/FREEWARE.txt`); derivative distributed under GPL-3.0 with this port |
| `overlay/resources/i18n/*/wiliwili.json` | wiliwili v1.6.0 i18n files with `setting/app/others/keymap/switch = "Switch"` added | GPL-3.0 (wiliwili) |
| `store/screenshots/*.png` | Real captures of this port running at 1024×768 (build machine Xvfb, software GL) | GPL-3.0 (wiliwili UI) |
| Cover/screenshot fonts | Windows Segoe UI Black / Microsoft YaHei (baked into the cover image only; not distributed) | System fonts used for rendering; no font files included |

The wiliwili `LICENSE` file (GPL-3.0) is at the repository root. Upstream
source: <https://github.com/xfangfang/wiliwili> (tag/commit used: `88e5876`).
