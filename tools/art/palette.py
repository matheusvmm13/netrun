"""The locked 17-color NETRUN palette: names, hex values and helpers shared by every art tool."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HEX_FILE = ROOT / "art" / "palette" / "netrun-evangelion17.hex"

# Canonical names (ui-art-direction.md section 2.1). The .hex file is the source of truth for values.
NAMES = {
    "cbd8f6": "frost", "cfc9b3": "bone", "8cc54f": "lime", "a3b49e": "sage", "caa857": "gold",
    "64a6ae": "teal", "be8833": "amber", "65708d": "slate", "ab555c": "rose", "ba2f4a": "crimson",
    "66348f": "violet", "831961": "magenta", "343624": "olive", "252246": "navy", "271c15": "umber",
    "140e0b": "soot", "000000": "black",
}


def read_hex(path=HEX_FILE):
    """Hex values (lowercase, no #) in file order."""
    lines = [ln.strip().lower().lstrip("#") for ln in Path(path).read_text().splitlines()]
    return [ln for ln in lines if ln]


def _rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


HEX = read_hex()
RGB = {NAMES[h]: _rgb(h) for h in HEX}
RGBA = {n: c + (255,) for n, c in RGB.items()}
RGB_SET = set(RGB.values())
NAME_OF = {c: n for n, c in RGB.items()}
TRANSPARENT = (0, 0, 0, 0)


def srgb_to_lab(rgb):
    def lin(v):
        v /= 255.0
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4

    r, g, b = (lin(v) for v in rgb)
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883

    def f(t):
        return t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116

    fx, fy, fz = f(x), f(y), f(z)
    return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz))


LAB = {c: srgb_to_lab(c) for c in RGB_SET}


def nearest(rgb):
    """Nearest palette color in CIELAB."""
    lab = srgb_to_lab(rgb)
    return min(RGB_SET, key=lambda c: sum((a - b) ** 2 for a, b in zip(LAB[c], lab)))
