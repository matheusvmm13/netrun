"""Pixmap text format: pixel art that can be edited as text (ui-art-direction.md 9.6).

    // comment
    map . transparent  # soot  c crimson          legend: one character per palette name
    glyph rank_2 7 9                              starts a glyph of width 7 and height 9
    .#####.                                       exactly 9 rows of exactly 7 characters
    ...

Legend names must be palette names (or `transparent`); anything else is rejected, so a pixmap can never
hold an off-palette color. A file may hold many glyphs; `map` lines apply to every glyph after them.
"""
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import palette as pal  # noqa: E402


class PixmapError(ValueError):
    pass


def load(path):
    """Return {glyph name: RGBA Image}."""
    legend, glyphs = {}, {}
    cur = None
    for n, raw in enumerate(Path(path).read_text().splitlines(), 1):
        line = raw.rstrip()
        if cur is None or cur["left"] == 0:
            stripped = line.strip()
            if not stripped or stripped.startswith("//"):
                continue
            parts = stripped.split()
            if parts[0] == "map":
                items = parts[1:]
                if len(items) % 2:
                    raise PixmapError(f"{path}:{n}: map needs char/name pairs")
                for ch, name in zip(items[::2], items[1::2]):
                    if name != "transparent" and name not in pal.RGB:
                        raise PixmapError(f"{path}:{n}: '{name}' is not a palette color")
                    legend[ch] = name
                continue
            if parts[0] == "glyph":
                if len(parts) != 4:
                    raise PixmapError(f"{path}:{n}: glyph needs name width height")
                cur = {"name": parts[1], "w": int(parts[2]), "h": int(parts[3]), "rows": [], "left": int(parts[3])}
                continue
            raise PixmapError(f"{path}:{n}: unexpected line '{line}'")
        if len(line) != cur["w"]:
            raise PixmapError(f"{path}:{n}: glyph {cur['name']} row has {len(line)} chars, expected {cur['w']}")
        cur["rows"].append(line)
        cur["left"] -= 1
        if cur["left"] == 0:
            im = Image.new("RGBA", (cur["w"], cur["h"]), pal.TRANSPARENT)
            for y, row in enumerate(cur["rows"]):
                for x, ch in enumerate(row):
                    if ch not in legend:
                        raise PixmapError(f"{path}:{n}: glyph {cur['name']} uses unmapped '{ch}'")
                    if legend[ch] != "transparent":
                        im.putpixel((x, y), pal.RGBA[legend[ch]])
            glyphs[cur["name"]] = im
    if cur is not None and cur["left"]:
        raise PixmapError(f"{path}: glyph {cur['name']} is missing {cur['left']} rows")
    return glyphs


def mask(im):
    """Boolean grid (list of rows) of the opaque pixels."""
    px = im.load()
    return [[px[x, y][3] > 0 for x in range(im.width)] for y in range(im.height)]


if __name__ == "__main__":
    for p in sys.argv[1:]:
        g = load(p)
        print(p, len(g), "glyphs:", " ".join(g))
