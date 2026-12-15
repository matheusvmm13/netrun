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
            for col in range(13):
                face = cell(large, col, row, W, H)
                self.assertEqual(count_not(face, (4, 22, 44, 46), BONE), 0, f"center not blank at {col},{row}")
                self.assertEqual(count_not(face, (18, 4, 36, 22), BONE), 0, f"top band not blank at {col},{row}")
                self.assertGreater(count_not(face, (4, 4, 18, 22), BONE), 25, f"top-left mark missing at {col},{row}")
                self.assertGreater(count_not(face, (30, 46, 44, 64), BONE), 25, f"bottom-right mark missing at {col},{row}")
                small = cell(mini, col, row, MW, MH)
                self.assertEqual(count_not(small, (3, 17, 29, 29), BONE), 0, f"mini center not blank at {col},{row}")
                self.assertGreater(count_not(small, (3, 1, 13, 16), BONE), 10, f"mini corner mark missing at {col},{row}")

    def test_regular_faces_differ_by_rank_and_suit(self):
        large = Image.open(CARDS / "cards_regular_48x68.png").convert("RGBA")
        faces = {cell(large, c, r, W, H).tobytes() for r in range(4) for c in range(13)}
        self.assertEqual(len(faces), 52)


class SpecialCards(unittest.TestCase):
    def test_every_special_face_has_a_center_emblem_and_corner_marks(self):
        large = Image.open(CARDS / "cards_special_48x68.png").convert("RGBA")
        mini = Image.open(CARDS / "cards_special_mini_32x45.png").convert("RGBA")
        for col in range(10):
            face = cell(large, col, 0, W, H)
            self.assertGreater(count_not(face, (10, 20, 38, 48), BONE), 400, f"emblem missing on special {col}")
            self.assertGreater(count_not(face, (4, 4, 18, 22), BONE), 25)
            self.assertGreater(count_not(face, (30, 46, 44, 64), BONE), 25)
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
