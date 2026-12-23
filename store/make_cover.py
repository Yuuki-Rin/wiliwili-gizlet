#!/usr/bin/env python3
"""Build the 1920x1080 Gizlet Store cover from the wiliwili logo and text.

    python store/make_cover.py

Uses store/logo-source.png (the upstream wiliwili SVG icon rendered at 1024 px)
and fonts available on this Windows machine. Output: store/cover.png.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
W, H = 1920, 1080


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(Path("C:/Windows/Fonts") / name), size)


def rounded_mask(size: int, radius: int) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size - 1, size - 1), radius, fill=255)
    return mask


def main() -> None:
    # Dark indigo -> plum diagonal gradient.
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    t = np.clip(xx / W * 0.65 + yy / H * 0.35, 0, 1)[..., None]
    c1 = np.array([18, 15, 33], dtype=np.float32)
    c2 = np.array([39, 19, 46], dtype=np.float32)
    arr = (c1 * (1 - t) + c2 * t).astype(np.uint8)
    base = Image.fromarray(arr, "RGB").convert("RGBA")

    # Soft coloured glows.
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(glow)
    d.ellipse((980, -80, 2040, 980), fill=(255, 61, 127, 120))
    d.ellipse((-260, 620, 760, 1500), fill=(104, 82, 255, 70))
    glow = glow.filter(ImageFilter.GaussianBlur(190))
    base = Image.alpha_composite(base, glow)

    # Fine dot grid on the left for texture.
    dots = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dots)
    for gy in range(40, H, 48):
        for gx in range(40, 1000, 48):
            dd.ellipse((gx, gy, gx + 3, gy + 3), fill=(255, 255, 255, 14))
    base = Image.alpha_composite(base, dots)

    # Logo tile (upstream icon art) with rounded corners and a drop shadow.
    size = 610
    x0, y0 = 1140, 235
    logo = Image.open(HERE / "logo-source.png").convert("RGBA").resize((size, size), Image.LANCZOS)
    mask = rounded_mask(size, 110)
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    shadow.paste(Image.new("RGBA", (size, size), (0, 0, 0, 150)), (x0, y0 + 26), mask)
    shadow = shadow.filter(ImageFilter.GaussianBlur(36))
    base = Image.alpha_composite(base, shadow)
    base.paste(logo, (x0, y0), mask)
    # Thin warm outline around the tile.
    outline = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(outline).rounded_rectangle(
        (x0 - 3, y0 - 3, x0 + size + 2, y0 + size + 2), 113,
        outline=(255, 188, 214, 130), width=4,
    )
    base = Image.alpha_composite(base, outline)

    draw = ImageDraw.Draw(base)
    # Accent bar + big wordmark.
    draw.rounded_rectangle((132, 190, 330, 203), 6, fill=(255, 93, 150, 255))
    draw.text((112, 215), "wiliwili", font=font("seguibl.ttf", 232), fill=(255, 255, 255, 255))

    # Chinese subtitle.
    cn = font("msyhbd.ttc", 82)
    draw.text((132, 522), "哔哩哔哩客户端", font=cn, fill=(255, 255, 255, 255))
    draw.text((132, 628), "Gizlet 掌机移植版", font=cn, fill=(255, 186, 211, 255))

    # Device tag chip (draw translucency on its own layer so it really blends).
    chip_font = font("msyhbd.ttc", 38)
    chip_text = "Allwinner H700 · RG35XX Pro · 640×480"
    tw = draw.textlength(chip_text, font=chip_font)
    chip = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cd = ImageDraw.Draw(chip)
    cd.rounded_rectangle((132, 768, 132 + tw + 70, 846), 39, fill=(255, 255, 255, 26),
                         outline=(255, 255, 255, 55), width=2)
    cd.text((167, 787), chip_text, font=chip_font, fill=(255, 240, 246, 255))
    base = Image.alpha_composite(base, chip)

    # Attribution (original project / license).
    attr = font("msyh.ttc", 37)
    draw = ImageDraw.Draw(base)
    draw.text((134, 950), "开源移植 · 原作者 xfangfang · github.com/xfangfang/wiliwili · GPL-3.0",
              font=attr, fill=(196, 190, 214, 255))

    # Floating danmaku-style chips.
    dm_font = font("msyhbd.ttc", 36)
    bubbles = [
        ("前方高能", 916, 92, (255, 255, 255, 235), (255, 255, 255, 34)),
        ("好耶！", 1672, 112, (255, 255, 255, 235), (255, 255, 255, 34)),
        ("下次一定", 884, 902, (255, 255, 255, 235), (255, 255, 255, 30)),
        ("666", 1734, 900, (255, 247, 200, 240), (255, 255, 255, 30)),
    ]
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    for text, bx, by, fg, bg in bubbles:
        w = ld.textlength(text, font=dm_font)
        ld.rounded_rectangle((bx - 22, by - 8, bx + w + 22, by + 54), 31, fill=bg)
        ld.text((bx, by), text, font=dm_font, fill=fg)
    base = Image.alpha_composite(base, layer)

    out = HERE / "cover.png"
    base.convert("RGB").save(out, optimize=True)
    print(out, base.size, out.stat().st_size)


if __name__ == "__main__":
    main()
