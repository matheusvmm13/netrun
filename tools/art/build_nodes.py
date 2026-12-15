#!/usr/bin/env python3
"""Stage 0 node art and the ICE/Daemon sprites taken from the generator qualification run.

Main Server (64x38) and Database tiers I to III (40x30) are placeholders drawn by script (the generated
versions are Stage 3). The ICE and Daemon sprites are the qualification winners from art/ledger/credits.csv,
cleaned with cleanup.py. The ICE idle sheet is 2 frames: the red LEDs are on, then dimmed.
"""
import csv
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import palette as pal  # noqa: E402
from build_cards import new, put, rect  # noqa: E402
from cleanup import clean  # noqa: E402

ROOT = pal.ROOT
C = pal.RGBA


def rgb(name):
    return pal.RGB[name] + (255,)


def dither(im, x, y, w, h, a, b):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            put(im, xx, yy, a if (xx + yy) % 2 == 0 else b)


def box(im, x, y, w, h, fill, outline="soot"):
    rect(im, x, y, w, h, outline)
    rect(im, x + 1, y + 1, w - 2, h - 2, fill)


def main_server():
    im = new(64, 38)
    box(im, 0, 0, 64, 38, "slate")
    rect(im, 1, 1, 62, 1, "sage")
    rect(im, 1, 1, 1, 36, "sage")
    rect(im, 1, 36, 62, 1, "navy")
    rect(im, 62, 1, 1, 36, "navy")
    box(im, 5, 4, 54, 22, "navy")
    rect(im, 6, 5, 52, 20, "teal")
    dither(im, 6, 5, 52, 3, "teal", "frost")
    for i, ln in enumerate((38, 30, 44, 22)):
        rect(im, 9, 9 + i * 4, ln, 2, "soot")
    rect(im, 9, 21, 6, 2, "frost")
    for k in range(4):
        box(im, 6 + k * 13, 29, 11, 5, "olive")
        rect(im, 8 + k * 13, 31, 7, 1, "soot")
    for i, c in enumerate(("gold", "gold", "amber", "lime")):
        rect(im, 44 + i * 4, 30, 2, 2, c)
    return im


def database(tier):
    im = new(40, 30)
    n = tier
    h = 8 if n > 1 else 18
    for k in range(n):
        y = 29 - (k + 1) * (h if n == 1 else 9) - (0 if n == 1 else 0)
        y = max(1, 30 - (k + 1) * (9 if n > 1 else 18) - 1)
        hh = 9 if n > 1 else 18
        box(im, 4, y, 32, hh, "olive")
        rect(im, 5, y + 1, 30, 1, "sage")
        rect(im, 7, y + 3, 14, hh - 6 if n == 1 else 3, "lime")
        if n == 1:
            dither(im, 7, y + 12, 14, 3, "lime", "olive")
        for i in range(3):
            rect(im, 26 + i * 3, y + 3, 2, 2 if n > 1 else 3, "gold" if i != 1 else "lime")
    if n == 3:
        box(im, 15, 2, 10, 4, "gold")
        rect(im, 19, 3, 2, 2, "soot")
    rect(im, 8, 29, 24, 1, "soot")
    return im


def main():
    out = ROOT / "assets" / "nodes"
    out.mkdir(parents=True, exist_ok=True)
    main_server().save(out / "node_main_server_64x38.png", optimize=True)
    for t in (1, 2, 3):
        database(t).save(out / f"node_database_t{t}_40x30.png", optimize=True)
    rows = list(csv.DictReader(open(ROOT / "art/ledger/credits.csv")))
    picks = {"qual_ice_a2": ("ice", "ice_crystal_32x32.png"), "qual_ice_a3": ("ice", "ice_shard_32x32.png"),
             "qual_ice_a1": ("ice", "ice_cluster_32x32.png"), "qual_daemon_a2": ("daemons", "daemon_chip_a_32x32.png"),
             "qual_daemon_a3": ("daemons", "daemon_chip_b_32x32.png"), "qual_daemon_a1": ("daemons", "daemon_chip_c_32x32.png")}
    for r in rows:
        if r["asset_id"] in picks:
            sub, name = picks[r["asset_id"]]
            clean(Image.open(ROOT / r["local_path"])).save(ROOT / "assets" / sub / name, optimize=True)
    for stem in ("ice_crystal", "ice_shard", "ice_cluster"):
        a = Image.open(ROOT / f"assets/ice/{stem}_32x32.png").convert("RGBA")
        b = a.copy()
        for y in range(32):
            for x in range(32):
                if a.getpixel((x, y)) == C["crimson"]:
                    b.putpixel((x, y), C["magenta"])
        sheet = new(64, 32)
        sheet.paste(a, (0, 0))
        sheet.paste(b, (32, 0))
        sheet.save(ROOT / f"assets/ice/{stem}_idle_32x32_2f.png", optimize=True)
    print("wrote nodes, ice and daemon sprites")


if __name__ == "__main__":
    main()
