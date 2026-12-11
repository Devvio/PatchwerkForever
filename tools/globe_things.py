"""Globe (Thread): plain stand-ins for the tools that lie on the table and for the candle, drawn until painted
ones are made (art/PROMPTS.md, "The tools (T3)" and "The candle (T4)"). globe_table.py uses them for every picture that is not in
art/PatchwerkForever_Thread_Globe/globe/table/ yet.

Each is seen from straight above, lit from the upper left, and has no shadow: globe_table.py makes that.
A drawing is made four times as large as it is kept, and brought down, for soft edges.
"""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

BIG = 1024                    # a drawing's side while it is drawn
BRASS = (204, 164, 82)
BRASS_DARK = (112, 80, 32)
BRASS_LIGHT = (240, 210, 136)
CREAM = (232, 214, 172)
INK = (58, 38, 22)
LEATHER = (92, 58, 34)
STEEL = (176, 180, 184)


def sheet():
    img = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def finished(img, side):
    """A drawing brought down to `side`, with a little body: lit along its upper left edges, darker along
    its lower right ones and toward its rim."""
    a = np.asarray(img, np.float32)
    alpha = a[..., 3] / 255
    soft = np.asarray(Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(14)), np.float32) / 255

    def moved(x, d):
        out = np.zeros_like(x)
        if d > 0:
            out[d:, d:] = x[:-d, :-d]
        else:
            out[:d, :d] = x[-d:, -d:]
        return out

    lit = np.clip(alpha - moved(alpha, 7), 0, 1)
    dark = np.clip(alpha - moved(alpha, -7), 0, 1)
    rgb = a[..., :3] * (0.80 + 0.20 * soft[..., None]) + lit[..., None] * 46 - dark[..., None] * 52
    out = np.dstack([np.clip(rgb, 0, 255), a[..., 3]]).astype(np.uint8)
    return np.asarray(Image.fromarray(out).resize((side, side), Image.LANCZOS)).copy()


def atlas(side):
    """A thick closed book, a ribbon in it."""
    img, d = sheet()
    x0, y0, x1, y1 = 232, 152, 792, 872
    d.rounded_rectangle([x0 + 16, y0 + 16, x1 + 14, y1 + 14], 18, fill=(214, 198, 160, 255))      # the pages' edge
    for k in range(4, 14, 3):
        d.line([(x0 + 40, y1 + k), (x1 + 10, y1 + k)], fill=(170, 150, 112, 255), width=1)
    d.polygon([(600, y1 + 4), (640, y1 + 4), (640, y1 + 110), (620, y1 + 86), (600, y1 + 110)], fill=(150, 30, 26, 255))   # the ribbon
    d.rounded_rectangle([x0, y0, x1, y1], 22, fill=(104, 36, 30, 255), outline=(52, 16, 14, 255), width=5)
    d.rounded_rectangle([x0, y0, x0 + 78, y1], 22, fill=(76, 26, 22, 255))                         # the spine
    for y in (y0 + 90, y0 + 130, y1 - 130, y1 - 90):
        d.line([(x0 + 4, y), (x0 + 76, y)], fill=BRASS + (255,), width=7)
    d.rectangle([x0 + 118, y0 + 44, x1 - 44, y1 - 44], outline=BRASS + (255,), width=6)
    d.rectangle([x0 + 134, y0 + 60, x1 - 60, y1 - 60], outline=BRASS_DARK + (255,), width=2)
    for cx, cy, sx, sy in ((x1, y0, -1, 1), (x1, y1, -1, -1)):                                      # the brass corners
        d.polygon([(cx, cy), (cx + sx * 86, cy), (cx, cy + sy * 86)], fill=BRASS + (255,), outline=BRASS_DARK + (255,))
    cx, cy = (x0 + 118 + x1 - 44) // 2, (y0 + y1) // 2                                              # a compass rose
    d.ellipse([cx - 92, cy - 92, cx + 92, cy + 92], outline=BRASS + (255,), width=6)
    for k in range(4):
        t = k * math.pi / 2
        tip = (cx + 120 * math.sin(t), cy - 120 * math.cos(t))
        l = (cx + 26 * math.sin(t + math.pi / 2), cy - 26 * math.cos(t + math.pi / 2))
        r = (cx + 26 * math.sin(t - math.pi / 2), cy - 26 * math.cos(t - math.pi / 2))
        d.polygon([tip, l, r], fill=BRASS_LIGHT + (255,), outline=BRASS_DARK + (255,))
    return finished(img, side)


