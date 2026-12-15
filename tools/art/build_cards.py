#!/usr/bin/env python3
"""Build the card art: faces, mini faces, backs, special cards and the mode sample sheet.

Everything is drawn from the pixmap sources in art/sources and the palette, so every pixel is on the
palette by construction. Layout numbers follow ui-art-direction.md section 3 (the data-card chip sits at
(37,3) instead of (36,4) so it never touches the first pip row).

Outputs (assets/cards/): cards_regular_48x68.png (13 x 4), cards_regular_mini_32x45.png (13 x 4),
cards_special_48x68.png (10 x 1), cards_special_mini_32x45.png, cards_backs_48x68.png, cards_modes_48x68.png,
index.json, plus art/sources/cards/pip_layouts.json. Suit rows: spades, hearts, diamonds, clubs.
"""
import json
import sys
from collections import deque
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
import palette as pal  # noqa: E402
import pixmap  # noqa: E402

ROOT = pal.ROOT
OUT = ROOT / "assets" / "cards"
C = pal.RGBA
W, H = 48, 68
MW, MH = 32, 45
SUITS = ["spade", "heart", "diamond", "club"]
RANKS = ["a", "2", "3", "4", "5", "6", "7", "8", "9", "10", "j", "q", "k"]
RANK_PTS = {"a": 11, "j": 10, "q": 10, "k": 10}

# The 10 catalogue cards (GDD 4.4): id, rank, suit, rarity, icon.
SPECIALS = [
    ("bonus_packet", "9", "heart", "common", "fx_bonus_packet"),
    ("recycler", "q", "club", "common", "fx_recycler"),
    ("lockpick", "7", "spade", "common", "fx_lockpick"),
    ("payload", "8", "diamond", "common", "fx_payload"),
    ("shielded_chip", "8", "heart", "uncommon", "fx_shielded_chip"),
    ("breaker", "10", "spade", "uncommon", "fx_breaker"),
    ("wide_net", "3", "spade", "uncommon", "fx_wide_net"),
    ("surge_chip", "3", "club", "uncommon", "fx_surge_chip"),
    ("chameleon", "3", "diamond", "rare", "fx_chameleon"),
    ("glass_cannon", "2", "club", "rare", "fx_glass_cannon"),
]
BAND = {"common": "sage", "uncommon": "teal", "rare": "crimson"}

# Suit ink per display mode. hollow = outline only. club4 = lime fill with soot outline.
MODES = {
    "four_color": {"face": "bone", "ink": {"spade": "soot", "heart": "crimson", "diamond": "violet", "club": "olive"},
                   "glyph": {"spade": "soot", "heart": "crimson", "diamond": "violet", "club": "club4"}, "hollow": ()},
    "classic": {"face": "bone", "ink": {"spade": "soot", "heart": "crimson", "diamond": "crimson", "club": "soot"},
                "glyph": {"spade": "soot", "heart": "crimson", "diamond": "crimson", "club": "soot"}, "hollow": ()},
    "high_contrast": {"face": "frost", "ink": {s: "soot" for s in SUITS}, "glyph": {s: "soot" for s in SUITS},
                      "hollow": ("heart", "diamond")},
}

GLYPHS = {}
GLYPHS.update(pixmap.load(ROOT / "art/sources/glyphs/ranks_7x9.pixmap"))
GLYPHS.update(pixmap.load(ROOT / "art/sources/glyphs/suits_small.pixmap"))
GLYPHS.update(pixmap.load(ROOT / "art/sources/icons/effects_12x12.pixmap"))
M5X7 = ImageFont.truetype(str(ROOT / "assets/fonts/m5x7.ttf"), 16)


def new(w, h):
    return Image.new("RGBA", (w, h), pal.TRANSPARENT)


def put(im, x, y, name):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), C[name])


def rect(im, x, y, w, h, name):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            put(im, xx, yy, name)


def stamp(dst, src, x, y):
    px = src.load()
    for yy in range(src.height):
        for xx in range(src.width):
            if px[xx, yy][3]:
                dst.putpixel((x + xx, y + yy), px[xx, yy])


