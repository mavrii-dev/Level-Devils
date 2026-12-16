#!/usr/bin/env python3
"""Draw BAITFALL's own spike strip (assets/sprites/original/spikes.png).

The pack's obstacle.png spikes are only 26 px tall and rounded, so they read as
pebbles. This draws three hard triangles in the room's deep red, sized relative
to the 46 px hero: 28 px tall teeth are waist-high on him, so the strip reads as
a hazard to hop over instead of a wall. 1 px lit facet on the left of each tooth.
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "sprites" / "original" / "spikes.png"

W, H = 90, 28
BASE_H = 3
TIP_H = 25  # teeth reach nearly the top of the frame

RED = (109, 18, 0, 255)
RED_LIT = (165, 42, 0, 255)
RED_DEEP = (61, 8, 0, 255)


def main() -> None:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bottom = H
    base_top = bottom - BASE_H
    d.rectangle([0, base_top, W - 1, bottom - 1], fill=RED_DEEP)

    for i in range(3):
        x0 = i * 30 + 1
        x1 = x0 + 28
        tip = (x0 + 14, bottom - TIP_H)
        d.polygon([(x0, base_top), tip, (x1, base_top)], fill=RED)
        # lit left facet
        d.polygon([(x0, base_top), tip, (x0 + 12, base_top)], fill=RED_LIT)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print("wrote", OUT.relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()
