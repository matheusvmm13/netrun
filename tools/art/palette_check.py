#!/usr/bin/env python3
"""Palette gate: fails (exit 1) on any off-palette pixel or color literal except proven preview glyph edges.

usage: palette_check.py [--fix] [--code] [paths...]

Without paths it checks every PNG under assets/ and art/ (art/concepts is exempt: raw concept output).
Default sprites use the 17-color palette and binary alpha. HUD icons use ENDESGA 32.
See docs/art-direction.md for the combat sheets, node palettes and approved full-color layers.
--fix normalizes transparent pixels and strips unsupported color chunks on ordinary sprites.
--code also scans src/, art_preview/ and assets/ text resources for color literals that are not palette colors.
"""
import argparse
import hashlib
import json
import re
import struct
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import palette as pal  # noqa: E402

ROOT = pal.ROOT
NAME_RE = re.compile(r"^[a-z0-9]+(_[a-z0-9]+)*\.png$")
BAD_CHUNKS = {b"gAMA", b"iCCP", b"sRGB", b"cHRM"}
SPRITE_MAX = 64 * 1024
SHEET_MAX = 512 * 1024
EXEMPT_DIRS = ("art/concepts",)
CODE_ROOTS = ("src", "art_preview", "assets")
CODE_EXTS = {".gd", ".tscn", ".tres", ".gdshader"}
CODE_BASELINE = ROOT / "art" / "palette" / "code_baseline.txt"
GENERATED_PALETTE_GD = "src/ui/palette.gd"
DEMO_PALETTE_GD = "src/ui/demo_palette.gd"
# Dead Signal keeps its own palette beside its views.
DS_PALETTE_GD = "src/dead_signal/view/ds_palette.gd"
DEMO_RGB_SET = set()  # filled lazily from demo_palette.gd
PREVIEWS = ROOT / "art" / "style-bible"
EDGE_MANIFEST = PREVIEWS / "glyph_edges.json"


def rel(p):
    try:
        return str(Path(p).resolve().relative_to(ROOT))
    except ValueError:
        return str(p)


# Only the standard sRGB intent and matching chromaticities are supported on combat exports.
COMBAT_CHUNKS = {
    b"sRGB": b"\x00",
    b"cHRM": struct.pack(">8I", 31270, 32900, 64000, 33000, 30000, 60000, 15000, 6000),
}


def png_chunks(path, combat=False):
    data = Path(path).read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        return None, None
    pos, chunks, ihdr = 8, [], None
    while pos + 8 <= len(data):
        length, kind = struct.unpack(">I4s", data[pos:pos + 8])
        if kind == b"IHDR":
            ihdr = struct.unpack(">IIBBBBB", data[pos + 8:pos + 8 + 13])
        payload = data[pos + 8:pos + 8 + length]
        if not combat or COMBAT_CHUNKS.get(kind) != payload:
            chunks.append(kind)
        pos += 12 + length
    return chunks, ihdr


def edge_record(x, y, r, g, b):
    return struct.pack(">IIBBB", x, y, r, g, b)


# ENDESGA 32, https://lospec.com/palette-list/endesga-32
HUD_RGB = {tuple(bytes.fromhex(value)) for value in """
be4a2f d77643 ead4aa e4a672 b86f50 733e39 3e2731 a22633
e43b44 f77622 feae34 fee761 63c74d 3e8948 265c42 193c3e
124e89 0099db 2ce8f5 ffffff c0cbdc 8b9bb4 5a6988 3a4466
262b44 181425 ff0044 68386c b55088 f6757a e8b796 c28569
""".split()}


# Exact project paths keep character sheets separate from the 24x24 logo icons.
# Each character has four 80x68 Trace states, ordered left to right.
SHEET_PALETTES = {
    "assets/ui/corporations/culture.png":
        "090918 0b292a 123b31 193754 1b1730 207451 383050 50efc7 635583 8bec56 a1fdb1 b39b90 ece2ca ff405e",
    "assets/ui/corporations/mirror.png":
        "090918 1b1730 383050 611d52 635583 9685af b39b90 bd8054 c82a71 ece2ca ff405e ff69ac ffb5d8 fff7e2",
    "assets/ui/corporations/night_auditor.png":
        "090918 1b1730 383050 635583 763241 9685af ad5a27 b39b90 e18a28 ece2ca ff364f ff7580 ffac31 ffec90 fff6d5",
    "assets/ui/corporations/prism.png":
        "090918 0c1929 193754 1b1730 247488 383050 50efc7 635583 763241 9685af b39b90 bcfff0 ece2ca ff405e",
}
NODE_PALETTES = {
    "assets/nodes/database_guarded.png": "090918 100e21 393051 551d42 eee5d9 ff5984 ffcb77 fff0d5",
    "assets/nodes/database_offline.png": "111222 1a1b30 313052 373752 414362",
    "assets/nodes/database_open.png": "090918 393051 52eacc 9e91ba eee5d9 ffb33d",
}