def tint(src, name):
    out = new(*src.size)
    sp = src.load()
    for y in range(src.height):
        for x in range(src.width):
            if sp[x, y][3]:
                out.putpixel((x, y), C[name])
    return out


def mask_of(im):
    return pixmap.mask(im)


def edge_pixels(m):
    h, w = len(m), len(m[0])
    out = set()
    for y in range(h):
        for x in range(w):
            if m[y][x]:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if nx < 0 or ny < 0 or nx >= w or ny >= h or not m[ny][nx]:
                        out.add((x, y))
                        break
    return out


# ---------- suits at any size ----------

def _shape(suit, n, big=256):
    """Procedural suit silhouette: draw large with primitives, fit the bounding box, box-downsample."""
    im = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(im)
    s = big
    if suit == "heart":
        r = s * 0.25
        d.ellipse([s * 0.08, s * 0.1, s * 0.08 + 2 * r, s * 0.1 + 2 * r], fill=255)
        d.ellipse([s * 0.92 - 2 * r, s * 0.1, s * 0.92, s * 0.1 + 2 * r], fill=255)
        d.polygon([(s * 0.1, s * 0.42), (s * 0.9, s * 0.42), (s * 0.5, s * 0.92)], fill=255)
    elif suit == "diamond":
        d.polygon([(s * 0.5, 0), (s * 0.9, s * 0.5), (s * 0.5, s), (s * 0.1, s * 0.5)], fill=255)
    elif suit == "spade":
        r = s * 0.25
        d.ellipse([s * 0.08, s * 0.4, s * 0.08 + 2 * r, s * 0.4 + 2 * r], fill=255)
        d.ellipse([s * 0.92 - 2 * r, s * 0.4, s * 0.92, s * 0.4 + 2 * r], fill=255)
        d.polygon([(s * 0.1, s * 0.58), (s * 0.9, s * 0.58), (s * 0.5, s * 0.02)], fill=255)
        d.polygon([(s * 0.44, s * 0.6), (s * 0.56, s * 0.6), (s * 0.7, s * 0.98), (s * 0.3, s * 0.98)], fill=255)
    else:
        r = s * 0.2
        for cx, cy in ((0.5, 0.25), (0.25, 0.58), (0.75, 0.58)):
            d.ellipse([s * cx - r, s * cy - r, s * cx + r, s * cy + r], fill=255)
        d.polygon([(s * 0.43, s * 0.5), (s * 0.57, s * 0.5), (s * 0.68, s * 0.98), (s * 0.32, s * 0.98)], fill=255)
    box = im.getbbox()
    im = im.crop(box).resize((n * 4, n * 4), Image.BOX).resize((n, n), Image.BOX)
    return [[im.getpixel((x, y)) >= 128 for x in range(n)] for y in range(n)]


def suit_mask(suit, n):
    key = f"suit_{suit}_{n}"
    if key in GLYPHS:
        return mask_of(GLYPHS[key])
    return _shape(suit, n)


def suit_image(suit, n, mode):
    """The suit glyph, n x n, in the ink of `mode`."""
    cfg = MODES[mode]
    m = suit_mask(suit, n)
    out = new(n, n)
    kind = cfg["glyph"][suit]
    edges = edge_pixels(m)
    for y in range(n):
        for x in range(n):
            if not m[y][x]:
                continue
            if suit in cfg["hollow"]:
                if (x, y) in edges:
                    put(out, x, y, "soot" if kind == "soot" else kind)
            elif kind == "club4":
                if n <= 5:
                    put(out, x, y, "olive")
                else:
                    put(out, x, y, "soot" if (x, y) in edges else "lime")
            else:
                put(out, x, y, kind)
    return out


# ---------- card body ----------

def shape_mask(w, h, notch):
    return [[min(x, w - 1 - x) + min(y, h - 1 - y) >= notch for x in range(w)] for y in range(h)]


