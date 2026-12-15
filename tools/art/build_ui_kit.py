#!/usr/bin/env python3
"""Build the UI kit PNGs (9-slice frames, buttons, bars, rings, small icons) into assets/ui/.

Names follow <group>_<name>[_<variant>][_<state>]_<W>x<H>.png. The Godot theme (src/ui/theme/netrun_theme.tres)
points its StyleBoxTexture resources at these files; margins are in the theme, not here.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import palette as pal  # noqa: E402
import pixmap  # noqa: E402
from build_cards import new, put, rect  # noqa: E402

ROOT = pal.ROOT
OUT = ROOT / "assets" / "ui"
C = pal.RGBA

# Shade-down LUT (ui-art-direction.md 2.3): one step darker.
SHADE = {"frost": "teal", "bone": "sage", "lime": "gold", "sage": "teal", "gold": "amber", "teal": "slate", "amber": "rose",
         "slate": "navy", "rose": "crimson", "crimson": "magenta", "violet": "navy", "magenta": "navy", "olive": "umber",
         "navy": "soot", "umber": "soot", "soot": "black"}


def save(im, sub, name):
    d = OUT / sub
    d.mkdir(parents=True, exist_ok=True)
    im.save(d / name, optimize=True)


def framed(w, h, layers, fill, notch=True):
    """Concentric rings: layers[0] is the outermost 1px ring; the rest is `fill` (None = transparent)."""
    im = new(w, h)
    for y in range(h):
        for x in range(w):
            ring = min(x, w - 1 - x, y, h - 1 - y)
            if notch and ring == 0 and min(x, w - 1 - x) + min(y, h - 1 - y) == 0:
                continue
            if ring < len(layers):
                put(im, x, y, layers[ring] if isinstance(layers[ring], str) else layers[ring](x, y, w, h))
            elif fill:
                put(im, x, y, fill)
    return im


def edge_color(tl, br):
    """Per-pixel ring color: tl on the top and left edges of the ring, br on the bottom and right."""
    def f(x, y, w, h):
        ring = min(x, w - 1 - x, y, h - 1 - y)
        return tl if (y == ring or x == ring) and not (y == h - 1 - ring or x == w - 1 - ring) else br
    return f


def build_frames():
    panel = framed(24, 24, ["soot", edge_color("slate", "soot"), "umber"], "umber")
    save(panel, "frames", "ui_panel_24x24.png")
    tip = framed(24, 24, ["soot", "sage", "umber"], "umber")
    save(tip, "frames", "ui_tooltip_24x24.png")
    well = framed(16, 16, ["soot", edge_color("soot", "umber")], "soot")
    save(well, "frames", "ui_well_16x16.png")
    plate = framed(16, 16, ["soot", edge_color("frost", "amber"), "amber"], "amber")
    save(plate, "frames", "ui_nameplate_16x16.png")
    gold_panel = framed(24, 24, ["soot", "gold", "gold", "soot"], "umber")
    save(gold_panel, "frames", "ui_panel_gold_24x24.png")
    # Nine-slice with a transparent middle: the brackets never stretch.
    for name, ink in (("gold", "gold"), ("focus", "frost")):
        ring = new(16, 16)
        for x in range(16):
            for y in range(16):
                dx, dy = min(x, 15-x), min(y, 15-y)
                if max(dx, dy) < 7 and min(dx, dy) < 2:
                    put(ring, x, y, ink)
        save(ring, "frames", f"ui_ring_{name}_16x16.png")
    bar = framed(16, 10, ["soot", "umber"], "soot")
    save(bar, "bars", "ui_bar_frame_16x10.png")
    fill = new(8, 6)
    rect(fill, 0, 0, 7, 6, "teal")
    rect(fill, 0, 0, 7, 1, "frost")
    rect(fill, 0, 5, 7, 1, "slate")
    rect(fill, 7, 0, 1, 6, "soot")
    save(fill, "bars", "ui_bar_fill_8x6.png")
    gold_fill = fill.copy()
    for y in range(6):
        for x in range(8):
            if gold_fill.getpixel((x, y)) == C["teal"]:
                put(gold_fill, x, y, "gold")
            elif gold_fill.getpixel((x, y)) == C["slate"]:
                put(gold_fill, x, y, "amber")
    save(gold_fill, "bars", "ui_bar_fill_gold_8x6.png")


def build_buttons():
    for color in ("lime", "amber", "gold", "sage", "teal", "crimson"):
        for state in ("normal", "hover", "pressed", "disabled"):
            fill = "slate" if state == "disabled" else color
            ring = "frost" if state == "hover" else fill
            im = framed(16, 16, ["soot", ring, fill], fill)
            if state == "pressed":
                for x in range(2, 14):
                    put(im, x, 1, SHADE[fill])
            else:
                for x in range(1, 15):
                    put(im, x, 14, SHADE[fill] if state != "hover" else "frost")
                if state == "hover":
                    for x in range(2, 14):
                        put(im, x, 13, SHADE[fill])
            save(im, "buttons", f"ui_button_{color}_{state}_16x16.png")


def build_widgets():
    box = {"off": ("sage", None), "on": ("sage", "lime"), "disabled": ("slate", None)}
    for state, (rim, check) in box.items():
        im = framed(9, 9, [rim], "soot", notch=False)
        if check:
            for (x, y) in ((2, 4), (3, 5), (4, 6), (5, 5), (6, 4), (7, 3), (6, 2)):
                put(im, x, y, check)
        save(im, "icons", f"ui_checkbox_{state}_9x9.png")
    for state, fill in (("empty", None), ("filled", "lime")):
        im = framed(7, 7, ["slate" if not fill else "soot"], fill or "soot", notch=True)
        if fill:
            rect(im, 1, 1, 5, 5, "lime")
            put(im, 1, 1, "frost")
        save(im, "icons", f"ui_ram_pip_{state}_7x7.png")
    plus = new(7, 7)
    rect(plus, 3, 0, 1, 7, "slate")
    rect(plus, 0, 3, 7, 1, "slate")
    save(plus, "icons", "ui_icon_plus_7x7.png")
    gear = new(12, 12)
    d = ImageDraw.Draw(gear)
    sage = pal.RGB["sage"] + (255,)
    soot = pal.RGB["soot"] + (255,)
    d.ellipse([2, 2, 9, 9], fill=sage, outline=soot)
    for tx, ty in ((5, 0), (5, 10), (0, 5), (10, 5)):
        d.rectangle([tx, ty, tx + 1, ty + 1], fill=sage, outline=soot)
    d.rectangle([5, 5, 6, 6], fill=soot)
    save(gear, "icons", "ui_icon_gear_12x12.png")
    gears = pixmap.load(ROOT / "art/sources/icons/ui_icons.pixmap")
    for name, im in gears.items():
        save(im, "icons", name.replace("icon_", "ui_icon_") + ".png")
    crate = gears["icon_crate_12x12"].copy()
    for y in range(crate.height):
        for x in range(crate.width):
            if crate.getpixel((x, y)) in (C["gold"], C["amber"]):
                put(crate, x, y, "slate")
    save(crate, "icons", "ui_icon_crate_slate_12x12.png")


def main():
    build_frames()
    build_buttons()
    build_widgets()
    print("wrote", len(list(OUT.rglob("*.png"))), "UI kit PNGs under", OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
