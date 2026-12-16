#!/usr/bin/env python3
"""Draw a dark saw-tooth overlay for the pack's plain orange saw disc.

`sew.png` is a smooth orange disc with a small square hole. At game scale a solid disc
spins invisibly, so BAITFALL lays this transparent overlay on top: eight ink notches
cut into the rim plus a dark hub and a cream rivet. It rotates with the blade.

Input:  assets/sprites/levil_devil/sew.png (70x70, Levil Devil Assets)
Output: assets/sprites/original/saw_overlay.png
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
DST = ROOT / "assets" / "sprites" / "original" / "saw_overlay.png"

INK = (61, 8, 0, 255)
CREAM = (255, 234, 182, 255)
TEAL = (255, 172, 50, 255)

SIZE = 70
CENTER = SIZE / 2.0


def main() -> None:
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Eight thin radial slots cut into the rim; keeps the round blade silhouette
    # but makes the spin readable.
    slots = 8
    for i in range(slots):
        a = i * (math.tau / slots)
        inner, outer, half = 25.0, 36.0, 1.6
        pts = [
            (CENTER + math.cos(a) * inner - math.sin(a) * half, CENTER + math.sin(a) * inner + math.cos(a) * half),
            (CENTER + math.cos(a) * inner + math.sin(a) * half, CENTER + math.sin(a) * inner - math.cos(a) * half),
            (CENTER + math.cos(a) * outer + math.sin(a) * half, CENTER + math.sin(a) * outer - math.cos(a) * half),
            (CENTER + math.cos(a) * outer - math.sin(a) * half, CENTER + math.sin(a) * outer + math.cos(a) * half),
        ]
        d.polygon(pts, fill=INK)

    # Hub + rivet.
    d.ellipse([CENTER - 9, CENTER - 9, CENTER + 9, CENTER + 9], fill=INK)
    d.ellipse([CENTER - 6, CENTER - 6, CENTER + 6, CENTER + 6], fill=TEAL)
    d.ellipse([CENTER - 2.5, CENTER - 2.5, CENTER + 2.5, CENTER + 2.5], fill=CREAM)

    img.save(DST)
    print(f"wrote {DST.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
