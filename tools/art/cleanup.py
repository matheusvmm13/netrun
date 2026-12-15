#!/usr/bin/env python3
"""Offline cleanup for generated sprites: black outline becomes soot, alpha is 0 or 255, metadata is dropped.

usage: cleanup.py in.png out.png        (the 2-frame LED blink sheet is built by build_nodes.py)
"""
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import palette as pal  # noqa: E402


def clean(im):
    im = im.convert("RGBA")
    out = Image.new("RGBA", im.size, pal.TRANSPARENT)
    src, dst = im.load(), out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = src[x, y]
            if a < 128:
                continue
            rgb = pal.nearest((r, g, b)) if (r, g, b) not in pal.RGB_SET else (r, g, b)
            if rgb == pal.RGB["black"]:
                rgb = pal.RGB["soot"]
            dst[x, y] = rgb + (255,)
    return out


if __name__ == "__main__":
    clean(Image.open(sys.argv[1])).save(sys.argv[2], optimize=True)