def dist_map(m):
    """Distance from outside the shape in 4-neighbour steps (outline = 1)."""
    h, w = len(m), len(m[0])
    dist = [[0] * w for _ in range(h)]
    q = deque()
    for y in range(h):
        for x in range(w):
            if m[y][x]:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if nx < 0 or ny < 0 or nx >= w or ny >= h or not m[ny][nx]:
                        dist[y][x] = 1
                        q.append((x, y))
                        break
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and m[ny][nx] and dist[ny][nx] == 0:
                dist[ny][nx] = dist[y][x] + 1
                q.append((nx, ny))
    return dist


def body(w, h, notch, face, band=None, band_px=2):
    im = new(w, h)
    m = shape_mask(w, h, notch)
    dist = dist_map(m)
    for y in range(h):
        for x in range(w):
            if not m[y][x]:
                continue
            d = dist[y][x]
            if d == 1:
                put(im, x, y, "soot")
            elif band and d <= 1 + band_px:
                put(im, x, y, band)
            elif d == 2:
                up_left = (y > 0 and dist[y - 1][x] == 1) or (x > 0 and dist[y][x - 1] == 1)
                put(im, x, y, "frost" if up_left and face != "frost" else ("sage" if not up_left and face != "frost" and
                    ((y + 1 < h and dist[y + 1][x] == 1) or (x + 1 < w and dist[y][x + 1] == 1)) else face))
            else:
                put(im, x, y, face)
    return im


def ranked(rank_key):
    """Rank glyph image in soot (a mask) for 'a','2'..'10','j','q','k'."""
    if rank_key == "10":
        out = new(13, 9)
        stamp(out, GLYPHS["rank_1"], 0, 0)
        stamp(out, GLYPHS["rank_0"], 6, 0)
        return out
    return GLYPHS[f"rank_{rank_key}"]


PIPS = {  # (column 0..2, row 0..3 with halves)
    "2": [(1, 0), (1, 3)],
    "3": [(1, 0), (1, 1.5), (1, 3)],
    "4": [(0, 0), (2, 0), (0, 3), (2, 3)],
    "5": [(0, 0), (2, 0), (1, 1.5), (0, 3), (2, 3)],
    "6": [(0, 0), (2, 0), (0, 1.5), (2, 1.5), (0, 3), (2, 3)],
    "7": [(0, 0), (2, 0), (1, 0.75), (0, 1.5), (2, 1.5), (0, 3), (2, 3)],
    "8": [(0, 0), (2, 0), (1, 0.75), (0, 1.5), (2, 1.5), (1, 2.25), (0, 3), (2, 3)],
    "9": [(0, 0), (2, 0), (0, 1), (2, 1), (1, 1.5), (0, 2), (2, 2), (0, 3), (2, 3)],
    "10": [(0, 0), (2, 0), (1, 0.5), (0, 1), (2, 1), (0, 2), (2, 2), (1, 2.5), (0, 3), (2, 3)],
}
PIP_X = (18, 26, 34)


def pip_xy(col, row):
    return PIP_X[col], 8 + round(row * 13)


def portrait(rank_key, suit):
    """Placeholder bust for J, Q, K (26x34 with a 1px soot frame). Stage 2 replaces it with generated art."""
    im = new(26, 34)
    d = ImageDraw.Draw(im)
    rgb = pal.RGB
    suit_col = {"spade": "slate", "heart": "crimson", "diamond": "violet", "club": "olive"}[suit]
    d.rectangle([0, 0, 25, 33], fill=rgb["soot"] + (255,))
    d.rectangle([1, 1, 24, 32], fill=rgb["navy"] + (255,))
    for y in range(1, 33):
        for x in range(1, 25):
            if (x + y) % 2 == 0 and y > 20:
                im.putpixel((x, y), C["soot"])
    d.polygon([(2, 32), (4, 24), (9, 21), (16, 21), (21, 24), (23, 32)], fill=rgb[suit_col] + (255,), outline=rgb["soot"] + (255,))
    d.rectangle([11, 18, 14, 22], fill=rgb["rose"] + (255,))
    d.ellipse([7, 7, 18, 19], fill=rgb["bone"] + (255,), outline=rgb["soot"] + (255,))
    for ex in (10, 14):
        im.putpixel((ex, 13), C["soot"])
    d.line([(11, 16), (14, 16)], fill=rgb["rose"] + (255,))
    if rank_key == "k":
        d.polygon([(7, 8), (7, 3), (10, 6), (12, 2), (15, 6), (18, 3), (18, 8)], fill=rgb["gold"] + (255,), outline=rgb["soot"] + (255,))
    elif rank_key == "q":
        d.rectangle([5, 6, 20, 10], fill=rgb["violet"] + (255,), outline=rgb["soot"] + (255,))
        d.rectangle([5, 10, 7, 20], fill=rgb["violet"] + (255,), outline=rgb["soot"] + (255,))
        d.rectangle([18, 10, 20, 20], fill=rgb["violet"] + (255,), outline=rgb["soot"] + (255,))
        im.putpixel((12, 6), C["gold"])
    else:
        d.rectangle([6, 6, 19, 9], fill=rgb["teal"] + (255,), outline=rgb["soot"] + (255,))
        d.rectangle([16, 9, 22, 10], fill=rgb["teal"] + (255,), outline=rgb["soot"] + (255,))
    return im


