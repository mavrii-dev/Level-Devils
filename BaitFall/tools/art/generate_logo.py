#!/usr/bin/env python3
"""Generate the original BAITFALL wordmark logo (assets/sprites/original/logo.png).

Original artwork built from the OFL-licensed Silkscreen font plus hand-placed
pixel details (bitten-out tile notch + crack in the A of FALL, falling crumbs).
Run from anywhere: python3 game/tools/art/generate_logo.py
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
FONT = ROOT / "assets" / "fonts" / "Silkscreen-Bold.ttf"
OUT = ROOT / "assets" / "sprites" / "original" / "logo.png"

INK = (61, 8, 0, 255)
INK_SOFT = (38, 5, 0, 255)
CREAM = (255, 234, 182, 255)
CREAM_SHADE = (226, 182, 110, 255)
ORANGE = (255, 172, 50, 255)
ORANGE_SHADE = (216, 128, 18, 255)

SCALE = 2  # integer upscale keeps every pixel crisp


def dilate_mask(mask: Image.Image, px: int) -> Image.Image:
    """Square dilation of an alpha mask."""
    a = np.array(mask) > 0
    out = np.zeros_like(a)
    h, w = a.shape
    for dx in range(-px, px + 1):
        for dy in range(-px, px + 1):
            xs = slice(max(dx, 0), min(w + dx, w))
            ys = slice(max(dy, 0), min(h + dy, h))
            xd = slice(max(-dx, 0), min(w - dx, w))
            yd = slice(max(-dy, 0), min(h - dy, h))
            out[ys, xs] |= a[yd, xd]
    return Image.fromarray(out.astype("uint8") * 255)


def main() -> None:
    font = ImageFont.truetype(str(FONT), 40)
    dummy = Image.new("RGBA", (10, 10))
    d = ImageDraw.Draw(dummy)
    wa = int(d.textlength("BAIT", font=font))
    wb = int(d.textlength("FALL", font=font))
    gap, pad, top = 14, 10, 8
    w = wa + gap + wb + pad * 2
    h = 64
    cw, ch = w + 6, h + 8

    def text_mask(txt: str, x: int) -> np.ndarray:
        m = Image.new("L", (w, h), 0)
        ImageDraw.Draw(m).text((x, top), txt, font=font, fill=255)
        return np.array(m) > 0

    ma = text_mask("BAIT", pad)
    mb = text_mask("FALL", pad + wa + gap)

    # --- hand-placed damage on the A of FALL ---------------------------------
    ax = pad + wa + gap + int(d.textlength("F", font=font))
    aw = int(d.textlength("A", font=font))
    cx = ax + aw // 2
    cols = np.where(mb[:, cx - 8: cx + 8].any(axis=1))[0]
    top_y = int(cols.min())
    # bite a missing-tile chunk out of the apex
    mb[top_y: top_y + 5, cx - 4: cx + 3] = False
    mb[top_y + 5, cx - 5: cx + 4] = False
    # crack snaking down into the glyph
    crack = [(cx - 1, top_y + 6), (cx - 2, top_y + 8), (cx - 1, top_y + 10),
             (cx + 1, top_y + 12), (cx - 1, top_y + 14), (cx - 2, top_y + 16)]
    for (px_, py_) in crack:
        mb[py_, px_] = False
        mb[py_, px_ + 1] = False

    full = ma | mb
    full_img = Image.fromarray(full.astype("uint8") * 255)

    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))

    def paste_mask(layer_color, mask_img, offset=(0, 0)):
        layer = Image.new("RGBA", (cw, ch), layer_color)
        m = Image.new("L", (cw, ch), 0)
        m.paste(mask_img, offset)
        canvas.alpha_composite(Image.composite(layer, Image.new("RGBA", (cw, ch), (0, 0, 0, 0)), m))

    # 1) chunky ink drop shadow
    paste_mask(INK_SOFT, dilate_mask(full_img, 1), (3, 4))
    # 2) ink outline around letters & into the cracks
    paste_mask(INK, dilate_mask(full_img, 2), (0, 0))

    # 3) colored fill with a darker bottom band (pixel-style lighting)
    def fill(mask_bool: np.ndarray, color, shade, band: int = 5) -> None:
        shaded = np.zeros_like(mask_bool)
        for x in range(mask_bool.shape[1]):
            col = mask_bool[:, x]
            if col.any():
                ys = np.where(col)[0]
                shaded[max(int(ys.max()) - band + 1, 0): int(ys.max()) + 1, x] = True
        m = Image.new("L", (cw, ch), 0)
        m.paste(Image.fromarray(mask_bool.astype("uint8") * 255), (0, 0))
        layer = Image.new("RGBA", (cw, ch), color)
        shade_layer = Image.new("RGBA", (cw, ch), shade)
        sm = Image.new("L", (cw, ch), 0)
        sm.paste(Image.fromarray((shaded & mask_bool).astype("uint8") * 255), (0, 0))
        out = Image.composite(shade_layer, layer, sm)
        canvas.alpha_composite(Image.composite(out, Image.new("RGBA", (cw, ch), (0, 0, 0, 0)), m))

    fill(ma, CREAM, CREAM_SHADE)
    fill(mb, ORANGE, ORANGE_SHADE)

    # 4) three little falling crumbs between the words
    px = ImageDraw.Draw(canvas)
    gx = pad + wa + gap // 2
    base_y = top + 44
    for i, (dx, dy, s) in enumerate([(-3, 0, 2), (1, 5, 2), (-1, 10, 1)]):
        col = ORANGE if i != 2 else ORANGE_SHADE
        px.rectangle([gx + dx, base_y + dy, gx + dx + s - 1, base_y + dy + s - 1], fill=col)

    # upscale with nearest neighbour and trim
    final = canvas.resize((cw * SCALE, ch * SCALE), Image.NEAREST)
    final = final.crop(final.getbbox())
    OUT.parent.mkdir(parents=True, exist_ok=True)
    final.save(OUT)
    print("logo saved:", OUT, final.size)

    prev = Image.new("RGBA", (final.width + 40, final.height + 40), (109, 18, 0, 255))
    prev.alpha_composite(final, (20, 20))
    prev.convert("RGB").save("/tmp/opencode/logo_preview.png")


if __name__ == "__main__":
    main()