# SHA-256 of decoded row-major samples, including every alpha byte on the room layers.
# No color tolerance, arbitrary gradients or directory-wide opt-outs.
APPROVED_RASTERS = {
    "assets/bg/network_fan.png": ((384, 32), "RGBA", "ac3be6629f13d557b58e5547b6b0d692dc235025b69eb0d904d4848d7af8acd0"),
    "assets/bg/network_frame.png": ((640, 142), "RGBA", "14481d5bd917065ac65367afa05b3007a66e238a521038ca0bce8b1add6c78a6"),
    "assets/bg/network_grid.png": ((410, 90), "RGBA", "5dadfbd3cd9cff188eaed1d35efda27dc35c7af8212ba30cfec869f4424257b0"),
    "assets/ice/tripwire.png": ((96, 96), "RGB", "6f86bc400ee64048a256ec8ccf7f75bfe05923808a7d3d1f564623245baf3034"),
    "assets/ice/sentry.png": ((96, 96), "RGB", "a2917555c806694c752864177fb3a9feb83b08a696f119522f971b28bcdba08d"),
    "assets/ice/tarpit.png": ((96, 96), "RGB", "1ef740b3b8f533294596e983ca8f162a018ef145ba0e3df2ece45bde647ba04e"),
    "assets/ice/barrier.png": ((96, 96), "RGB", "297671f728ef6b9b383b14d00d5083eaa8881e76125d020a6587df3c9a241d91"),
    "assets/ice/wraith.png": ((96, 96), "RGB", "e1b173460bda1d3728f3271d6656df269118f5ad725339f3cb04895edafbff7b"),
}


