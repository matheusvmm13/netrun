#!/usr/bin/env python3
"""Art for the "inside the PC" gameplay layout: the perspective room, the server face behind it, the Database protection aura and protected Database sprites, the small RAM pips and Daemon chips,
the target plate and the shield icon. Everything is drawn from palette names, so every pixel is on the palette.

Outputs: assets/bg/bg_in_pc_room_480x270.png, assets/bg/bg_server_face_168x100_2f.png (2 frames side by side),
assets/nodes/node_database_aura_54x44_2f.png (2 frames), assets/nodes/node_database_t*_ice_40x30.png, assets/ui/icons/ui_ram_pip_*_5x5.png, assets/daemons/daemon_chip_*_16x16.png, assets/ui/frames/ui_target_plate_80x38.png,
assets/ui/icons/ui_icon_shield_9x9.png.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import palette as pal  # noqa: E402
from build_cards import new, put, rect  # noqa: E402

ROOT = pal.ROOT
C = pal.RGBA

ROOM = (88, 0, 428, 270)
WALL = (126, 6, 390, 110)


def save(im, rel):
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path)
    print("wrote", rel, im.size)


def poly(im, pts, name):
    ImageDraw.Draw(im).polygon(pts, fill=C[name])


def line(im, a, b, name):
    ImageDraw.Draw(im).line([a, b], fill=C[name], width=1)


def dither_poly(im, pts, a, b):
    """Fill a polygon with a checkerboard of two palette colors."""
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    mp = mask.load()
    for y in range(im.height):
        for x in range(im.width):
            if mp[x, y]:
                put(im, x, y, a if (x + y) % 2 == 0 else b)


def room():
    im = new(480, 270)
    rect(im, 0, 0, 480, 270, "navy")
    x0, y0, x1, y1 = ROOM
    wx0, wy0, wx1, wy1 = WALL
    # side walls, ceiling and floor planes
    poly(im, [(x0, y0), (wx0, wy0), (wx0, wy1), (x0, y1)], "soot")
    poly(im, [(x1, y0), (wx1, wy0), (wx1, wy1), (x1, y1)], "soot")
    poly(im, [(x0, y0), (x1, y0), (wx1, wy0), (wx0, wy0)], "black")
    poly(im, [(wx0, wy1), (wx1, wy1), (x1, y1), (x0, y1)], "umber")
    # back wall: navy with a rack seam every 33 px and a dithered shade at the top
    rect(im, wx0, wy0, wx1 - wx0, wy1 - wy0, "navy")
    for i in range(1, 8):
        rect(im, wx0 + i * 33, wy0, 1, wy1 - wy0, "soot")
    for x in range(wx0, wx1):
        put(im, x, wy0 + 1, "soot" if x % 2 else "navy")
        put(im, x, wy0 + 2, "soot" if x % 2 == 0 and x % 4 == 0 else "navy")
    # side walls: banded dither toward the corners
    for k in range(1, 5):
        t = k / 5
        for side in (0, 1):
            xa = x0 + (wx0 - x0) * t if side == 0 else x1 - (x1 - wx1) * t
            ya, yb = y0 + (wy0 - y0) * t, y1 - (y1 - wy1) * t
            ImageDraw.Draw(im).line([(xa, ya), (xa, yb)], fill=C["olive" if k % 2 else "umber"], width=1)
    # floor: perspective grid, depth lines spaced wider toward the viewer
    cols = 8
    for i in range(cols + 1):
        bx = wx0 + (wx1 - wx0) * i / cols
        fx = x0 + (x1 - x0) * i / cols
        line(im, (round(bx), wy1), (round(fx), y1 - 1), "olive")
    for j in range(1, 8):
        t = (j / 8) ** 1.9
        y = round(wy1 + (y1 - wy1) * t)
        xl = wx0 + (x0 - wx0) * t
        xr = wx1 + (x1 - wx1) * t
        line(im, (round(xl), y), (round(xr), y), "olive")
    # floor dither shadow under the back wall and a darker front edge for the cropped hand
    for y in range(wy1 + 1, wy1 + 6):
        for x in range(wx0 - (y - wy1) * 5, wx1 + (y - wy1) * 5):
            if (x + y) % 2 == 0 and y - wy1 < 4:
                put(im, x, y, "soot")
    for y in range(y1 - 9, y1):
        for x in range(x0, x1):
            if (x + y) % 2 == 0 and y > y1 - 9 + (x % 3):
                put(im, x, y, "soot")
    # edges of the back wall and ceiling cables
    for x in range(wx0, wx1):
        put(im, x, wy1, "soot")
    for x in range(wx0, wx1, 24):
        rect(im, x + 4, wy0 + 3, 1, 3, "olive")
        put(im, x + 4, wy0 + 6, "olive")
    for i, x in enumerate(range(wx0 + 10, wx1, 47)):
        put(im, x, wy0 + 1, ("teal", "amber", "olive")[i % 3])
    # the rails and the empty area outside the room stay navy; the rails are drawn over them in Godot
    save(im, "assets/bg/bg_in_pc_room_480x270.png")


def face_frame(wide):
    im = new(168, 100)
    head = [(24, 2), (144, 2), (166, 30), (158, 70), (124, 98), (44, 98), (10, 70), (2, 30)]
    dither_poly(im, head, "navy", "soot")
    ImageDraw.Draw(im).line(head + [head[0]], fill=C["soot"], width=1)
    # hood shadow and forehead fins
    poly(im, [(24, 2), (144, 2), (138, 16), (30, 16)], "soot")
    for x in (58, 84, 110):
        rect(im, x, 4, 2, 9, "navy")
    # brows (angry slants) and cheek shadow
    poly(im, [(22, 22), (62, 31), (62, 36), (22, 29)], "soot")
    poly(im, [(146, 22), (106, 31), (106, 36), (146, 29)], "soot")
    poly(im, [(14, 46), (40, 56), (36, 74), (22, 64)], "soot")
    poly(im, [(154, 46), (128, 56), (132, 74), (146, 64)], "soot")
    # eyes: narrow slits, wider with a hot core in the second frame
    for cx in (40, 128):
        h = 5 if wide else 3
        rect(im, cx - 9, 40 - h // 2, 18, h, "magenta")
        rect(im, cx - 9, 40 - h // 2 - 1, 18, 1, "soot")
        if wide:
            rect(im, cx - 2, 38, 4, 5, "rose")
            put(im, cx - 1, 40, "crimson")
            put(im, cx, 40, "crimson")
    # nose ridge
    rect(im, 83, 44, 2, 16, "soot")
    # vent mouth: a grille of slits that turns into a grin at its corners
    rect(im, 44, 70, 80, 20, "soot")
    for x in range(48, 122, 6):
        rect(im, x, 73, 2, 14, "navy")
    for x in (44, 45, 122, 123):
        rect(im, x, 68, 1, 3, "soot")
    # faint scratch lines across the cheeks
    for y, x_a, x_b in ((52, 18, 34), (58, 16, 30), (52, 134, 150), (58, 138, 152)):
        rect(im, x_a, y, x_b - x_a, 1, "olive")
    return im


def face():
    sheet = new(336, 100)
    sheet.paste(face_frame(False), (0, 0))
    sheet.paste(face_frame(True), (168, 0))
    save(sheet, "assets/bg/bg_server_face_168x100_2f.png")


AURA_W, AURA_H = 54, 44
AURA_ART = (7, 7)


def aura_frame(phase):
    """A dashed protection outline with corner brackets and a violet/magenta halo, drawn behind a 40x30 Database."""
    im = new(AURA_W, AURA_H)
    box = (1, 1, AURA_W - 2, AURA_H - 2)
    halo = Image.new("L", im.size, 0)
    hd = ImageDraw.Draw(halo)
    hd.rectangle(box, fill=255)
    hd.rectangle((AURA_ART[0] - 3, AURA_ART[1] - 3, AURA_ART[0] + 42, AURA_ART[1] + 32), fill=0)
    hp = halo.load()
    for y in range(im.height):
        for x in range(im.width):
            if hp[x, y]:
                put(im, x, y, "violet" if (x + y) % 2 == 0 else "magenta")
    perimeter = []
    x0, y0, x1, y1 = box
    for x in range(x0, x1 + 1):
        perimeter.append((x, y0))
    for y in range(y0 + 1, y1 + 1):
        perimeter.append((x1, y))
    for x in range(x1 - 1, x0 - 1, -1):
        perimeter.append((x, y1))
    for y in range(y1 - 1, y0, -1):
        perimeter.append((x0, y))
    for i, (x, y) in enumerate(perimeter):
        put(im, x, y, "frost" if (i + phase) % 6 < 2 else "teal")
    for cx, cy, dx, dy in ((x0, y0, 1, 1), (x1, y0, -1, 1), (x0, y1, 1, -1), (x1, y1, -1, -1)):
        for k in range(4):
            put(im, cx + dx * k, cy, "frost")
            put(im, cx, cy + dy * k, "frost")
    for cx, cy in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
        put(im, cx, cy, "soot")
    return im


def aura():
    sheet = new(AURA_W * 2, AURA_H)
    sheet.paste(aura_frame(0), (0, 0))
    sheet.paste(aura_frame(3), (AURA_W, 0))
    save(sheet, "assets/nodes/node_database_aura_54x44_2f.png")


def protected_databases():
    """The same Database sprites, recolored (teal screens, rose lamps, frost rims) for a Database guarded by ICE."""
    swap = {pal.RGB["lime"]: pal.RGB["teal"], pal.RGB["gold"]: pal.RGB["rose"], pal.RGB["sage"]: pal.RGB["frost"]}
    for tier in (1, 2, 3):
        im = Image.open(ROOT / f"assets/nodes/node_database_t{tier}_40x30.png").convert("RGBA")
        px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                if a and (r, g, b) in swap:
                    px[x, y] = swap[(r, g, b)] + (255,)
        save(im, f"assets/nodes/node_database_t{tier}_ice_40x30.png")


def ram_pips():
    for name, fill in (("filled", "teal"), ("empty", None)):
        im = new(5, 5)
        for x in range(5):
            for y in range(5):
                edge = x in (0, 4) or y in (0, 4)
                if edge:
                    put(im, x, y, "slate" if fill is None else "soot")
                else:
                    put(im, x, y, "umber" if fill is None else fill)
        save(im, f"assets/ui/icons/ui_ram_pip_{name}_5x5.png")


def small_daemons():
    """16x16 daemon chips: the 32x32 art halved with nearest-neighbor sampling (still palette-only)."""
    for letter in "abc":
        im = Image.open(ROOT / f"assets/daemons/daemon_chip_{letter}_32x32.png").convert("RGBA")
        out = new(16, 16)
        for y in range(16):
            for x in range(16):
                out.putpixel((x, y), im.getpixel((x * 2 + 1, y * 2 + 1)))
        save(out, f"assets/daemons/daemon_chip_{letter}_16x16.png")


def target_plate():
    im = new(80, 38)
    pts = [(9, 0), (70, 0), (79, 9), (79, 28), (70, 37), (9, 37), (0, 28), (0, 9)]
    poly(im, pts, "soot")
    inner = [(10, 1), (69, 1), (78, 10), (78, 27), (69, 36), (10, 36), (1, 27), (1, 10)]
    poly(im, inner, "crimson")
    # lit upper-left rim, shaded lower-right rim
    line(im, (10, 1), (69, 1), "rose")
    line(im, (10, 1), (1, 10), "rose")
    line(im, (1, 10), (1, 27), "rose")
    line(im, (78, 10), (78, 27), "magenta")
    line(im, (78, 27), (69, 36), "magenta")
    line(im, (10, 36), (69, 36), "magenta")
    line(im, (1, 27), (10, 36), "magenta")
    # facet seams from the corners
    for a, b, name in (((10, 1), (16, 7), "rose"), ((69, 1), (63, 7), "rose"), ((10, 36), (16, 30), "magenta"), ((69, 36), (63, 30), "magenta")):
        line(im, a, b, name)
    save(im, "assets/ui/frames/ui_target_plate_80x38.png")


def shield():
    im = new(9, 9)
    shape = [
        "sssssssss",
        "sffffcccs",
        "sffffcccs",
        "sffffcccs",
        "sffffcccs",
        ".sfffccs.",
        "..sffcs..",
        "...sfs...",
        "....s....",
    ]
    colors = {"s": "soot", "f": "frost", "c": "crimson"}
    for y, row in enumerate(shape):
        for x, ch in enumerate(row):
            if ch in colors:
                put(im, x, y, colors[ch])
    save(im, "assets/ui/icons/ui_icon_shield_9x9.png")


if __name__ == "__main__":
    room()
    face()
    aura()
    protected_databases()
    ram_pips()
    small_daemons()
    target_plate()
    shield()
