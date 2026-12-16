"""Publish Godot previews only after checking artwork, solid type and glyph coverage."""
import hashlib
import json
import sys
from functools import lru_cache
from pathlib import Path

from PIL import Image

import palette as pal
from palette_check import EDGE_MANIFEST, PREVIEWS, edge_record


@lru_cache(maxsize=65536)
def valid_edge(rgb, black, white):
    # Identical frames with only font ink changed. The delta is glyph coverage.
    coverage = [w - b for b, w in zip(black, white)]
    if not 0 < sum(coverage) < 3 * 255 or max(coverage) - min(coverage) > 2:
        return False
    # The renderer quantizes the foreground and background contributions to 8 bits.
    return any(all(abs(c - b - a * k / 255) <= 1.5 for c, b, a, k in zip(rgb, black, ink, coverage))
               for ink in pal.RGB_SET)


def verify(color, art, black, white):
    for layer in (color, art, black, white):
        if layer.size != color.size or layer.mode != "RGBA" or layer.getextrema()[3] != (255, 255):
            raise ValueError("expected same-sized opaque RGBA frames")
    colors = art.getcolors(17)
    if not colors or any(pixel[:3] not in pal.RGB_SET for _, pixel in colors):
        raise ValueError("off-palette art with text disabled")
    edges = hashlib.sha256()
    pixels, dark, light = (layer.convert("RGB").load() for layer in (color, black, white))
    for y in range(color.height):
        for x in range(color.width):
            rgb = pixels[x, y]
            if rgb not in pal.RGB_SET:
                if not valid_edge(rgb, dark[x, y], light[x, y]):
                    raise ValueError(f"off-palette {rgb} outside a glyph edge at {x},{y}")
                edges.update(edge_record(x, y, *rgb))
    return edges.hexdigest()


def publish(folder):
    manifest = json.loads(EDGE_MANIFEST.read_text()) if EDGE_MANIFEST.exists() else {}
    frames = sorted(folder.glob("*.color.png"))
    if not frames:
        raise ValueError("no frames rendered")
    for frame in frames:
        stem = frame.name.removesuffix(".color.png")
        print("Checking", stem)
        layers = [Image.open(folder / f"{stem}.{name}.png") for name in ("color", "art", "black", "white")]
        manifest[stem + ".png"] = verify(*layers)
    for frame in frames:
        Image.open(frame).save(PREVIEWS / frame.name.replace(".color.png", ".png"))
    EDGE_MANIFEST.write_text(json.dumps(manifest, sort_keys=True, indent=2) + "\n")


if __name__ == "__main__":
    publish(Path(sys.argv[1]))
