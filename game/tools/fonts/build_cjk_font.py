#!/usr/bin/env python3
"""Build BAITFALL's CJK font subset (assets/fonts/FusionPixel12-zh_hans.ttf).

The full Fusion Pixel 12px face is 7 MB for ~20k glyphs; the game only ever draws
the ~200 characters in its Chinese translation table, so this clips the font down
to exactly those plus printable ASCII. Re-run it after adding Chinese text.

Requires the upstream release (one download, not vendored):
  https://github.com/TakWolf/fusion-pixel-font/releases
  fusion-pixel-font-12px-proportional-ttf-v<version>.zip  ->  fusion-pixel-12px-proportional-zh_hans.ttf

Usage:
  python3 tools/fonts/build_cjk_font.py --source /path/to/fusion-pixel-12px-proportional-zh_hans.ttf

Fusion Pixel Font is licensed under the SIL Open Font License 1.1; the licence
ships next to the subset as OFL-FusionPixel.txt.
"""
from __future__ import annotations

import argparse
import re
from pathlib import Path

from fontTools import subset

ROOT = Path(__file__).resolve().parents[2]
LOCALE = ROOT / "scripts" / "autoload" / "locale.gd"
OUT = ROOT / "assets" / "fonts" / "FusionPixel12-zh_hans.ttf"

# always keep the ASCII range so mixed strings ("V1.0  //  房间") stay renderable
BASE = "".join(chr(c) for c in range(0x20, 0x7F))
EXTRA = "　！？。，、：；（）《》「」…—“”‘’·×%‰"


def chinese_charset() -> str:
    src = LOCALE.read_text(encoding="utf-8")
    block = src[src.index("const ZH := {"): src.index("\n}\n", src.index("const ZH := {"))]
    chars: set[str] = set()
    for text in re.findall(r'"((?:[^"\\]|\\.)*)"', block):
        for ch in text:
            if ord(ch) > 0x7E:
                chars.add(ch)
    if not chars:
        raise SystemExit("no non-ASCII characters found in the translation table")
    return "".join(sorted(chars))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", required=True, help="full fusion-pixel-*-zh_hans.ttf")
    args = ap.parse_args()

    source = Path(args.source).expanduser()
    if not source.is_file():
        raise SystemExit(f"source font not found: {source}")

    text = BASE + EXTRA + chinese_charset()
    options = subset.Options()
    options.name_IDs = ["*"]
    options.name_legacy = True
    options.name_languages = ["*"]
    options.notdef_outline = True
    options.recalc_bounds = True
    options.drop_tables += ["FFTM"]

    font = subset.load_font(str(source), options)
    subsetter = subset.Subsetter(options=options)
    subsetter.populate(text=text)
    subsetter.subset(font)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    subset.save_font(font, str(OUT), options)

    print(f"glyph source : {len(set(text))} unique characters")
    print(f"wrote        : {OUT.relative_to(ROOT)}  ({OUT.stat().st_size / 1024:.0f} KiB)")


if __name__ == "__main__":
    main()
