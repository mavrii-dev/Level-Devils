#!/usr/bin/env python3
"""Recolor the Levil Devil pack sprites for BAITFALL's amber room palette.

The pack ships a single flat burnt orange (#b0500f) plus a teal door interior
(#709ca5). Those two tones are re-mapped here:

  orange  -> deep red      hazards read against the amber room
  orange  -> pale gold     coins read as pickups
  teal    -> pale peach    the exit door becomes a lit doorway
  orange  -> cream         door frame

Every other pixel (including the black hero silhouette) is copied unchanged.

Some pack sprites are also resized so their on-screen size sits in proportion to
the 46 px hero (spikes and the door were both drawn at "wall" scale and towered
over him). Resizing is nearest-neighbour with an alpha clamp, so the palette
stays exactly four flat colours and nothing turns muddy.
Source art: Levil Devil Assets by Eyoel Issayas (see CREDITS.md).
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets" / "sprites" / "levil_devil"
DST = ROOT / "assets" / "sprites" / "on_amber"

PACK_ORANGE = (176, 80, 15, 255)   # #b0500f
PACK_TEAL = (112, 156, 165, 255)   # #709ca5

RED = (109, 18, 0, 255)            # #6d1200
RED_HOT = (143, 36, 5, 255)        # #8f2405
PEACH = (255, 234, 182, 255)       # #ffeab6
GOLD = (255, 224, 138, 255)        # #ffe08a

# sprite -> target texture size, applied after the recolour
RESIZE = {
    "door.png": (72, 64),
}

PLAN = {
    "obstacle.png": {PACK_ORANGE: RED},
    "sew.png": {PACK_ORANGE: RED_HOT},
    "spring.png": {PACK_ORANGE: RED},
    "coin.png": {PACK_ORANGE: GOLD},
    "arsenal.png": {PACK_ORANGE: RED},
    "door.png": {PACK_TEAL: PEACH, PACK_ORANGE: RED},
}


def main() -> None:
    DST.mkdir(parents=True, exist_ok=True)
    for name, mapping in PLAN.items():
        img = Image.open(SRC / name).convert("RGBA")
        px = img.load()
        changed = 0
        for y in range(img.height):
            for x in range(img.width):
                c = px[x, y]
                if c in mapping:
                    px[x, y] = mapping[c]
                    changed += 1
                elif c[3] == 0:
                    px[x, y] = (0, 0, 0, 0)
        if name in RESIZE:
            img = _resize_flat(img, RESIZE[name])
        img.save(DST / name)
        print(f"{name}: {changed} px remapped -> {DST.relative_to(ROOT) / name} ({img.width}x{img.height})")


def _resize_flat(img: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Nearest resize that keeps the palette flat: partial alpha snaps to 0 or 255."""
    out = img.resize(size, Image.NEAREST)
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a > 127 else (0, 0, 0, 0)
    return out


if __name__ == "__main__":
    main()
