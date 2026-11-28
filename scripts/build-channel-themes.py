"""Rebuild the small 32-bit TGA used by the TinyUI channel bar (standard library only)."""
from pathlib import Path
import struct

SIDE = 128
TILE = 32
PITCH = 36
GUTTER = 2
SAMPLES = 4
OUTPUT = Path(__file__).resolve().parents[1] / "TinyUI/ChannelBar/Themes.tga"


def rounded(x, y, left, top, right, bottom, radius):
    if not (left <= x <= right and top <= y <= bottom):
        return False
    dx = x - min(max(x, left + radius), right - radius)
    dy = y - min(max(y, top + radius), bottom - radius)
    return dx * dx + dy * dy <= radius * radius


def chamfer(x, y, inset, top, bottom, cut):
    return (inset <= x <= 16 - inset and top <= y <= bottom
            and min(x - inset, 16 - inset - x) + y - top >= cut)


def sample(style, x, y):
    if style in ("group", "focus"):
        focus = style == "focus"
        left, top, bottom = (0.3, 1.2, 15.0) if focus else (0.0, 0.9, 15.4)
        right, radius = 16 - left, 3.8 if focus else 4.2
        if not rounded(x, y, left, top, right, bottom, radius):
            return 0, 0, 0, 0
        if not rounded(x, y, left + 0.75, top + 0.75, right - 0.75, bottom - 0.75, radius - 0.75):
            return (255, 255, 255, 166) if focus else (166, 167, 146, 84)
        if top + 0.75 <= y < top + 1.25 and 4 <= x <= 12:
            return (255, 255, 255, 85) if focus else (91, 95, 83, 150)
        return (255, 255, 255, 48) if focus else (18, 23, 25, 159)

    active, hover = style == "tab-active", style == "tab-hover"
    top, bottom = (0.5, 15.7) if active else (2.5, 15.1)
    if not chamfer(x, y, 0.1, top, bottom, 3.0):
        return 0, 0, 0, 0
    if not chamfer(x, y, 0.9, top + 0.85, bottom - 0.9, 2.6):
        return (200, 163, 106, 253) if active else (137, 115, 84, 150 if hover else 85)
    if not active:
        return 39, 35, 32, 180 if hover else 145
    if 1.7 < y < 2.4 and 4.8 < x < 11.2:
        return 218, 184, 130, 226
    if bottom - 1.7 < y < bottom - 0.9:
        return 127, 99, 64, 236
    t = min(1, max(0, (y - top) / (bottom - top)))
    return round(94 - 31*t), round(74 - 25*t), round(46 - 14*t), 245


def build():
    data = bytearray(SIDE * SIDE * 4)
    for index, style in enumerate(("group", "focus", "tab", "tab-hover", "tab-active")):
        origin_x = (index % 3) * PITCH + GUTTER
        origin_y = (index // 3) * PITCH + GUTTER
        for y in range(TILE):
            for x in range(TILE):
                pixels = [sample(style, (x + (i + 0.5)/SAMPLES) / 2, (y + (j + 0.5)/SAMPLES) / 2)
                          for j in range(SAMPLES) for i in range(SAMPLES)]
                alpha = sum(p[3] for p in pixels)
                if not alpha:
                    continue
                bgr = [round(sum(p[c]*p[3] for p in pixels) / alpha) for c in (2, 1, 0)]
                start = 4 * ((SIDE - 1 - origin_y - y) * SIDE + origin_x + x)
                data[start:start+4] = bytes([*bgr, round(alpha / (SAMPLES*SAMPLES))])
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, SIDE, SIDE, 32, 8)
    OUTPUT.write_bytes(header + data)


if __name__ == "__main__":
    build()
