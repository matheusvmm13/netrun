#!/usr/bin/env python3
"""In-PC room, protection, rails and card shadows. The deck and Database base are original Midnight Exchange sprites."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import palette as pal  # noqa: E402
from build_cards import new, put, rect, shape_mask  # noqa: E402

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


def protected_database():
    im = Image.open(ROOT / "assets/nodes/node_database_32x31.png").convert("RGBA")
    swap = {C["lime"]: C["teal"], C["gold"]: C["rose"], C["sage"]: C["frost"]}
    for y in range(im.height):
        for x in range(im.width):
            pixel = im.getpixel((x, y))
            im.putpixel((x, y), swap.get(pixel, pixel))
    save(im, "assets/nodes/node_database_ice_32x31.png")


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
    for name, rim in (("common", "sage"), ("uncommon", "teal"), ("empty", "navy")):
        im = new(22, 22)
        cut(im, 0, 0, 22, 22, rim, 3)
        cut(im, 1, 1, 20, 20, "soot" if name == "empty" else "violet", 2)
        save(im, f"assets/ui/frames/ui_slot_{name}_22x22.png")


def small_daemons():
    """16x16 daemon chips: the 32x32 art halved with nearest-neighbor sampling (still palette-only)."""
    for letter in "abc":
        im = Image.open(ROOT / f"assets/daemons/daemon_chip_{letter}_32x32.png").convert("RGBA")
        out = new(16, 16)
        for y in range(16):
            for x in range(16):
                out.putpixel((x, y), im.getpixel((x * 2 + 1, y * 2 + 1)))
        save(out, f"assets/daemons/daemon_chip_{letter}_16x16.png")


def cut(im, x, y, w, h, color, notch=2):
    for row in range(h):
        inset = max(0, notch - min(row, h - row - 1))
        rect(im, x + inset, y + row, w - 2 * inset, 1, color)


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


def actions():
    # Compact version of the wide buttons: same cut, lip, shadow, icon and inset count.
    for name, face, rim, shadow in (("run", "lime", "bone", "olive"), ("discard", "amber", "gold", "umber")):
        sheet = new(52, 4 * 26)
        for state in range(4):  # normal, hover, pressed, disabled
            color = [face, rim, face, "slate"][state]
            y = state * 26
            cut(sheet, 0, y, 52, 26, shadow if state != 3 else "navy", 4)
            cut(sheet, 0, y, 52, 26 if state == 2 else 24, color, 3)
            rect(sheet, 3, y, 46, 1, [rim, "frost", shadow, "sage"][state])
            # Center icon and count together, leaving the full width above for the action.
            cut(sheet, 12, y + 12, 28, 11, "soot")
            ink = face if name == "run" else rim
            if name == "run":
                for x in (16, 20):
                    poly(sheet, [(x, y+14), (x+1, y+14), (x+4, y+17), (x+1, y+20),
                                 (x, y+20), (x+3, y+17)], ink)
            else:
                rect(sheet, 17, y+15, 7, 1, ink)
                rect(sheet, 19, y+14, 3, 1, ink)
                rect(sheet, 18, y+17, 5, 4, ink)
                for x in (19, 21):
                    rect(sheet, x, y+17, 1, 3, "soot")
        save(sheet, f"assets/ui/buttons/ui_{name}_52x26_4f.png")


def rails():
    left = new(88, 270)
    right = new(56, 270)
    for im, rules in ((left, (41, 96, 129, 188)), (right, (23, 118, 187))):
        width = im.width
        rect(im, 0, 0, width, 270, "black")
        cut(im, 0, 0, width - 1, 270, "soot", 7)
        for y in range(270):
            inset = max(0, 7 - min(y, 269-y), min(4, 35 - abs(225-y)))
            x = width - 2 - inset
            rect(im, x, y, width-x, 1, "black")
            put(im, x, y, "slate")
        for y in rules:
            rect(im, 7, y, width-16, 1, "navy")
            for x in (6, width-10):
                rect(im, x, y-1, 2, 3, "slate")
    right = right.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    for x in range(12, 72, 5):
        rect(left, x, 222, 2, 22, "navy")
    plate = new(64, 16)
    cut(plate, 0, 0, 64, 16, "slate")
    cut(plate, 1, 1, 62, 14, "soot", 1)
    save(plate, "assets/ui/frames/ui_database_plate_64x16.png")
    save(left, "assets/ui/frames/ui_rail_left_88x270.png")
    save(right, "assets/ui/frames/ui_rail_right_56x270.png")


def hand_plates():
    # These are separate StyleBoxTexture faces, not part of the static score rail.
    solid = new(80, 46)
    cut(solid, 2, 7, 76, 32, "navy", 4)
    save(solid, "assets/ui/frames/ui_hand_solid_80x46.png")

    strong = new(80, 46)
    cut(strong, 1, 4, 78, 38, "teal", 5)
    cut(strong, 3, 5, 74, 36, "navy", 4)
    cut(strong, 4, 6, 72, 34, "teal", 3)
    for x, y in ((8, 4), (50, 41)):
        rect(strong, x, y, 22, 1, "frost")
    save(strong, "assets/ui/frames/ui_hand_strong_80x46.png")

    # A stepped halo and glints give a bright hit without additive light or partial alpha.
    critical = new(80, 46)
    for y in range(46):
        for x in range(80):
            dx, dy = min(x, 79-x), min(y, 45-y)
            if (x + y) % 2 == 0 and dx + dy > 5:
                put(critical, x, y, "rose" if min(dx, dy) > 0 else "magenta")
    for inset, color in enumerate(("crimson", "amber", "gold", "bone", "gold"), 2):
        cut(critical, inset, inset, 80 - 2*inset, 46 - 2*inset, color, 8 - inset)
    for x, y in ((10, 5), (69, 40)):
        rect(critical, x - 5, y, 11, 1, "frost")
        rect(critical, x, y - 4, 1, 9, "frost")
        rect(critical, x - 1, y - 1, 3, 3, "frost")
    for x in (0, 1, 2):
        line(critical, (55 + 4*x, 8), (58 + 4*x, 5), "amber")
        line(critical, (21 - 4*x, 40), (24 - 4*x, 37), "amber")
    save(critical, "assets/ui/frames/ui_hand_critical_80x46.png")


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


def selection():
    # The teal lip follows the card contour and extends into a pointer below each pick.
    im = new(50, 76)
    for y, row in enumerate(shape_mask(48, 68, 2)):
        for x, inside in enumerate(row):
            if inside:
                rect(im, x, y, 3, 4, "teal")
    poly(im, [(17, 70), (22, 75), (27, 75), (32, 70)], "teal")
    rect(im, 7, 70, 36, 1, "frost")
    save(im, "assets/ui/frames/ui_selected_50x76.png")


def card_cast():
    im = new(50, 72)
    for y in range(3, 72):
        for x in range(2, 50):
            if y < 68 and x < 49 or min(49 - x, x - 2) + min(y - 3, 71 - y) < 6:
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
    protected_database()
    ram_pips()
    small_daemons()
    shield()
    actions()
    rails()
    hand_plates()
    card_slot()
    selection()
    scrim()
    card_cast()
    database_shadow()