def check_png(path, fix=False):
    key = rel(path)
    raster = APPROVED_RASTERS.get(key)
    colors = SHEET_PALETTES.get(key) or NODE_PALETTES.get(key)
    hud_icon = not colors and Path(path).resolve().parent in (ROOT / "assets/ui/equipment", ROOT / "assets/ui/corporations")
    allowed = HUD_RGB if hud_icon else pal.RGB_SET
    if colors:
        allowed = {tuple(bytes.fromhex(value)) for value in colors.split()}
    # Tint-only atlas. RGB is supplied by ProtocolFace at runtime.
    if Path(path).resolve() in (ROOT / "assets/ui/cards/indexed_card.png", ROOT / "assets/ui/cards/badges.png"):
        allowed = {(255, 255, 255)}
    errors = []
    name = Path(path).name
    if not NAME_RE.match(name):
        errors.append("name is not snake_case .png")
    size = Path(path).stat().st_size
    sheet = bool(re.search(r"(sheet|cards_|_480x270|preview|gallery|mockup)", name)) or "style-bible" in str(path)
    cap = SHEET_MAX if sheet else SPRITE_MAX
    if size > cap:
        errors.append(f"file is {size} bytes, over the {cap} byte cap")
    chunks, ihdr = png_chunks(path, combat=bool(colors or raster))
    if chunks is None or ihdr is None:
        return errors + ["not a PNG file"]
    bad = sorted({c.decode() for c in chunks if c in BAD_CHUNKS})
    needs_fix = bool(bad)
    if bad:
        errors.append("has color chunks " + ",".join(bad))
    _, _, depth, ctype, _, _, interlace = ihdr
    mode = raster[1] if raster else "RGBA"
    if depth != 8 or ctype != (2 if mode == "RGB" else 6):
        errors.append(f"not 8-bit {mode} (depth {depth}, color type {ctype})")
    if interlace:
        errors.append("is interlaced")
    if raster or colors:
        if b"tRNS" in chunks or b"acTL" in chunks:
            errors.append("unexpected transparency key or embedded animation")
        if raster:
            expected_size = raster[0]
        else:
            expected_size = (320, 68) if key in SHEET_PALETTES else (32, 31)
        if ihdr[:2] != expected_size:
            return errors + ["expected %dx%d" % expected_size]
        if errors:
            return errors
    with Image.open(path) as source:
        if raster:
            if hashlib.sha256(source.tobytes()).hexdigest() != raster[2]:
                errors.append("approved pixels changed: review the combat export before updating its digest")
            return errors
        im = source.convert("RGBA")
    if colors:
        alpha = im.getchannel("A")
        width = 80 if key in SHEET_PALETTES else im.width
        for x in range(0, im.width, width):
            if not alpha.crop((x, 0, x + width, im.height)).getbbox():
                errors.append(f"empty combat frame {x // width + 1}")
    px = im.load()
    w, h = im.size
    if hud_icon and (w, h) != (24, 24):
        errors.append("HUD icons must be 24x24")
    # No rectangle masks or color tolerance. Only exact coordinates AND RGB values
    # measured by the four-pass renderer in this specific preview can match.
    expected = None
    if Path(path).resolve().parent == PREVIEWS and EDGE_MANIFEST.exists():
        expected = json.loads(EDGE_MANIFEST.read_text()).get(name)
    edges = hashlib.sha256()
    off, alpha_bad, dirty = {}, 0, 0
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                if (r, g, b) != (0, 0, 0):
                    dirty += 1
                    px[x, y] = (0, 0, 0, 0)
            elif a != 255:
                alpha_bad += 1
            elif (r, g, b) not in allowed:
                if expected:
                    edges.update(edge_record(x, y, r, g, b))
                key = "%02x%02x%02x" % (r, g, b)
                if key not in off:
                    off[key] = [0, (x, y)]
                off[key][0] += 1
    if expected and edges.hexdigest() == expected:
        off.clear()
    elif expected:
        errors.append("glyph edges changed: re-render and validate the preview")
    for key, (n, at) in sorted(off.items(), key=lambda kv: -kv[1][0])[:6]:
        errors.append(f"off-palette #{key} x{n}, first at {at}")
    if len(off) > 6:
        errors.append(f"... and {len(off) - 6} more off-palette colors")
    if alpha_bad:
        errors.append(f"{alpha_bad} pixels with alpha other than 0 or 255")
    if dirty:
        errors.append(f"{dirty} transparent pixels with non-zero RGB")
        needs_fix = True
    if fix and needs_fix and not off and not alpha_bad:
        im.save(path, format="PNG", optimize=True)
        errors = [e for e in errors if not (e.startswith("has color chunks") or "transparent pixels" in e)]
    return errors


def load_baseline():
    if not CODE_BASELINE.exists():
        return set()
    return {ln.strip() for ln in CODE_BASELINE.read_text().splitlines() if ln.strip() and not ln.startswith("#")}


COLOR_CALL = re.compile(r"Color\(\s*([-\d.eE+]+)\s*,\s*([-\d.eE+]+)\s*,\s*([-\d.eE+]+)\s*(?:,\s*([-\d.eE+]+)\s*)?\)")
HEX_LIT = re.compile(r"(?<![\w&])#(?:[0-9a-fA-F]{8}|[0-9a-fA-F]{6})\b")
GD_LIT = re.compile(r"\bColor8?\s*\(|\bColor\.[A-Z_]+\b|\bColor\(\s*\"")



def load_demo_rgb_set():
    global DEMO_RGB_SET
    if DEMO_RGB_SET:
        return DEMO_RGB_SET
    out = set()
    text = "".join((ROOT / p).read_text() for p in (DEMO_PALETTE_GD, DS_PALETTE_GD) if (ROOT / p).exists())
    for m in re.finditer(r'Color\("([0-9a-fA-F]{6})"\)', text):
        h = m.group(1).lower()
        out.add((int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)))
    DEMO_RGB_SET = out
    return DEMO_RGB_SET


def allowed_rgb():
    return pal.RGB_SET | load_demo_rgb_set()


