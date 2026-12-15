#!/usr/bin/env python3
"""Art for the "inside the PC" gameplay layout: the perspective room, the server face behind it, the Database protection aura and protected Database sprites, the small RAM pips and Daemon chips,
the target plate and the shield icon. Everything is drawn from palette names, so every pixel is on the palette.

Outputs: assets/bg/bg_in_pc_room_480x270.png, assets/bg/bg_server_face_168x100_2f.png (2 frames side by side),
assets/nodes/node_database_aura_54x44_2f.png (2 frames), assets/nodes/node_database_t*_ice_40x30.png, assets/ui/icons/ui_ram_pip_*_5x5.png, assets/daemons/daemon_chip_*_16x16.png, assets/ui/frames/ui_target_plate_80x38.png,
assets/ui/icons/ui_icon_shield_9x9.png, plus the polish pass: assets/bg/bg_in_pc_shelf_248x21.png, assets/nodes/node_database_shadow_46x4.png,
assets/ui/icons/ui_pip_{lime,amber}_5x5.png, assets/ui/frames/ui_rail_{left_88x270,right_56x270}.png, ui_card_slot_48x68.png, ui_card_cast_50x72.png and ui_scrim_336x134.png.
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


LEDGE = (134, 382)
SHELF_FRONT = (88, 100)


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
    # back wall: navy bays split by soot seams, a dithered hood shade at the top and a faint violet glow behind the face
    rect(im, wx0, wy0, wx1 - wx0, wy1 - wy0, "navy")
    for i in range(1, 8):
        rect(im, wx0 + i * 33, wy0, 1, wy1 - wy0, "soot")
    for k in range(7):
        for x in range(wx0, wx1):
            if (x + k) % (k % 3 + 2) == 0 and (x + k) % 2 == 0:
                put(im, x, wy0 + 1 + k, "soot")
    gcx, gcy = 258, 52
    for y in range(wy0 + 8, wy1):
        for x in range(wx0 + 1, wx1):
            dx, dy = (x - gcx) / 96.0, (y - gcy) / 54.0
            d = dx * dx + dy * dy
            if d < 1.0 and x % 4 == 0 and y % 4 == 0 or d < 0.3 and x % 2 == 0 and y % 2 == 0 and (x + y) % 4 == 0:
                put(im, x, y, "violet")
    # side walls: banded dither toward the corners, with a teal status LED on the third band
    for k in range(1, 5):
        t = k / 5
        for side in (0, 1):
            xa = x0 + (wx0 - x0) * t if side == 0 else x1 - (x1 - wx1) * t
            ya, yb = y0 + (wy0 - y0) * t, y1 - (y1 - wy1) * t
            ImageDraw.Draw(im).line([(xa, ya), (xa, yb)], fill=C["olive" if k % 2 else "umber"], width=1)
            if k == 3:
                for j in range(1, 6):
                    yy = round(ya + (yb - ya) * j / 6)
                    put(im, round(xa), yy, "teal" if j % 2 else "olive")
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
    for y in range(wy1 + 1, wy1 + 7):
        for x in range(wx0 - (y - wy1) * 5, wx1 + (y - wy1) * 5):
            if (x + y) % 2 == 0 and y - wy1 < 5:
                put(im, x, y, "soot")
    for y in range(y1 - 12, y1):
        for x in range(x0, x1):
            if (x + y) % 2 == 0 and y > y1 - 12 + (x % 4):
                put(im, x, y, "soot")
    # baseboard: a soot plinth with vent slits below the shelf
    rect(im, wx0, wy1 - 6, wx1 - wx0, 6, "soot")
    for x in range(wx0 + 6, wx1 - 6, 8):
        rect(im, x, wy1 - 4, 4, 1, "navy")
    for x in range(wx0, wx1):
        put(im, x, wy1 - 6, "olive" if x % 2 else "soot")
    # cables and status lights along the top of the wall
    for x in range(wx0, wx1, 24):
        rect(im, x + 4, wy0 + 3, 1, 3, "olive")
        put(im, x + 4, wy0 + 6, "olive")
    for i, x in enumerate(range(wx0 + 10, wx1, 47)):
        put(im, x, wy0 + 1, ("teal", "amber", "olive")[i % 3])
    # soft shadows the rails cast onto the room
    for k in range(6):
        for y in range(0, 270):
            if (y + k) % (k // 2 + 2) == 0 and (y + k) % 2 == 0:
                put(im, x0 + k, y, "black")
            if (y + k) % (k // 2 + 2) == 0 and (y + k) % 2 == 0:
                put(im, 423 - k, y, "black")
    save(im, "assets/bg/bg_in_pc_room_480x270.png")


def shelf():
    """The shelf the Databases stand on, drawn over the face: lit top, slate lip, umber front face for the name strips, shadow beneath."""
    lx0, lx1 = LEDGE
    w, h = lx1 - lx0, 21
    im = new(w, h)
    for y in range(4):
        for x in range(w):
            put(im, x, y, "slate" if (x + y) % 2 == 0 else "navy")
    rect(im, 0, 4, w, 1, "slate")
    rect(im, 0, 5, w, SHELF_FRONT[1] - SHELF_FRONT[0] - 1, "umber")
    rect(im, 0, 16, w, 1, "black")
    for y in range(17, 20):
        for x in range(2, w - 2):
            if (x + y) % 2 == 0:
                put(im, x, y, "black")
    for cx in (0, w - 1):
        rect(im, cx, 0, 1, 17, "slate")
        put(im, cx, 7, "sage")
        put(im, cx, 13, "sage")
    save(im, "assets/bg/bg_in_pc_shelf_248x21.png")


def face_frame(wide):
    im = new(168, 100)
    head = [(24, 2), (144, 2), (166, 30), (158, 70), (124, 98), (44, 98), (10, 70), (2, 30)]
    dither_poly(im, head, "navy", "soot")
    ImageDraw.Draw(im).line(head + [head[0]], fill=C["soot"], width=1)
    # hood shadow and forehead fins
    poly(im, [(24, 2), (144, 2), (138, 16), (30, 16)], "soot")
    for x in (58, 84, 110):
        rect(im, x, 4, 2, 9, "navy")
    # brows (angry slants)
    poly(im, [(22, 22), (62, 31), (62, 36), (22, 29)], "soot")
    poly(im, [(146, 22), (106, 31), (106, 36), (146, 29)], "soot")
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


def pips():
    for name, fill in (("lime", "lime"), ("amber", "amber")):
        im = new(5, 5)
        for x in range(5):
            for y in range(5):
                edge = x in (0, 4) or y in (0, 4)
                put(im, x, y, "soot" if edge else fill)
        save(im, f"assets/ui/icons/ui_pip_{name}_5x5.png")


def rails():
    left = new(88, 270)
    rect(left, 0, 0, 88, 270, "umber")
    right = new(56, 270)
    rect(right, 0, 0, 56, 270, "umber")
    for im, edge in ((left, 86), (right, 0)):
        w = im.width
        if edge == 0:
            rect(im, 0, 0, 1, 270, "black")
            rect(im, 1, 0, 1, 270, "olive")
        else:
            rect(im, edge - 1, 0, 1, 270, "olive")
            rect(im, edge, 0, 2, 270, "black")
        rect(im, 0, 0, w, 1, "black")
        rect(im, 0, 269, w, 1, "black")
        for x in range(w):
            put(im, x, 1, "soot" if x % 2 else "umber")
            put(im, x, 268, "soot" if x % 2 else "umber")
        far = 0 if edge != 0 else w - 1
        rect(im, far, 0, 1, 270, "soot")
        for rx in (far + (3 if far == 0 else -3), edge + (-5 if edge else 5)):
            for ry in (5, 264):
                put(im, rx, ry, "slate")
    rect(left, 0, 0, 1, 270, "soot")
    rect(left, 12, 224, 64, 30, "soot")
    rect(left, 12, 224, 64, 1, "black")
    rect(left, 12, 253, 64, 1, "olive")
    for x in range(16, 74, 5):
        rect(left, x, 228, 2, 22, "navy")
    save(left, "assets/ui/frames/ui_rail_left_88x270.png")
    save(right, "assets/ui/frames/ui_rail_right_56x270.png")


def scrim():
    """A 1-in-4 dither of black laid over the room behind a prompt, so the prompt reads without any alpha blending."""
    im = new(336, 134)
    for y in range(0, 134, 2):
        for x in range(0, 336, 2):
            put(im, x + (y // 2) % 2, y, "black")
    save(im, "assets/ui/frames/ui_scrim_336x134.png")


def card_slot():
    im = new(48, 68)
    for y in range(68):
        for x in range(48):
            inside = 1 <= x <= 46 and 1 <= y <= 66
            if inside and x % 2 == 0 and y % 2 == 0:
                put(im, x, y, "soot")
    for x in range(48):
        for y in (0, 67):
            if (x // 3) % 2 == 0:
                put(im, x, y, "olive")
    for y in range(68):
        for x in (0, 47):
            if (y // 3) % 2 == 0:
                put(im, x, y, "olive")
    for cx, sx in ((0, 1), (47, -1)):
        for cy, sy in ((0, 1), (67, -1)):
            for i in range(4):
                put(im, cx + sx * i, cy, "slate")
                put(im, cx, cy + sy * i, "slate")
    save(im, "assets/ui/frames/ui_card_slot_48x68.png")


def card_cast():
    im = new(50, 72)
    for y in range(3, 72):
        for x in range(2, 50):
            if y < 68 and x < 49:
                continue
            if y == 68 or x == 49:
                put(im, x, y, "black")
            elif y in (69, 70):
                if (x + y) % 2 == 0 and 3 < x < 48:
                    put(im, x, y, "black")
            elif y == 71 and x % 4 == 0 and 5 < x < 46:
                put(im, x, y, "black")
    save(im, "assets/ui/frames/ui_card_cast_50x72.png")


def database_shadow():
    im = new(46, 4)
    rows = ((0, 6, 39, 2), (1, 2, 43, 1), (2, 3, 42, 2), (3, 9, 36, 3))
    for y, xa, xb, mod in rows:
        for x in range(xa, xb + 1):
            if mod == 1 or (x + y) % mod == 0:
                put(im, x, y, "black")
    save(im, "assets/nodes/node_database_shadow_46x4.png")


if __name__ == "__main__":
    room()
    shelf()
    face()
    aura()
    protected_databases()
    ram_pips()
    small_daemons()
    target_plate()
    shield()
    pips()
    rails()
    card_slot()
    scrim()
    card_cast()
    database_shadow()
