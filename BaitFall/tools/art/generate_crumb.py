#!/usr/bin/env python3
"""Draw BAITFALL's collectible "crumb" (assets/sprites/original/crumb.png).

A 24x24 flat biscuit: cream disc, deep-red rim and three red chips. The pack's
coin sprite is a single flat gold blob that disappears against the amber room,
so the collectible gets its own sprite in the shared red-on-gold palette.
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "sprites" / "original" / "crumb.png"

S = 4  # supersample factor, then nearest-downsample for chunky pixels
W = 24

RED = (109, 18, 0, 255)
RED_HOT = (165, 42, 0, 255)
CREAM = (255, 234, 182, 255)
GOLD = (255, 224, 138, 255)


def main() -> None:
    pad = 4
    size = (W + pad * 2) * S
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def cx(v: float) -> float:
        return (pad + v) * S

    # rim + body
    d.ellipse([cx(1), cx(1), cx(23), cx(23)], fill=RED)
    d.ellipse([cx(2.4), cx(2.4), cx(21.6), cx(21.6)], fill=CREAM)
    # lit top-left crescent
    d.ellipse([cx(4.6), cx(4.2), cx(14.5), cx(10.5)], fill=GOLD)
    # chips
    for x, y, r in [(8.0, 9.5, 1.9), (15.2, 12.6, 2.1), (9.4, 16.2, 1.8)]:
        d.ellipse([cx(x - r), cx(y - r), cx(x + r), cx(y + r)], fill=RED_HOT)

    img = img.resize((W, W), Image.Resampling.NEAREST)
    img = img.crop((pad, pad, pad + W, pad + W))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print("wrote", OUT.relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()