def check_code_file(path):
    errors = []
    text = path.read_text(errors="replace")
    suffix = path.suffix
    if suffix in (".tscn", ".tres"):
        for m in COLOR_CALL.finditer(text):
            r, g, b = (round(float(m.group(i)) * 255) for i in (1, 2, 3))
            a = float(m.group(4)) if m.group(4) is not None else 1.0
            if a == 0.0 and (r, g, b) == (0, 0, 0):
                continue
            allowed = allowed_rgb()
            if (r, g, b) not in allowed:
                errors.append("off-palette color %s (#%02x%02x%02x)" % (m.group(0), r, g, b))
            elif a != 1.0 and a != 0.0 and (r, g, b) not in load_demo_rgb_set():
                errors.append(f"semi-transparent color {m.group(0)}")
        demo_hex = {("%02x%02x%02x" % rgb) for rgb in load_demo_rgb_set()}
        for m in HEX_LIT.finditer(text):
            key = m.group(0)[1:7].lower()
            if key not in pal.NAMES and key not in demo_hex:
                errors.append(f"off-palette hex literal {m.group(0)}")
    elif suffix == ".gd":
        for n, line in enumerate(text.splitlines(), 1):
            code = line.split("#", 1)[0] if not HEX_LIT.search(line) else line
            if "DemoPalette." in code or "Palette." in code:
                # Allow Color(DemoPalette.X, a) / Palette.* usage; still reject raw RGB/hex.
                if COLOR_CALL.search(code) and "DemoPalette." not in code and "Palette." not in code:
                    errors.append(f"line {n}: color literal (use Palette.* or DemoPalette.*): {line.strip()[:80]}")
                elif HEX_LIT.search(line) and "DemoPalette." not in line and "Palette." not in line:
                    errors.append(f"line {n}: color literal (use Palette.* or DemoPalette.*): {line.strip()[:80]}")
                continue
            if GD_LIT.search(code) or HEX_LIT.search(line):
                errors.append(f"line {n}: color literal (use Palette.* or DemoPalette.*): {line.strip()[:80]}")
    elif suffix == ".gdshader":
        for m in HEX_LIT.finditer(text):
            errors.append(f"hex color literal {m.group(0)}")
    return errors


def check_code():
    baseline = load_baseline()
    results = {}
    for root in CODE_ROOTS:
        base = ROOT / root
        if not base.exists():
            continue
        for p in sorted(base.rglob("*")):
            if p.suffix not in CODE_EXTS or not p.is_file():
                continue
            r = rel(p)
            if r in (GENERATED_PALETTE_GD, DEMO_PALETTE_GD, DS_PALETTE_GD) or r in baseline:
                continue
            errs = check_code_file(p)
            if errs:
                results[r] = errs
    return results


def check_palette_files():
    errors = []
    hexes = pal.read_hex()
    if len(hexes) != 17 or len(set(hexes)) != 17:
        errors.append("palette .hex must hold 17 distinct colors")
    for h in hexes:
        if h not in pal.NAMES:
            errors.append(f"palette color {h} has no canonical name")
    gen = ROOT / "tools" / "art" / "gen_palette_gd.py"
    if gen.exists():
        import subprocess
        r = subprocess.run([sys.executable, str(gen), "--check"], capture_output=True, text=True)
        if r.returncode != 0:
            errors.append("src/ui/palette.gd is stale: run tools/art/gen_palette_gd.py")
    return errors


def default_images():
    out = []
    for base in ("assets", "art"):
        for p in sorted((ROOT / base).rglob("*.png")):
            r = rel(p)
            if any(r.startswith(e) for e in EXEMPT_DIRS):
                continue
            out.append(p)
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("paths", nargs="*")
    ap.add_argument("--fix", action="store_true")
    ap.add_argument("--code", action="store_true")
    args = ap.parse_args(argv)

    failed = 0
    files = []
    for p in args.paths:
        p = Path(p)
        files.extend(sorted(p.rglob("*.png")) if p.is_dir() else [p])
    if not args.paths:
        files = default_images()
        for key in sorted(SHEET_PALETTES.keys() | NODE_PALETTES.keys() | APPROVED_RASTERS.keys()):
            if not (ROOT / key).is_file():
                failed += 1
                print(f"FAIL {key}: missing combat asset")
    for p in files:
        errs = check_png(p, fix=args.fix)
        if errs:
            failed += 1
            print(f"FAIL {rel(p)}")
            for e in errs:
                print(f"     {e}")
    pal_errs = check_palette_files() if not args.paths or args.code else []
    for e in pal_errs:
        failed += 1
        print(f"FAIL palette: {e}")
    if args.code:
        for r, errs in check_code().items():
            failed += 1
            print(f"FAIL {r}")
            for e in errs[:8]:
                print(f"     {e}")
    print(f"palette_check: {len(files)} images checked, {failed} failing")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