def folded_map(side):
    """A map folded in three."""
    img, d = sheet()
    x0, y0, x1, y1 = 252, 162, 772, 862
    d.polygon([(x0, y0 + 10), (x1, y0), (x1 + 6, y1 - 8), (x0 + 8, y1)], fill=CREAM + (255,), outline=(120, 92, 52, 255))
    third = (y1 - y0) // 3
    d.polygon([(x0 + 2, y0 + third + 8), (x1 + 2, y0 + third), (x1 + 4, y0 + 2 * third), (x0 + 5, y0 + 2 * third + 6)], fill=(218, 198, 152, 255))
    for k in (1, 2):
        y = y0 + k * third
        d.line([(x0 + 3, y + 8 - 2 * k), (x1 + 3, y)], fill=(150, 122, 78, 255), width=5)
        d.line([(x0 + 3, y + 14 - 2 * k), (x1 + 3, y + 6)], fill=(246, 232, 196, 255), width=3)
    coast = [(x0 + 70, y0 + 90), (x0 + 150, y0 + 60), (x0 + 250, y0 + 120), (x0 + 330, y0 + 90), (x0 + 420, y0 + 170),
             (x0 + 380, y0 + 280), (x0 + 430, y0 + 400), (x0 + 340, y0 + 520), (x0 + 220, y0 + 560), (x0 + 120, y0 + 500),
             (x0 + 90, y0 + 360), (x0 + 60, y0 + 230), (x0 + 70, y0 + 90)]
    d.line(coast, fill=(104, 74, 40, 255), width=6, joint="curve")
    for k in range(9):                                                                             # a dotted way, and a cross
        px, py = x0 + 130 + k * 26, y0 + 200 + int(60 * math.sin(k * 0.7)) + k * 22
        d.ellipse([px - 6, py - 6, px + 6, py + 6], fill=(150, 30, 26, 255))
    px, py = x0 + 376, y0 + 420
    d.line([(px - 16, py - 16), (px + 16, py + 16)], fill=(150, 30, 26, 255), width=7)
    d.line([(px + 16, py - 16), (px - 16, py + 16)], fill=(150, 30, 26, 255), width=7)
    return finished(img, side)


