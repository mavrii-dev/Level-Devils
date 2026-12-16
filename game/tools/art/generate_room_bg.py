#!/usr/bin/env python3
"""Generate the room light-bleed overlay (assets/backgrounds/bg_room.png).

Level Devil's rooms are a single warm amber field with no scenery at all.
BAITFALL keeps that flatness: the backdrop draws a solid amber colour and lays
this black alpha vignette on top so the edges of the frame settle instead of
glowing. Only alpha is used, so one texture tints every room colour.
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "backgrounds" / "bg_room.png"

W, H = 640, 360


def main() -> None:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    cx, cy = (W - 1) / 2.0, (H - 1) / 2.0
    for y in range(H):
        for x in range(W):
            dx, dy = (x - cx) / cx, (y - cy) / cy
            d = min((dx * dx * 0.5 + dy * dy) ** 0.5, 1.0)
            a = int(2 + 18 * d * d)
            if y > H - 12:
                a = min(255, a + int((y - (H - 12)) * 2.5))
            px[x, y] = (0, 0, 0, a)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print("wrote", OUT.relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()
