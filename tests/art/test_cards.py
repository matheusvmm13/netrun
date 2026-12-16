"""Card art rules: regular faces carry corner marks only, special faces add a central emblem."""
import sys
import unittest
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "art"))
import palette as pal  # noqa: E402

CARDS = ROOT / "assets" / "cards"
BONE = pal.RGBA["bone"]
W, H, MW, MH = 48, 68, 32, 45


def cell(sheet, col, row, w, h):
    return sheet.crop((col * w, row * h, (col + 1) * w, (row + 1) * h))


def count_not(im, box, color):
    px = im.load()
    x0, y0, x1, y1 = box
    return sum(1 for y in range(y0, y1) for x in range(x0, x1) if px[x, y] != color)


class RegularCards(unittest.TestCase):
    def test_every_regular_face_has_a_blank_center_and_both_corner_marks(self):
        large = Image.open(CARDS / "cards_regular_48x68.png").convert("RGBA")
        mini = Image.open(CARDS / "cards_regular_mini_32x45.png").convert("RGBA")
        for row in range(4):
            face = cell(large, 0, row, W, H)
            self.assertEqual(count_not(face, (4, 22, 44, 46), BONE), 0)
            self.assertEqual(count_not(face, (5, 4, 36, 15), BONE), 0, "rank must not be baked in")
            self.assertGreaterEqual(count_not(face, (5, 15, 12, 22), BONE), 25)
            self.assertGreaterEqual(count_not(face, (36, 46, 43, 53), BONE), 25)
            small = cell(mini, 0, row, MW, MH)
            self.assertEqual(count_not(small, (3, 17, 29, 29), BONE), 0)
            self.assertGreater(count_not(small, (4, 11, 9, 16), BONE), 10)

    def test_regular_faces_are_shared_by_suit(self):
        large = Image.open(CARDS / "cards_regular_48x68.png").convert("RGBA")
        self.assertEqual(large.size, (W, 4 * H))
        self.assertEqual(len({cell(large, 0, r, W, H).tobytes() for r in range(4)}), 4)

    def test_rounded_silhouette_is_transparent_at_all_four_corners(self):
        for kind in ("regular", "special"):
            for w, h, prefix, curve in ((W, H, "", [6, 4, 2, 2, 1, 1]), (MW, MH, "mini_", [4, 2, 1, 1])):
                sheet = Image.open(CARDS / f"cards_{kind}_{prefix}{w}x{h}.png")
                for row in range(sheet.height // h):
                    for col in range(sheet.width // w):
                        face = cell(sheet, col, row, w, h)
                        for y, inset in enumerate(curve):
                            for yy in (y, h-1-y):
                                for x in range(inset + 1):
                                    for xx in (x, w-1-x):
                                        self.assertEqual(face.getpixel((xx, yy))[3], 0 if x < inset else 255)


class SpecialCards(unittest.TestCase):
    def test_every_special_face_has_a_center_emblem_and_corner_marks(self):
        large = Image.open(CARDS / "cards_special_48x68.png").convert("RGBA")
        mini = Image.open(CARDS / "cards_special_mini_32x45.png").convert("RGBA")
        for col in range(10):
            face = cell(large, col, 0, W, H)
            self.assertGreater(count_not(face, (10, 20, 38, 48), BONE), 400, f"emblem missing on special {col}")
            self.assertGreaterEqual(count_not(face, (5, 15, 12, 22), BONE), 25)
            self.assertGreaterEqual(count_not(face, (36, 46, 43, 53), BONE), 25)
            small = cell(mini, col, 0, MW, MH)
            self.assertGreater(count_not(small, (7, 14, 25, 32), BONE), 150, f"mini emblem missing on special {col}")

    def test_rarity_has_a_cue_beyond_color(self):
        large = Image.open(CARDS / "cards_special_48x68.png").convert("RGBA")
        # specials 0-3 common, 4-7 uncommon, 8-9 rare; rays sit just outside the emblem plate
        def rays(col):
            face = cell(large, col, 0, W, H)
            return count_not(face, (22, 16, 26, 20), BONE) + count_not(face, (22, 48, 26, 52), BONE)
        self.assertEqual(rays(0), 0)
        self.assertGreater(rays(4), 0)
        self.assertGreater(rays(8), 0)
        rare = cell(large, 8, 0, W, H).load()
        self.assertEqual(rare[22, 3], pal.RGBA["crimson"])


if __name__ == "__main__":
    unittest.main()