def pins(side):
    """A small tray of map pins and a flag."""
    img, d = sheet()
    x0, y0, x1, y1 = 192, 282, 832, 742
    d.rounded_rectangle([x0, y0, x1, y1], 40, fill=(126, 84, 46, 255), outline=(62, 38, 18, 255), width=5)
    d.rounded_rectangle([x0 + 38, y0 + 38, x1 - 38, y1 - 38], 24, fill=(74, 46, 24, 255), outline=(48, 28, 12, 255), width=4)
    heads = [((176, 36, 30), 290, 400), ((40, 84, 150), 380, 470), ((210, 170, 70), 470, 390), ((176, 36, 30), 560, 480),
             ((60, 120, 70), 650, 400), ((40, 84, 150), 300, 590), ((210, 170, 70), 420, 620), ((176, 36, 30), 520, 610),
             ((60, 120, 70), 610, 640), ((232, 226, 210), 720, 560)]
    for (r, g, b), cx, cy in heads:
        d.line([(cx, cy), (cx + 44, cy + 36)], fill=STEEL + (255,), width=6)
        d.ellipse([cx - 28, cy - 28, cx + 28, cy + 28], fill=(r, g, b, 255), outline=(r // 2, g // 2, b // 2, 255), width=3)
        d.ellipse([cx - 16, cy - 18, cx - 2, cy - 4], fill=(min(255, r + 70), min(255, g + 70), min(255, b + 70), 255))
    d.line([(700, 330), (760, 470)], fill=STEEL + (255,), width=7)                                 # a flag
    d.polygon([(700, 330), (790, 340), (720, 392)], fill=(176, 36, 30, 255), outline=(90, 16, 12, 255))
    return finished(img, side)


def spool(side):
    """A spool of red thread, a needle through it."""
    img, d = sheet()
    cx, cy = 500, 520
    d.line([(cx + 150, cy + 150), (cx + 250, cy + 260), (cx + 210, cy + 330), (cx + 290, cy + 370)], fill=(160, 30, 26, 255), width=9, joint="curve")
    d.ellipse([cx - 270, cy - 270, cx + 270, cy + 270], fill=(158, 110, 62, 255), outline=(78, 50, 24, 255), width=6)
    d.ellipse([cx - 216, cy - 216, cx + 216, cy + 216], fill=(160, 30, 26, 255), outline=(84, 14, 12, 255), width=4)
    for r in range(110, 216, 18):
        d.arc([cx - r, cy - r, cx + r, cy + r], 200, 340, fill=(118, 20, 18, 255), width=5)
        d.arc([cx - r, cy - r, cx + r, cy + r], 20, 150, fill=(196, 56, 46, 255), width=4)
    d.ellipse([cx - 100, cy - 100, cx + 100, cy + 100], fill=(170, 122, 70, 255), outline=(78, 50, 24, 255), width=5)
    d.ellipse([cx - 42, cy - 42, cx + 42, cy + 42], fill=(40, 24, 12, 255))
    d.line([(cx - 300, cy - 230), (cx + 220, cy + 180)], fill=STEEL + (255,), width=11)             # the needle
    d.line([(cx - 300, cy - 230), (cx - 250, cy - 190)], fill=(96, 100, 104, 255), width=5)
    d.polygon([(cx + 220, cy + 180), (cx + 190, cy + 168), (cx + 204, cy + 150)], fill=STEEL + (255,))
    return finished(img, side)


def spyglass(side):
    """A brass spyglass of three parts, lying across."""
    tube = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    d = ImageDraw.Draw(tube)
    cy = BIG // 2
    parts = ((112, 430, 84), (430, 700, 66), (700, 900, 50))
    for x0, x1, h in parts:
        d.rounded_rectangle([x0, cy - h, x1, cy + h], 10, fill=BRASS + (255,), outline=BRASS_DARK + (255,), width=4)
        d.rectangle([x0 + 6, cy - h + 12, x1 - 6, cy - h + 30], fill=BRASS_LIGHT + (255,))
        d.rectangle([x0 + 6, cy + h - 34, x1 - 6, cy + h - 10], fill=(150, 112, 50, 255))
    for x, h in ((112, 96), (418, 92), (690, 74), (888, 58)):                                      # the rings at its joints
        d.rounded_rectangle([x - 4, cy - h, x + 34, cy + h], 8, fill=(170, 130, 60, 255), outline=BRASS_DARK + (255,), width=4)
        d.line([(x + 6, cy - h + 8), (x + 6, cy + h - 8)], fill=BRASS_LIGHT + (255,), width=5)
    d.ellipse([84, cy - 86, 128, cy + 86], fill=(150, 190, 204, 255), outline=BRASS_DARK + (255,), width=5)  # the lens
    d.ellipse([94, cy - 60, 108, cy - 14], fill=(236, 248, 252, 255))
    img = tube.rotate(38, resample=Image.BICUBIC)
    return finished(img, side)


def toolroll(side):
    """A leather roll of tools, half unrolled."""
    img, d = sheet()
    x0, y0, x1, y1 = 170, 292, 850, 732
    d.rounded_rectangle([x0 + 110, y0, x1, y1], 18, fill=LEATHER + (255,), outline=(46, 28, 14, 255), width=5)
    for x in range(x0 + 140, x1 - 20, 22):
        d.line([(x, y0 + 16), (x + 10, y0 + 16)], fill=(176, 148, 104, 255), width=3)
        d.line([(x, y1 - 16), (x + 10, y1 - 16)], fill=(176, 148, 104, 255), width=3)
    tools = ((330, STEEL, 26), (420, (150, 104, 58), 30), (510, BRASS, 22), (600, STEEL, 18), (690, (60, 40, 30), 28), (770, BRASS, 20))
    for x, colour, w in tools:                                                                     # what is in its pockets
        d.rounded_rectangle([x - w // 2, y0 + 50, x + w // 2, y1 - 70], 8, fill=colour + (255,), outline=(40, 28, 16, 255), width=3)
        d.line([(x - w // 2 + 5, y0 + 60), (x - w // 2 + 5, y1 - 80)], fill=tuple(min(255, c + 50) for c in colour) + (255,), width=3)
    d.rectangle([x0 + 150, y0 + 230, x1 - 6, y1 - 30], fill=(78, 48, 28, 255), outline=(46, 28, 14, 255), width=4)   # the pockets' band
    for x in range(x0 + 240, x1 - 20, 90):
        d.line([(x + 44, y0 + 234), (x + 44, y1 - 34)], fill=(176, 148, 104, 255), width=3)
    for k in range(0, 160, 8):                                                                     # the part still rolled
        shade = 0.55 + 0.45 * math.sin(k / 160 * math.pi)
        d.rectangle([x0 + k, y0 - 10, x0 + k + 8, y1 + 10], fill=tuple(int(c * shade) for c in (112, 72, 42)) + (255,))
    d.rounded_rectangle([x0, y0 - 10, x0 + 160, y1 + 10], 26, outline=(46, 28, 14, 255), width=5)
    d.rectangle([x0 - 6, 480, x0 + 166, 520], fill=(60, 36, 20, 255), outline=(36, 22, 10, 255), width=3)             # its strap
    d.rectangle([x0 + 60, 474, x0 + 100, 526], fill=BRASS + (255,), outline=BRASS_DARK + (255,), width=3)
    return finished(img, side)


def pocket_compass(side, needle=True):
    """A pocket compass, its lid open behind it."""
    img, d = sheet()
    lx, ly, cx, cy = 590, 330, 450, 590
    d.ellipse([lx - 210, ly - 210, lx + 210, ly + 210], fill=(176, 136, 62, 255), outline=BRASS_DARK + (255,), width=6)     # the lid
    d.ellipse([lx - 170, ly - 170, lx + 170, ly + 170], outline=(140, 104, 44, 255), width=5)
    d.ellipse([lx - 60, ly - 60, lx + 60, ly + 60], outline=(140, 104, 44, 255), width=5)
    d.polygon([(500, 430), (560, 400), (590, 450), (530, 480)], fill=BRASS + (255,), outline=BRASS_DARK + (255,))            # the hinge
    d.ellipse([cx - 250, cy - 250, cx + 250, cy + 250], fill=BRASS + (255,), outline=BRASS_DARK + (255,), width=6)
    d.ellipse([cx - 204, cy - 204, cx + 204, cy + 204], fill=(238, 226, 196, 255), outline=BRASS_DARK + (255,), width=5)
    for k in range(16):
        t = k * math.pi / 8
        r0 = 150 if k % 4 == 0 else 176
        d.line([(cx + r0 * math.sin(t), cy - r0 * math.cos(t)), (cx + 196 * math.sin(t), cy - 196 * math.cos(t))], fill=INK + (255,), width=7 if k % 4 == 0 else 4)
    if needle:
        t = math.radians(-24)
        tip = (cx + 150 * math.sin(t), cy - 150 * math.cos(t))
        tail = (cx - 150 * math.sin(t), cy + 150 * math.cos(t))
        l = (cx + 26 * math.cos(t), cy + 26 * math.sin(t))
        r = (cx - 26 * math.cos(t), cy - 26 * math.sin(t))
        d.polygon([tip, l, r], fill=(170, 34, 28, 255), outline=(80, 14, 12, 255))
        d.polygon([tail, l, r], fill=(70, 84, 104, 255), outline=(30, 38, 50, 255))
    d.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], fill=BRASS_LIGHT + (255,), outline=BRASS_DARK + (255,), width=3)
    return finished(img, side)


def ledger(side):
    """An open ledger, written in."""
    img, d = sheet()
    x0, y0, x1, y1 = 132, 242, 892, 782
    mid = (x0 + x1) // 2
    d.rounded_rectangle([x0, y0, x1, y1], 20, fill=(64, 40, 24, 255), outline=(34, 20, 10, 255), width=5)
    d.rounded_rectangle([x0 + 22, y0 + 20, mid - 4, y1 - 20], 8, fill=CREAM + (255,))
    d.rounded_rectangle([mid + 4, y0 + 20, x1 - 22, y1 - 20], 8, fill=(236, 220, 180, 255))
    for k in range(0, 40, 4):                                                                      # the gutter's shade
        shade = 150 + k * 2
        d.line([(mid - 6 - k, y0 + 22), (mid - 6 - k, y1 - 22)], fill=(shade, shade - 16, shade - 50, 255), width=4)
        d.line([(mid + 6 + k, y0 + 22), (mid + 6 + k, y1 - 22)], fill=(shade, shade - 16, shade - 50, 255), width=4)
    rng = np.random.default_rng(7)
    for row, y in enumerate(range(y0 + 70, y1 - 50, 38)):                                          # the writing
        for page, (a, b) in enumerate(((x0 + 60, mid - 60), (mid + 60, x1 - 60))):
            if page == 1 and row > 5:
                continue
            x = a
            while x < b - 30:
                w = int(rng.integers(26, 80))
                d.line([(x, y), (min(b, x + w), y + int(rng.integers(-3, 4)))], fill=INK + (235,), width=5)
                x += w + 16
    d.polygon([(mid - 14, y1 - 10), (mid + 14, y1 - 10), (mid + 14, y1 + 66), (mid, y1 + 48), (mid - 14, y1 + 66)], fill=(150, 30, 26, 255))
    return finished(img, side)


CANDLE_SOCKET = (430, 556)    # where the candle's foot stands in the candlestick's drawing (of BIG)


def candlestick(side):
    """An empty chamber candlestick, seen from a high angle: a wide pan with a raised rim, a stout socket in
    its middle, a ring to carry it by at its right, a few drops of old wax."""
    img, d = sheet()
    cx, cy, rx, ry = 430, 620, 330, 182
    dark = BRASS_DARK + (255,)
    # the ring to carry it by, behind the pan
    hx, hy = cx + rx + 44, cy + 20
    d.ellipse([hx - 96, hy - 64, hx + 96, hy + 64], outline=dark, width=44)
    d.ellipse([hx - 92, hy - 60, hx + 92, hy + 60], outline=BRASS + (255,), width=34)
    d.arc([hx - 86, hy - 56, hx + 86, hy + 56], 180, 300, fill=BRASS_LIGHT + (255,), width=9)
    # the pan: its wall below, its rim, its well
    d.ellipse([cx - rx, cy - ry + 44, cx + rx, cy + ry + 44], fill=(146, 108, 44, 255), outline=dark, width=5)
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=BRASS + (255,), outline=dark, width=5)
    d.arc([cx - rx + 12, cy - ry + 10, cx + rx - 12, cy + ry - 10], 170, 290, fill=BRASS_LIGHT + (255,), width=14)
    d.ellipse([cx - 280, cy - 146, cx + 280, cy + 154], fill=(168, 126, 54, 255), outline=(120, 86, 34, 255), width=5)
    d.arc([cx - 270, cy - 138, cx + 270, cy + 146], 10, 130, fill=(210, 172, 92, 255), width=10)
    # drops of old wax in the well
    for wx, wy, wr in ((250, 668, 34), (548, 702, 26), (600, 600, 18), (330, 720, 16)):
        d.ellipse([wx - wr, wy - wr * 0.6, wx + wr, wy + wr * 0.6], fill=CREAM + (255,), outline=(170, 150, 112, 255), width=3)
        d.ellipse([wx - wr * 0.6, wy - wr * 0.4, wx - wr * 0.1, wy - wr * 0.1], fill=(248, 238, 210, 255))
    # the socket: a stout ring standing in the middle
    sx, top, low, srx, sry = cx, 520, 616, 116, 62
    d.ellipse([sx - srx, low - sry, sx + srx, low + sry], fill=(146, 108, 44, 255), outline=dark, width=5)
    d.rectangle([sx - srx, top, sx + srx, low], fill=(176, 136, 60, 255))
    d.rectangle([sx - srx, top, sx - srx + 44, low], fill=BRASS_LIGHT + (255,))
    d.rectangle([sx + srx - 50, top, sx + srx, low], fill=(128, 92, 36, 255))
    d.line([(sx - srx, top), (sx - srx, low)], fill=dark, width=5)
    d.line([(sx + srx, top), (sx + srx, low)], fill=dark, width=5)
    d.ellipse([sx - srx, top - sry, sx + srx, top + sry], fill=BRASS + (255,), outline=dark, width=5)
    d.arc([sx - srx + 8, top - sry + 6, sx + srx - 8, top + sry - 6], 180, 300, fill=BRASS_LIGHT + (255,), width=10)
    d.ellipse([sx - 88, top - 46, sx + 88, top + 48], fill=(46, 30, 14, 255), outline=dark, width=4)
    # one run of wax down the socket
    d.rounded_rectangle([sx - 70, top + 40, sx - 36, top + 120], 16, fill=CREAM + (255,), outline=(170, 150, 112, 255), width=3)
    return finished(img, side)


def candle(w, h):
    """The candle alone, unlit, w by h and filling its picture: a stout straight cylinder of cream wax seen
    from a high angle, its top a little hollowed, two short runs under the rim, a short dark wick. Its top
    (three tenths) and its foot (three twentieths) are kept as the candle burns down; what is between is
    pressed together: so the runs stay short and the foot round."""
    W, H = w * 4, h * 4
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rx = W // 2 - 8
    ry = int(rx * 0.42)
    cx, top, low = W // 2, 8 + ry + int(H * 0.05), H - 8 - ry
    edge = (150, 128, 92, 255)
    d.ellipse([cx - rx, low - ry, cx + rx, low + ry], fill=(214, 196, 152, 255), outline=edge, width=5)
    d.rectangle([cx - rx, top, cx + rx, low], fill=(232, 216, 176, 255))
    d.rectangle([cx - rx, top, cx - rx + int(rx * 0.5), low], fill=(248, 238, 208, 255))           # lit, at its left
    d.rectangle([cx + int(rx * 0.35), top, cx + rx, low], fill=(206, 190, 158, 255))
    d.rectangle([cx + int(rx * 0.72), top, cx + rx, low], fill=(170, 164, 160, 255))               # the cool edge, at its right
    d.line([(cx - rx, top), (cx - rx, low)], fill=edge, width=5)
    d.line([(cx + rx, top), (cx + rx, low)], fill=edge, width=5)
    # two short runs of wax under the rim
    for x0, wide, long in ((cx - int(rx * 0.62), int(rx * 0.30), int(H * 0.15)), (cx + int(rx * 0.22), int(rx * 0.24), int(H * 0.09))):
        d.rounded_rectangle([x0, top, x0 + wide, top + ry // 2 + long], wide // 2, fill=(250, 242, 216, 255), outline=(176, 156, 116, 255), width=4)
    # its top: the rim, the hollow, the wick
    d.ellipse([cx - rx, top - ry, cx + rx, top + ry], fill=(246, 236, 204, 255), outline=edge, width=5)
    d.ellipse([cx - int(rx * 0.72), top - int(ry * 0.62), cx + int(rx * 0.72), top + int(ry * 0.70)], fill=(222, 204, 160, 255), outline=(196, 176, 132, 255), width=4)
    d.line([(cx, top + 6), (cx + 6, top - ry - int(H * 0.035))], fill=(40, 30, 24, 255), width=max(8, W // 24))
    return np.asarray(img.resize((w, h), Image.LANCZOS)).copy()


DRAWINGS = {"atlas": atlas, "folded_map": folded_map, "pins": pins, "spool": spool, "spyglass": spyglass,
            "toolroll": toolroll, "pocket_compass": pocket_compass, "ledger": ledger, "candlestick": candlestick}