def chip(im, x, y):
    for j in range(5):
        for i in range(7):
            put(im, x + i, y + j, "amber" if (j in (0, 4) and i % 2 == 0) or (j == 2 and i in (2, 4)) else "gold")


def circuit(im):
    pts = [(4, 63), (14, 63), (14, 60), (24, 60), (24, 62), (34, 62), (34, 59), (43, 59)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                if (x + y) % 2 == 0:
                    put(im, x, y, "sage")
    for x, y in pts[1:-1]:
        put(im, x, y, "sage")


def card_face(rank_key, suit, mode="four_color", special=None):
    cfg = MODES[mode]
    rarity = special[3] if special else None
    im = body(W, H, 2, cfg["face"], BAND.get(rarity))
    chip(im, 37, 3)
    circuit(im)
    ink = cfg["ink"][suit]
    stamp(im, tint(ranked(rank_key), ink), 4, 4)
    stamp(im, suit_image(suit, 7, mode), 4, 14)
    if special:
        stamp(im, GLYPHS[special[4]], 3, 23)
    if rank_key in ("j", "q", "k"):
        stamp(im, portrait(rank_key, suit), 18, 17)
    elif rank_key == "a":
        stamp(im, suit_image(suit, 17, mode), 21, 23)
    else:
        g = suit_image(suit, 7, mode)
        for col, row in PIPS[rank_key]:
            x, y = pip_xy(col, row)
            stamp(im, g, x, y)
    if special and special[0] == "glass_cannon":
        d = ImageDraw.Draw(im)
        d.fontmode = "1"
        d.text((20, 28), "25%", font=M5X7, fill=pal.RGB["soot"] + (255,))
    if rarity == "uncommon":
        for sx, sy in ((3, 3), (44, 3), (3, 64), (44, 64)):
            put(im, sx, sy, "frost")
    if rarity == "rare":
        rect(im, 19, 3, 10, 2, "crimson")
        put(im, 23, 4, "soot")
        put(im, 24, 4, "soot")
    return im


def mini_face(rank_key, suit, mode="four_color", special=None):
    cfg = MODES[mode]
    rarity = special[3] if special else None
    im = body(MW, MH, 2, cfg["face"], BAND.get(rarity), band_px=1)
    ink = cfg["ink"][suit]
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    label = {"a": "A", "j": "J", "q": "Q", "k": "K"}.get(rank_key, rank_key)
    d.text((3, 1), label, font=M5X7, fill=pal.RGB[ink] + (255,))
    stamp(im, suit_image(suit, 5, mode), 3, 11)
    if special:
        badge = new(8, 8)
        bcol = BAND[rarity]
        rect(badge, 0, 0, 8, 8, "soot")
        rect(badge, 1, 1, 6, 6, bcol)
        rect(badge, 3, 3, 2, 2, "soot")
        stamp(im, badge, 3, 18)
    stamp(im, suit_image(suit, 11, mode), 16, 17)
    return im


def card_back():
    im = body(W, H, 2, "navy")
    for y in range(3, H - 3):
        for x in range(3, W - 3):
            if (x + y) % 8 == 0 and (x // 4 + y // 4) % 2 == 0:
                put(im, x, y, "violet")
    for k in range(4):
        r = 4 + k * 5
        for x in range(24 - r, 24 + r + 1):
            for y in (34 - r - 4, 34 + r + 4):
                if 3 <= x < W - 3 and 3 <= y < H - 3 and (x + y) % 2 == 0:
                    put(im, x, y, "violet" if k % 2 == 0 else "teal")
    rect(im, 3, 3, 4, 1, "teal")
    rect(im, 41, 64, 4, 1, "teal")
    chip_img = new(14, 10)
    rect(chip_img, 0, 0, 14, 10, "soot")
    rect(chip_img, 1, 1, 12, 8, "gold")
    for i in range(0, 14, 2):
        put(chip_img, i, 0, "amber")
        put(chip_img, i, 9, "amber")
    rect(chip_img, 4, 3, 6, 4, "amber")
    rect(chip_img, 5, 4, 4, 2, "soot")
    stamp(im, chip_img, 17, 29)
    return im


def sheet(cells, cols, cw, ch):
    rows = -(-len(cells) // cols)
    out = new(cols * cw, rows * ch)
    for i, c in enumerate(cells):
        out.paste(c, ((i % cols) * cw, (i // cols) * ch))
    return out


def save(im, name):
    OUT.mkdir(parents=True, exist_ok=True)
    im.save(OUT / name, optimize=True)
    print("wrote", (OUT / name).relative_to(ROOT), im.size)


def main():
    regular = [card_face(r, s) for s in SUITS for r in RANKS]
    mini = [mini_face(r, s) for s in SUITS for r in RANKS]
    save(sheet(regular, 13, W, H), "cards_regular_48x68.png")
    save(sheet(mini, 13, MW, MH), "cards_regular_mini_32x45.png")
    special = [card_face(r, s, special=sp) for (_, r, s, *_), sp in zip(SPECIALS, SPECIALS)]
    special_mini = [mini_face(r, s, special=sp) for (_, r, s, *_), sp in zip(SPECIALS, SPECIALS)]
    save(sheet(special, 10, W, H), "cards_special_48x68.png")
    save(sheet(special_mini, 10, MW, MH), "cards_special_mini_32x45.png")
    save(sheet([card_back()], 1, W, H), "cards_backs_48x68.png")
    samples = [("a", "spade", None), ("7", "heart", None), ("10", "diamond", None), ("k", "club", None),
               ("3", "club", SPECIALS[7]), ("3", "diamond", SPECIALS[8]), ("2", "club", SPECIALS[9])]
    modes = [card_face(r, s, m, sp) for m in MODES for r, s, sp in samples]
    save(sheet(modes, len(samples), W, H), "cards_modes_48x68.png")
    index = {
        "regular": {"file": "cards_regular_48x68.png", "cell": [W, H], "cols": 13, "ranks": RANKS, "suits": SUITS},
        "regular_mini": {"file": "cards_regular_mini_32x45.png", "cell": [MW, MH], "cols": 13},
        "special": {"file": "cards_special_48x68.png", "cell": [W, H], "cols": 10, "ids": [s[0] for s in SPECIALS]},
        "special_mini": {"file": "cards_special_mini_32x45.png", "cell": [MW, MH], "cols": 10},
        "back": {"file": "cards_backs_48x68.png", "cell": [W, H]},
        "modes": {"file": "cards_modes_48x68.png", "cell": [W, H], "cols": len(samples), "rows": list(MODES)},
    }
    (OUT / "index.json").write_text(json.dumps(index, indent=1) + "\n")
    (ROOT / "art/sources/cards").mkdir(parents=True, exist_ok=True)
    (ROOT / "art/sources/cards/pip_layouts.json").write_text(
        json.dumps({"columns_x": list(PIP_X), "row_y": [8, 21, 34, 47], "layouts": PIPS}, indent=1) + "\n")


if __name__ == "__main__":
    main()
