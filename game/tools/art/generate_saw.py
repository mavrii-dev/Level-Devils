#!/usr/bin/env python3
"""Draw BAITFALL's patrolling saw blade (assets/sprites/original/saw.png).

The pack's sew.png is a round disc with small rounded nubs: at 70 px it read as a
pizza next to the 46 px hero. This replaces it with a proper circular saw blade at
56 px -- slightly wider than the hero, matching the 24 px kill radius inside it.

The blade is laid out on a 28 px grid and then doubled, so the silhouette stays
chunky and readable at the game's 640x360 resolution instead of melting into a disc.
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "sprites" / "original" / "saw.png"

BASE = 28      # design grid
SCALE = 2      # -> 56 px sprite
S = 8          # supersample inside the design grid

RED = (109, 18, 0, 255)
RED_LIT = (143, 36, 5, 255)
RED_HOT = (165, 42, 0, 255)
RED_DEEP = (61, 8, 0, 255)
CREAM = (255, 234, 182, 255)

TEETH = 8
R_TIP = 13.0
R_ROOT = 8.6
R_BODY = 8.2
R_BEVEL = 6.2
R_HUB = 2.6


def main() -> None:
    w = BASE * S
    img = Image.new("RGBA", (w, w), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = w / 2.0

    def polar(r: float, a: float) -> tuple[float, float]:
        return (c + math.cos(a) * r * S, c + math.sin(a) * r * S)

    # --- teeth: 8 raked triangles on a shared root ring -----------------------
    ring: list[tuple[float, float]] = []
    step = math.tau / TEETH
    for i in range(TEETH):
        a0 = -math.pi / 2.0 + i * step
        # root -> leading edge -> tip -> trailing edge -> root
        ring.append(polar(R_ROOT, a0 - step * 0.42))
        ring.append(polar(R_ROOT, a0 - step * 0.30))
        ring.append(polar(R_TIP, a0 + step * 0.10))
        ring.append(polar(R_ROOT, a0 + step * 0.26))
        ring.append(polar(R_ROOT, a0 + step * 0.42))
    d.polygon(ring, fill=RED_LIT)

    def disc(r: float, fill) -> None:
        d.ellipse([c - r * S, c - r * S, c + r * S, c + r * S], fill=fill)

    # --- blade body ----------------------------------------------------------
    disc(R_BODY, RED)
    disc(R_BEVEL, RED_HOT)
    disc(R_HUB + 0.9, RED_DEEP)
    disc(R_HUB, CREAM)
    disc(1.1, RED_DEEP)

    # --- downsample: design grid first, then integer upscale ------------------
    img = img.resize((BASE, BASE), Image.NEAREST)
    img = img.resize((BASE * SCALE, BASE * SCALE), Image.NEAREST)

    # alpha clamp keeps the sprite a flat 0/255 cut-out
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a > 127 else (0, 0, 0, 0)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print("wrote", OUT.relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()
