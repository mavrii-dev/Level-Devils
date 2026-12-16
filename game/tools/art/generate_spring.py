#!/usr/bin/env python3
"""Draw BAITFALL's launch pad (assets/sprites/original/spring.png).

Two 44x28 frames side by side (88x28) so the scene keeps `hframes = 2`:
  frame 0 = relaxed pad with three stacked chevrons
  frame 1 = squashed pad, chevrons flattened under the foot
The pack's spring sprite recolours into a red "table" silhouette that reads as a
hazard; this one is gold with red chevrons so the player reads "launch upward".
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "sprites" / "original" / "spring.png"

W, H = 44, 28
RED = (109, 18, 0, 255)
RED_HOT = (165, 42, 0, 255)
GOLD = (248, 199, 78, 255)
GOLD_HI = (255, 220, 134, 255)


def chevron(d: ImageDraw.ImageDraw, top: int, bottom: int, thick: int) -> None:
    """A V opening downward, spanning the pad, drawn as a filled polygon."""
    left, right = 7, 37
    mid = (left + right) // 2
    d.polygon(
        [
            (left, top),
            (mid, bottom),
            (right, top),
            (right, top + thick),
            (mid, bottom + thick),
            (left, top + thick),
        ],
        fill=RED,
    )


def draw_frame(compressed: bool) -> Image.Image:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    base_top = 22
    # foot plate
    d.rectangle([1, base_top, W - 2, H - 1], fill=RED)
    d.rectangle([3, base_top + 2, W - 4, H - 3], fill=GOLD)
    d.rectangle([3, base_top + 2, W - 4, base_top + 3], fill=GOLD_HI)

    if compressed:
        top_y = 12
        # one flattened chevron squeezed between plate and foot
        d.rectangle([5, top_y + 6, W - 6, base_top - 1], fill=RED_HOT)
        d.rectangle([7, top_y + 8, W - 8, top_y + 10], fill=RED)
    else:
        top_y = 0
        chevron(d, 9, 16, 3)
        chevron(d, 15, 21, 2)

    # head plate
    d.rectangle([4, top_y, W - 5, top_y + 6], fill=RED)
    d.rectangle([6, top_y + 2, W - 7, top_y + 5], fill=GOLD)
    d.rectangle([6, top_y + 2, W - 7, top_y + 3], fill=GOLD_HI)
    if not compressed:
        chevron(d, 3, 9, 2)
    return img


def main() -> None:
    sheet = Image.new("RGBA", (W * 2, H), (0, 0, 0, 0))
    sheet.alpha_composite(draw_frame(False), (0, 0))
    sheet.alpha_composite(draw_frame(True), (W, 0))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    print("wrote", OUT.relative_to(ROOT), sheet.size)


if __name__ == "__main__":
    main()
