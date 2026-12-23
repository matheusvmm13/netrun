"""Tests for tools/art/palette_check.py: the palette gate must fail on any off-palette pixel."""
import json
import struct
import sys
import tempfile
import unittest
import zlib
from pathlib import Path
from unittest.mock import patch

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "art"))
import palette as pal  # noqa: E402
import palette_check as pc  # noqa: E402
from validate_previews import verify  # noqa: E402

LIME = pal.RGB["lime"]
SOOT = pal.RGB["soot"]


def write(path, pixels, size=(4, 4)):
    im = Image.new("RGBA", size, (0, 0, 0, 0))
    for (x, y), px in pixels.items():
        im.putpixel((x, y), px)
    im.save(path, format="PNG")
    return path


def add_chunk(path, kind, data=b""):
    raw = Path(path).read_bytes()
    chunk = struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    pos = raw.index(b"IDAT") - 4
    Path(path).write_bytes(raw[:pos] + chunk + raw[pos:])


class PaletteCheckTest(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())

    def test_clean_image_passes(self):
        p = write(self.tmp / "ok_sprite.png", {(0, 0): LIME + (255,), (1, 0): SOOT + (255,)})
        self.assertEqual(pc.check_png(p), [])

    def test_off_palette_pixel_fails(self):
        p = write(self.tmp / "bad_sprite.png", {(2, 2): (200, 10, 10, 255)})
        errs = pc.check_png(p)
        self.assertTrue(any("off-palette #c80a0a" in e for e in errs), errs)

    def test_one_channel_off_by_one_fails(self):
        r, g, b = LIME
        p = write(self.tmp / "near_sprite.png", {(0, 0): (r, g, b + 1, 255)})
        self.assertTrue(pc.check_png(p))

    def test_semi_transparent_pixel_fails(self):
        p = write(self.tmp / "alpha_sprite.png", {(0, 0): LIME + (128,)})
        self.assertTrue(any("alpha other than 0 or 255" in e for e in pc.check_png(p)))

    def test_color_chunks_fail_and_fix_strips_them(self):
        p = write(self.tmp / "chunk_sprite.png", {(0, 0): LIME + (255,)})
        add_chunk(p, b"sRGB", b"\x00")
        self.assertTrue(any("color chunks" in e for e in pc.check_png(p)))
        self.assertEqual(pc.check_png(p, fix=True), [])
        self.assertEqual(pc.check_png(p), [])

    def test_fix_never_recolors_off_palette_pixels(self):
        p = write(self.tmp / "keep_sprite.png", {(0, 0): (1, 2, 3, 255)})
        self.assertTrue(pc.check_png(p, fix=True))
        self.assertEqual(Image.open(p).getpixel((0, 0)), (1, 2, 3, 255))

    def test_name_must_be_snake_case(self):
        p = write(self.tmp / "BadName.png", {(0, 0): LIME + (255,)})
        self.assertTrue(any("snake_case" in e for e in pc.check_png(p)))

    def test_transparent_pixels_must_be_zeroed(self):
        p = write(self.tmp / "dirty_sprite.png", {(0, 0): (9, 9, 9, 0)})
        self.assertTrue(any("non-zero RGB" in e for e in pc.check_png(p)))

    def test_cli_exit_code(self):
        good = write(self.tmp / "good_sprite.png", {(0, 0): LIME + (255,)})
        bad = write(self.tmp / "evil_sprite.png", {(0, 0): (1, 2, 3, 255)})
        self.assertEqual(pc.main([str(good)]), 0)
        self.assertEqual(pc.main([str(bad)]), 1)

    def combat_path(self, relative):
        path = self.tmp / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        return path

    def test_combat_sheet_requires_four_occupied_frames_and_its_own_palette(self):
        path = self.combat_path("assets/ui/corporations/prism.png")
        pixels = {(x, 0): (9, 9, 24, 255) for x in range(0, 320, 80)}
        with patch.object(pc, "ROOT", self.tmp):
            write(path, pixels, (320, 68))
            self.assertEqual(pc.check_png(path), [])
            write(path, pixels, (320, 67))
            self.assertIn("expected 320x68", pc.check_png(path))
            write(path, {**pixels, (160, 0): (0, 0, 0, 0)}, (320, 68))
            self.assertIn("empty combat frame 3", pc.check_png(path))
            write(path, {**pixels, (12, 0): (9, 9, 25, 255)}, (320, 68))
            self.assertTrue(any("off-palette #090919" in e for e in pc.check_png(path)))

    def test_sheet_rules_do_not_apply_to_icons_or_lookalikes(self):
        for name in ("assets/ui/corporations/aurum.png", "assets/ui/equipment/prism.png"):
            path = write(self.combat_path(name), {(0, 0): (255, 255, 255, 255)}, (320, 68))
            with patch.object(pc, "ROOT", self.tmp):
                self.assertIn("HUD icons must be 24x24", pc.check_png(path))
        outside = self.tmp / "barrier.png"
        outside.write_bytes((ROOT / "assets/ice/barrier.png").read_bytes())
        self.assertTrue(any("off-palette" in e for e in pc.check_png(outside)))

    def test_database_color_alpha_and_metadata_are_restricted(self):
        path = self.combat_path("assets/nodes/database_open.png")
        with patch.object(pc, "ROOT", self.tmp):
            write(path, {(0, 0): (82, 234, 204, 255)}, (32, 31))
            add_chunk(path, b"sRGB", b"\x00")
            self.assertEqual(pc.check_png(path), [])
            add_chunk(path, b"gAMA", struct.pack(">I", 45455))
            self.assertTrue(any("gAMA" in e for e in pc.check_png(path)))
            write(path, {(0, 0): (82, 234, 204, 128)}, (32, 31))
            self.assertTrue(any("alpha other" in e for e in pc.check_png(path)))
            write(path, {(0, 0): (255, 89, 132, 255)}, (32, 31))
            self.assertTrue(any("off-palette" in e for e in pc.check_png(path)))

    def test_approved_rasters_check_decoded_samples_even_with_fix(self):
        for name, (size, mode, _) in pc.APPROVED_RASTERS.items():
            path = self.combat_path(name)
            with Image.open(ROOT / name) as original:
                samples = original.tobytes()
            with patch.object(pc, "ROOT", self.tmp):
                Image.frombytes(mode, size, samples).save(path, compress_level=9)
                self.assertEqual(pc.check_png(path), [])
                changed = samples[:-1] + bytes([samples[-1] ^ 1])
                Image.frombytes(mode, size, changed).save(path, compress_level=9)
                before = path.read_bytes()
                self.assertTrue(any("approved pixels changed" in e for e in pc.check_png(path, fix=True)))
                self.assertEqual(path.read_bytes(), before)

    def test_missing_combat_asset_fails_default_scan(self):
        with patch.object(pc, "ROOT", self.tmp), patch.object(pc, "check_palette_files", return_value=[]):
            with patch("builtins.print") as output:
                self.assertEqual(pc.main([]), 1)
                output.assert_any_call("FAIL assets/ice/barrier.png: missing combat asset")

    def test_repository_art_is_on_palette(self):
        self.assertEqual(pc.main([]), 0)

    def test_only_exact_measured_edges_can_blend_in_a_preview(self):
        path = self.tmp / "sample_480x270.png"
        art = Image.new("RGBA", (2, 1), SOOT + (255,))
        color, black, white = art.copy(), art.copy(), art.copy()
        blended = tuple((a + b) // 2 for a, b in zip(SOOT, LIME)) + (255,)
        color.putpixel((0, 0), blended)
        black.putpixel((0, 0), tuple(c // 2 for c in SOOT) + (255,))
        white.putpixel((0, 0), tuple(c // 2 + 128 for c in SOOT) + (255,))
        manifest = self.tmp / "glyph_edges.json"
        manifest.write_text(json.dumps({path.name: verify(color, art, black, white)}))
        color.save(path)
        self.assertTrue(pc.check_png(path), "no exception for a matching name outside style-bible")
        with patch.object(pc, "PREVIEWS", self.tmp), patch.object(pc, "EDGE_MANIFEST", manifest):
            self.assertEqual(pc.check_png(path), [])
            color.putpixel((1, 0), blended)
            color.save(path)
            self.assertTrue(pc.check_png(path, fix=True))
            with self.assertRaisesRegex(ValueError, "outside a glyph edge"):
                verify(color, art, black, white)
            art.putpixel((0, 0), blended)
            with self.assertRaisesRegex(ValueError, "off-palette art"):
                verify(color, art, black, white)

    def test_palette_files_match_generated_palette_gd(self):
        self.assertEqual(pc.check_palette_files(), [])

    def test_code_scan_finds_no_new_color_literals(self):
        self.assertEqual(pc.check_code(), {})


if __name__ == "__main__":
    unittest.main()
