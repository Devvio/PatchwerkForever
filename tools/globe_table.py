"""The pictures of the table the globe sits on (Globe (Thread) 1.6.0; GLOBE-TABLE-BLUEPRINT.md).

    python globe_table.py     writes into Art/Table: the table, the mat, the ring's shadow, the things, the
                              fittings, the candle and the light;
                              TableArt.lua, which tells the addon how each is laid;
                              and world/look_table.png, the whole scene as a full screen would show it by
                              day, look_table_night.png by night, look_window.png a window with its fittings

    candlestick, candle       the candle in two parts, so it can burn down
    flame, pool, daylight, smoke   drawn here, never by hand: they have to run round and match

    table       the bare table top, 2:1, laid to cover the window (not a tile)
    mat         the square cloth mat under the globe, with its own shadow on the table
    ringshadow  the shadow the globe's ring throws on the mat, made from the ring's own picture
    letter, dividers, quill   the things on the table, each with its shadow under it

A hand-made picture takes a stand-in's place where one is saved in
art/PatchwerkForever_Thread_Globe/globe/table/ (prompts in art/PROMPTS.md). The table is used as it is;
the mat is cut from flat magenta. The three things are still taken from the globe's own folder, one up
(globe_more.py cuts them), until there are new ones in the table's.

Every shadow is made here, never painted: so they all fall the same way, to the lower right, away from the
one light at the upper left.
"""
import math
import os
import re

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import globe_journal as book
import globe_more as more
import globe_things as drawn
from blp import read_blp, write_blp
from globe_art import ADDON, WORLD

OUT = os.path.join(ADDON, "Art", "Table")
ART_IN = os.path.join(more.ART_IN, "table")
TABLE_W, TABLE_H = 2048, 1024
MAT_SIDE = 1024               # the mat's picture
MAT_PART = 0.90               # how much of it the mat itself takes: the rest is room for its shadow
MAT_GOLD = ((3, 9), 6, 0.55)  # a painted mat's gold on its cloth: its shadow's slide, softness and darkness
MAT_EDGE = (7, 0.30, 0.38)    # and its edge raised: how deep, how light above, how dark below
RING_SHADOW = 512             # the ring's shadow's picture
RING_SCALE = 1.14             # it is this much larger than the ring's picture, for the shadow's soft edge
RING_SLIDE = (0.011, -0.015)  # and slid this far right and up (parts of the ring's picture's side)
THING = 256                   # a thing's picture
THING_PART = 0.80             # how much of it the thing itself takes, before it is turned
OLD_THINGS = {"letter": more.letter_drawing, "dividers": more.dividers_drawing, "quill": more.quill_drawing}
FILES = {"quill": "inkpot_quill"}   # (a thing whose hand-made picture has another name: art/PROMPTS.md)
SHADOW = ((5, 7), 4.5, 0.55)  # a thing's shadow: how far it is slid right and down, how soft, how dark
# The candle (Life.lua). The candlestick's place is a box as the other things' are; the stick itself is drawn
# at a part of that box's size, at its foot, and the candle stands in it and reaches to the box's top.
CANDLE_SOCKET = (0.40, 0.30)  # where the candle's foot stands in a hand-made candlestick: parts of what is drawn, from its left and its top
CANDLE_W, CANDLE_H = 128, 256 # the candle's picture: the candle fills it
CANDLE_TOP, CANDLE_FOOT = 0.30, 0.15      # its top and its foot are kept as it burns down; what is between is pressed together
CANDLE_LEAST = 0.50           # burnt right down, it is this much of its height
CANDLE_WICK = 0.07            # the flame stands this far under the picture's top (a part of the candle's whole height)
FLAME_W, FLAME_H = 64, 128    # one frame of the flame
FLAME_ACROSS, FLAME_DOWN = 4, 4           # its frames in their picture: sixteen, row by row
FLAME_FOOT = 0.94             # the flame's foot in its frame, from the top


def blur(a, sigma):
    """A picture of one figure a pixel (0 to 1), blurred."""
    img = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    return np.asarray(img.filter(ImageFilter.GaussianBlur(sigma)), np.float32) / 255


def noise(rng, h, w, rows, cols):
    """Soft noise (0 to 1), h by w, made from rows by cols random figures."""
    small = Image.fromarray((rng.random((max(2, rows), max(2, cols))) * 255).astype(np.uint8))
    return np.asarray(small.resize((w, h), Image.BICUBIC), np.float32) / 255


def slid(a, dx, dy):
    """A picture of one figure a pixel slid dx to the right and dy down; what comes in is clear."""
    out = np.zeros_like(a)
    h, w = a.shape
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    out[yd, xd] = a[ys, xs]
    return out


def with_shadow(rgba, slide, sigma, dark):
    """The picture with its own shadow under it: its outline slid to the lower right, blurred, in black."""
    a = rgba[..., 3].astype(np.float32) / 255
    shadow = blur(slid(a, slide[0], slide[1]), sigma) * dark
    both = a + shadow * (1 - a)
    rgb = rgba[..., :3].astype(np.float32) * (a / np.maximum(both, 1e-4))[..., None]
    out = np.zeros_like(rgba)
    out[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    out[..., 3] = np.clip(both * 255, 0, 255).astype(np.uint8)
    return out


# ------------------------------------------------------------------ depth: a painted picture made to stand up
# A painting is flat where it meets what lies under it. These give it an edge and a shadow, so the board's
# pieces read as things lying on one another. The light is from above (and for a picture that is never
# mirrored, a little from the left): the board's right side is its left side mirrored, and a light from
# the left would come from the right there.
def bevel(rgba, r, high, low, lean=0.0):
    """The picture's outline raised: lighter along the edges that face the light, darker along those that
    face away, `r` pixels deep."""
    a = rgba[..., 3].astype(np.float32) / 255
    gy, gx = np.gradient(blur(a, r))
    shade = np.clip((gy + lean * gx) * r * 2.5, -1, 1)          # (a blurred edge is steepest by 0.4 / r)
    rgb = rgba[..., :3].astype(np.float32)
    rgb += (255 - rgb) * (np.clip(shade, 0, 1) * high)[..., None]
    rgb *= 1 - (np.clip(-shade, 0, 1) * low)[..., None]
    out = rgba.copy()
    out[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    return out


def sunk(rgba, mask, drop, sigma, dark, near):
    """A part of the picture (mask, 0 to 1) sunk under the rest: the wall over it casts its shade down into
    it (`drop` pixels, by `dark`), and it is a little darker along every wall (by `near`)."""
    wall = 1 - mask
    cast = blur(slid(wall, 0, drop), sigma) * mask
    round_it = blur(wall, sigma * 0.6) * mask
    out = rgba.copy()
    rgb = rgba[..., :3].astype(np.float32) * (1 - np.clip(cast * dark + round_it * near, 0, 0.85))[..., None]
    out[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    return out


def raised(rgba, mask, slide, sigma, dark):
    """A part of the picture (mask, 0 to 1) raised over the rest: its shadow lies on the rest."""
    cast = blur(slid(mask, slide[0], slide[1]), sigma) * (1 - mask)
    out = rgba.copy()
    rgb = rgba[..., :3].astype(np.float32) * (1 - np.clip(cast * dark, 0, 0.85))[..., None]
    out[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    return out


def gold_of(rgba):
    """Where a picture is gold (0 to 1): far redder than it is blue, and bright."""
    rgb = rgba[..., :3].astype(np.float32)
    warm = np.clip((rgb[..., 0] - rgb[..., 2] - 50) / 50, 0, 1) * np.clip((rgb[..., 0] - 110) / 50, 0, 1)
    return blur(warm * (rgba[..., 3] > 128), 1.2)


def on_green(a):
    """Whether a hand-made picture is drawn on bright green and not on magenta: its four corners say."""
    k = 8
    corners = np.concatenate([a[:k, :k].reshape(-1, 3), a[:k, -k:].reshape(-1, 3), a[-k:, :k].reshape(-1, 3), a[-k:, -k:].reshape(-1, 3)])
    r, g, b = np.median(corners, axis=0)
    return bool(g > 150 and r < 120 and b < 120)


def cut_magenta(path):
    """A hand-made picture drawn on a flat colour, that colour cut away: magenta (as globe_more.py's
    hand_made), or bright green for a picture with purple in it (the board's stone, its mat), which a cut
    from magenta would eat holes into. Which of the two it is, the picture's corners say."""
    a = np.asarray(Image.open(path).convert("RGB"), np.float32)
    if on_green(a):
        return cut_green(a)
    d = np.sqrt((255 - a[..., 0]) ** 2 + a[..., 1] ** 2 + (255 - a[..., 2]) ** 2)
    alpha = np.clip((d - 60) / 90, 0, 1)
    rgb = np.where(alpha[..., None] > 0, a, 0)
    rgb[..., 1] = np.maximum(rgb[..., 1], np.minimum(rgb[..., 0], rgb[..., 2]) * (1 - alpha))
    return np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8)


GREEN_FROM, GREEN_FULL = 10, 210     # how much greener than red and blue a pixel is where the green begins to show through, and where it is all green
GREEN_LEFT = 18                      # a pixel this much greener than it is red or blue still looks green (greenish, below)


def cut_green(a):
    """A picture on bright green, cut from it. Nothing painted on green is itself green (stone, gold, violet
    cloth), so how much greener a pixel is than it is red or blue says how much of the green shows through
    it: that much is taken out of its colour and of its cover. Cut by its distance from green, as before,
    a pixel a third green stayed solid and green, and a thin green line ran along every edge."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    through = np.clip((g - np.maximum(r, b) - GREEN_FROM) / (GREEN_FULL - GREEN_FROM), 0, 1)
    alpha = 1 - through
    # (the pixel's own colour, with the green that showed through it taken out again)
    keep = np.maximum(alpha, 0.2)
    rgb = np.dstack([r / keep, (g - through * 255) / keep, b / keep])
    rgb[..., 1] = np.minimum(rgb[..., 1], np.maximum(rgb[..., 0], rgb[..., 2]))
    rgb = np.clip(rgb, 0, 255)
    # (the outline taken in by a pixel: the outermost pixels are the least sure)
    alpha = np.asarray(Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)), np.float32) / 255
    rgb = np.where(alpha[..., None] > 0, rgb, 0)
    return np.dstack([rgb, alpha * 255]).astype(np.uint8)


def greenish(rgba):
    """How many pixels of a picture still look green: for the pictures cut from green."""
    r, g, b, a = [rgba[..., i].astype(int) for i in range(4)]
    return int(((g - np.maximum(r, b) > GREEN_LEFT) & (a > 40)).sum())


def in_the_middle(rgba, side, part):
    """What is drawn in the picture (its box), made to take `part` of a square of `side`, in its middle."""
    rows = np.nonzero((rgba[..., 3] > 24).any(axis=1))[0]
    cols = np.nonzero((rgba[..., 3] > 24).any(axis=0))[0]
    box = Image.fromarray(rgba).crop((cols.min(), rows.min(), cols.max() + 1, rows.max() + 1))
    scale = side * part / max(box.width, box.height)
    box = box.resize((max(1, round(box.width * scale)), max(1, round(box.height * scale))), Image.LANCZOS)
    out = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    out.paste(box, ((side - box.width) // 2, (side - box.height) // 2))
    return np.asarray(out).copy()


# ------------------------------------------------------------------ the table
def table_standin():
    """Wide dark oak planks running left to right, in flat even light (the game lays the light on it)."""
    rng = np.random.default_rng(1211)
    W, H = TABLE_W, TABLE_H
    planks = 7
    cuts = [0] + [int(H * i / planks + rng.integers(-16, 17)) for i in range(1, planks)] + [H]
    base = np.array((74, 49, 30), np.float32)
    out = np.zeros((H, W, 3), np.float32)
    marks = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(marks)
    for i in range(planks):
        y0, y1 = cuts[i], cuts[i + 1]
        h = y1 - y0
        tone = 1 + rng.uniform(-0.13, 0.09)
        warm = rng.uniform(-0.05, 0.05)
        # (the grain runs along the plank: it changes quickly down the plank and slowly along it)
        coarse = noise(rng, h, W, h // 6, 5)
        fine = noise(rng, h, W, h, 14)
        blotch = noise(rng, h, W, 3, 11)
        t = tone * (1 + 0.26 * (coarse - 0.5) + 0.13 * (fine - 0.5) + 0.12 * (blotch - 0.5))
        colour = base * np.array((1 + warm, 1, 1 - warm), np.float32)
        out[y0:y1] = colour[None, None, :] * t[..., None]
        # (where two boards meet end to end, and the nails that hold them)
        for _ in range(int(rng.integers(0, 2))):
            x = int(rng.integers(W // 10, W * 9 // 10))
            out[y0:y1, x - 1:x + 1] *= 0.55
            for nx in (x - 20, x + 20):
                ny = (y0 + y1) // 2 + int(rng.integers(-h // 4, h // 4 + 1))
                d.ellipse([nx - 4, ny - 4, nx + 4, ny + 4], fill=(22, 17, 14, 215))
                d.ellipse([nx - 3, ny - 3, nx, ny], fill=(96, 82, 68, 90))
        # (a knot or two)
        for _ in range(int(rng.integers(0, 2))):
            x, y = int(rng.integers(80, W - 80)), int(rng.integers(y0 + 30, max(y0 + 31, y1 - 30)))
            for k, (rx, ry, a) in enumerate(((30, 15, 60), (21, 10, 90), (11, 5, 150))):
                d.ellipse([x - rx, y - ry, x + rx, y + ry], fill=(26, 15, 8, a))
    # the seams between the planks: a dark line, and a little light on the edge under it
    for y in cuts[1:-1]:
        out[y - 2:y + 2] *= np.array((0.72, 0.42, 0.42, 0.78), np.float32)[:, None, None]
        out[y + 2:y + 4] *= 1.09
    # old scratches, the rings cups left, drops of wax and specks of ink (toward the left: the middle is under the mat)
    for _ in range(18):
        x, y = int(rng.integers(0, W)), int(rng.integers(0, H))
        length, lean = int(rng.integers(50, 220)), rng.uniform(-0.25, 0.25)
        d.line([x, y, x + length, y + int(length * lean)], fill=(150, 118, 84, int(rng.integers(22, 48))), width=1)
    for x, y, a0, a1 in ((int(W * 0.13), int(H * 0.70), 20, 250), (int(W * 0.88), int(H * 0.24), 160, 420)):
        d.arc([x - 48, y - 48, x + 48, y + 48], a0, a1, fill=(24, 15, 8, 46), width=5)
    for _ in range(7):
        x, y, r = int(rng.integers(40, W // 6)), int(rng.integers(40, H // 3)), int(rng.integers(4, 10))
        d.ellipse([x - r, y - r, x + r, y + r], fill=(196, 180, 142, 150))
        d.ellipse([x - r // 2, y - r // 2, x, y], fill=(226, 214, 184, 90))
    for _ in range(10):
        x, y, r = int(rng.integers(20, W // 5)), int(rng.integers(H // 2, H - 20)), int(rng.integers(1, 4))
        d.ellipse([x - r, y - r, x + r, y + r], fill=(12, 10, 14, 210))
    img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).convert("RGBA")
    img.alpha_composite(marks.filter(ImageFilter.GaussianBlur(0.7)))
    return np.asarray(img.filter(ImageFilter.GaussianBlur(0.6))).copy()


def table():
    """The table top, 2048 x 1024 and solid: the hand-made one cut to 2:1 about its middle, else the stand-in."""
    path = os.path.join(ART_IN, "table.png")
    if not os.path.exists(path):
        return table_standin(), False
    img = Image.open(path).convert("RGB")
    w, h = img.size
    if w / h > 2:
        img = img.crop(((w - 2 * h) // 2, 0, (w - 2 * h) // 2 + 2 * h, h))
    else:
        img = img.crop((0, (h - w // 2) // 2, w, (h - w // 2) // 2 + w // 2))
    rgba = np.asarray(img.resize((TABLE_W, TABLE_H), Image.LANCZOS).convert("RGBA")).copy()
    rgba[..., 3] = 255
    return rgba, True


# ------------------------------------------------------------------ the mat
def braid(d, side, b0, b1, where):
    """A braid of two gold strands along one side of the mat's border, between its two lines."""
    run = side - 2 * b1
    mid, reach = (b0 + b1) / 2, (b1 - b0) * 0.27
    halves = max(2, round(run / ((b1 - b0) * 0.85)))          # (a whole number of half waves, so it ends where it began)
    wave = 2 * run / halves

    def at(t, sign):
        off = sign * reach * math.sin(2 * math.pi * t / wave)
        if where == "top":
            return (b1 + t, mid + off)
        if where == "bottom":
            return (b1 + t, side - mid + off)
        if where == "left":
            return (mid + off, b1 + t)
        return (side - mid + off, b1 + t)

    def strand(t0, t1, sign):
        pts = [at(t0 + (t1 - t0) * i / 24, sign) for i in range(25)]
        d.line(pts, fill=(96, 58, 14, 255), width=9, joint="curve")
        d.line(pts, fill=(236, 180, 60, 255), width=5, joint="curve")

    # (the strands cross where the wave is at nothing: one stretch round each crossing, the upper strand drawn last)
    for k in range(halves + 1):
        t0, t1 = max(0, (k - 0.5) * wave / 2), min(run, (k + 0.5) * wave / 2)
        over = 1 if k % 2 == 0 else -1
        strand(t0, t1, -over)
        strand(t0, t1, over)


def mat_standin(side):
    """A square of violet-blue cloth with a woven border of gold: the board's lips lie over its left and right edges."""
    rng = np.random.default_rng(88)
    y, x = np.mgrid[0:side, 0:side]
    weave = ((x // 2 + y // 2) % 2).astype(np.float32) * 0.07 - 0.035
    t = 1 + weave + 0.14 * (noise(rng, side, side, 9, 9) - 0.5) + 0.06 * (noise(rng, side, side, side // 3, side // 3) - 0.5)
    cloth = np.array((50, 36, 122), np.float32)[None, None, :] * t[..., None]
    img = Image.fromarray(np.clip(cloth, 0, 255).astype(np.uint8)).convert("RGBA")
    b0, b1 = int(side * 0.058), int(side * 0.132)
    # (the border's ground, a little darker than the cloth, the weave still showing through)
    ground = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    g = ImageDraw.Draw(ground)
    g.rectangle([b0, b0, side - b0, side - b0], fill=(18, 10, 48, 130))
    g.rectangle([b1, b1, side - b1, side - b1], fill=(0, 0, 0, 0))
    img.alpha_composite(ground)
    d = ImageDraw.Draw(img)
    gold, edge = (236, 180, 60, 255), (96, 58, 14, 255)
    for where in ("top", "bottom", "left", "right"):
        braid(d, side, b0, b1, where)
    for b in (b0, b1):
        d.rectangle([b - 2, b - 2, side - b + 2, side - b + 2], outline=edge, width=5)
        d.rectangle([b - 1, b - 1, side - b + 1, side - b + 1], outline=gold, width=3)
    # (an eight-pointed star in each corner of the border)
    for cx in (b0, side - b1):
        for cy in (b0, side - b1):
            d.rectangle([cx, cy, cx + b1 - b0, cy + b1 - b0], fill=(26, 16, 62, 255), outline=gold, width=3)
            mx, my, far, near = cx + (b1 - b0) / 2, cy + (b1 - b0) / 2, (b1 - b0) * 0.36, (b1 - b0) * 0.15
            star = []
            for i in range(16):
                r, ang = (far if i % 2 == 0 else near), i * math.pi / 8
                star.append((mx + r * math.sin(ang), my - r * math.cos(ang)))
            d.polygon(star, fill=gold, outline=edge)
    # the cloth laid in the middle of the picture, its corners a little round
    full = Image.new("RGBA", (MAT_SIDE, MAT_SIDE), (0, 0, 0, 0))
    m = (MAT_SIDE - side) // 2
    mask = Image.new("L", (side, side), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, side - 1, side - 1], radius=7, fill=255)
    full.paste(img, (m, m), mask)
    return np.asarray(full).copy()


def mat():
    """The mat in the middle of its picture, its shadow under it."""
    path = os.path.join(ART_IN, "mat.png")
    hand = os.path.exists(path)
    if hand:
        rgba = in_the_middle(cut_magenta(path), MAT_SIDE, MAT_PART)
        # (a painted mat: its gold cord and knots throw a shadow on its cloth, and its edge is raised)
        rgba = raised(rgba, gold_of(rgba), MAT_GOLD[0], MAT_GOLD[1], MAT_GOLD[2])
        rgba = bevel(rgba, MAT_EDGE[0], MAT_EDGE[1], MAT_EDGE[2], 0.4)
        return with_shadow(with_shadow(rgba, (2, 5), 4, 0.5), (8, 17), 13, 0.7), hand
    rgba = mat_standin(int(MAT_SIDE * MAT_PART) // 2 * 2)
    return with_shadow(rgba, (9, 12), 11, 0.6), hand


# ------------------------------------------------------------------ the ring's shadow
def ring_shadow():
    """The shadow of the globe's ring (Art/ring.blp, as globe_art.py wrote it): its outline, soft, and a wider,
    fainter one round it. The addon lays it under the ring, slid to the lower right. None without a ring."""
    path = os.path.join(ADDON, "Art", "ring.blp")
    if not os.path.exists(path):
        return None
    ring, _ = read_blp(path)
    n = RING_SHADOW
    inner = int(round(n / RING_SCALE))
    small = Image.fromarray(ring[..., 3]).resize((inner, inner), Image.LANCZOS)
    a = np.zeros((n, n), np.float32)
    at = (n - inner) // 2
    a[at:at + inner, at:at + inner] = np.asarray(small, np.float32) / 255
    tight = blur(a, n * 0.009) * 0.70
    wide = blur(a, n * 0.034) * 0.38
    rgba = np.zeros((n, n, 4), np.uint8)
    rgba[..., :3] = (8, 5, 3)
    rgba[..., 3] = (np.clip(tight + wide * (1 - tight), 0, 1) * 255).astype(np.uint8)
    return rgba


# ------------------------------------------------------------------ the things
def thing(name, turn=0, side=None):
    """A thing on the table and its shadow, side by side in one picture (the thing left, the shadow right), so
    the addon can lift the thing off its shadow. The hand-made one (the table's own folder, else the globe's),
    else a stand-in. Also the two as one picture, for the look."""
    path = os.path.join(ART_IN, FILES.get(name, name) + ".png")
    if os.path.exists(path):
        rgba, hand_made = cut_magenta(path), True
    else:
        rgba = more.hand_made(name) if name in OLD_THINGS else None
        hand_made = rgba is not None
        if rgba is None:
            rgba = drawn.DRAWINGS[name](side or THING) if name in drawn.DRAWINGS else more.thing(OLD_THINGS[name], side or THING)
    rgba = in_the_middle(rgba, side or THING, THING_PART)
    if turn:
        rgba = np.asarray(Image.fromarray(rgba).rotate(turn, resample=Image.BICUBIC)).copy()
    slide, sigma, dark = SHADOW
    a = rgba[..., 3].astype(np.float32) / 255
    shade = np.zeros_like(rgba)
    shade[..., 3] = np.clip(blur(slid(a, slide[0], slide[1]), sigma) * dark * 255, 0, 255).astype(np.uint8)
    return np.concatenate([rgba, shade], axis=1), with_shadow(rgba, slide, sigma, dark), hand_made


# ------------------------------------------------------------------ the candle and the light (Life.lua)
def box_of(rgba):
    """What is drawn in a picture: its left, top, width and height."""
    rows = np.nonzero((rgba[..., 3] > 24).any(axis=1))[0]
    cols = np.nonzero((rgba[..., 3] > 24).any(axis=0))[0]
    return cols.min(), rows.min(), cols.max() + 1 - cols.min(), rows.max() + 1 - rows.min()


def candle():
    """The candle alone, filling its picture, and its width against its height."""
    path = os.path.join(ART_IN, "candle_wax.png")
    if os.path.exists(path):
        mine = hand("candle_wax")
        return sized(mine, CANDLE_W, CANDLE_H), mine.shape[1] / mine.shape[0], True
    return drawn.candle(CANDLE_W, CANDLE_H), CANDLE_W / CANDLE_H, False


def flame_frame(i, n=16):
    """One frame of the flame: a fat drop of three bands (orange, yellow, pale) with a little blue at its
    foot, leaning and stretching by where it is in the round of n frames, so the last runs into the first."""
    W, H = FLAME_W * 4, FLAME_H * 4
    t = 2 * math.pi * i / n
    lean = 0.62 * math.sin(t) + 0.38 * math.sin(2 * t + 1.3)
    tall = 1 - 0.13 * (0.5 + 0.5 * math.sin(3 * t + 0.5))
    wide = 1 + 0.09 * math.sin(2 * t + 2.0)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    foot = H * FLAME_FOOT
    rgb = np.zeros((H, W, 3), np.float32)
    alpha = np.zeros((H, W), np.float32)

    def drop(height, width, colour, lift=0.0):
        """A drop standing on the foot: `height` and `width` are parts of the frame's."""
        nonlocal rgb, alpha
        up = (foot - lift * H - yy) / (height * tall * H)                 # 0 at its foot, 1 at its tip
        inside = (up >= 0) & (up <= 1)
        u = np.clip(up, 0, 1)
        half = width * wide * W / 2 * (u ** 0.55) * ((1 - u) ** 0.85) * 2.05
        mid = W / 2 + lean * W * 0.20 * u ** 1.7
        cover = np.clip((half - np.abs(xx - mid)) / 3.0 + 0.5, 0, 1) * inside
        rgb = rgb * (1 - cover[..., None]) + np.array(colour, np.float32) * cover[..., None]
        alpha = np.maximum(alpha, cover)

    drop(0.86, 0.80, (236, 96, 18))
    drop(0.70, 0.60, (255, 168, 36), 0.01)
    drop(0.48, 0.36, (255, 236, 150), 0.03)
    drop(0.14, 0.30, (96, 140, 255))
    out = np.dstack([np.clip(rgb, 0, 255), alpha * 245]).astype(np.uint8)
    return np.asarray(Image.fromarray(out).resize((FLAME_W, FLAME_H), Image.LANCZOS)).copy()


def flame():
    """Sixteen frames, row by row."""
    sheet = np.zeros((FLAME_H * FLAME_DOWN, FLAME_W * FLAME_ACROSS, 4), np.uint8)
    for i in range(FLAME_ACROSS * FLAME_DOWN):
        x, y = (i % FLAME_ACROSS) * FLAME_W, (i // FLAME_ACROSS) * FLAME_H
        sheet[y:y + FLAME_H, x:x + FLAME_W] = flame_frame(i, FLAME_ACROSS * FLAME_DOWN)
    return sheet


def pool():
    """The candle's pool of light: white, falling off evenly to nothing at the picture's edge. It is added
    to what is under it, and tinted by the addon. Small, it is a speck of dust and the flame's glow."""
    side = 256
    yy, xx = np.mgrid[0:side, 0:side].astype(np.float32)
    d = np.clip(np.hypot(xx - 127.5, yy - 127.5) / 127.5, 0, 1)
    a = (1 - d) ** 2 * (1 + 2 * d) * 0.8 + np.exp(-(d / 0.28) ** 2) * 0.2
    return np.dstack([np.full((side, side, 3), 255.0), np.clip(a, 0, 1) * 255]).astype(np.uint8)


def daylight():
    """The light of a leaded window lying on the table: three panes across and four down, slanting away to
    the lower right from the picture's upper left corner, sharp near the window and soft far from it. White,
    added to what is under it; nothing of it reaches the picture's right or lower edge."""
    side = 512
    yy, xx = np.mgrid[0:side, 0:side].astype(np.float32) / side
    s = (xx - 0.30 * yy - 0.04) / 0.56                     # across the window, 0 to 1
    t = (yy - 0.05) / 0.78                                 # away from it, 0 to 1
    inside = (s > 0) & (s < 1) & (t > 0) & (t < 1)
    fs, ft = (s * 3) % 1, (t * 4) % 1
    lead = (np.minimum(fs, 1 - fs) < 0.045) | (np.minimum(ft, 1 - ft) < 0.04)
    light = (inside & ~lead).astype(np.float32)
    sharp, soft = blur(light, 3.5), blur(light, 13)
    far = np.clip(t, 0, 1)
    a = (sharp * (1 - far) + soft * far) * (1 - 0.5 * far)
    edge = np.clip((1 - xx) / 0.08, 0, 1) * np.clip((1 - yy) / 0.08, 0, 1)
    return np.dstack([np.full((side, side, 3), 255.0), np.clip(a * edge, 0, 1) * 255]).astype(np.uint8)


def smoke():
    """The wisp of a candle put out: a pale ribbon winding upward, wider and thinner toward its top."""
    w, h = 64, 128
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    up = 1 - yy / (h - 1)                                  # 0 at its foot, 1 at its top
    mid = w / 2 + 10 * np.sin(up * 2 * math.pi * 1.15) * up
    wide = 2.5 + 9 * up
    a = np.exp(-((xx - mid) / wide) ** 2) * np.clip(up / 0.08, 0, 1) * (1 - up) ** 0.7 * 0.85
    return np.dstack([np.full((h, w, 3), (214.0, 212.0, 220.0)), np.clip(a, 0, 1) * 255]).astype(np.uint8)


# ------------------------------------------------------------------ the fittings (gold, the board's stone, the window's frame)
# Three materials, all of the board's (art/PROMPTS.md, "The rest of the window, in the board's style"): the
# bright gold of the scenes' rims, the dusky purple-grey stone of the board, and parchment.
GOLD_LIGHT, GOLD_DEEP = (255, 220, 112), (212, 140, 38)       # a gold plate, at its top and at its foot
GOLD_LINE = (112, 66, 14)                                     # the dark of gold: a groove, an edge
STONE_RIM = (150, 132, 172)   # the board's stone where it is raised: a panel's rim, the window's frame
STONE_FIELD = (44, 36, 60)    # and where it is sunk, under words: darker than the board's own field, so they read
TAB_W, TAB_H = 256, 64        # a gold button: a left end, a middle that is stretched, a right end
TAB_END = 32                  # an end's width in the picture
FOLIO_W, FOLIO_H = 256, 512   # a panel's tablet of stone: four corners kept, its sides and middle stretched
FOLIO_CORNER = 32             # (the picture keeps the name it had when it was leather: no file comes or goes)
FOLIO_RIM = 11                # its raised rim across, in the picture
# A painted panel (panel.png) has a rim far wider than the stand-in's, which words written near a panel's edge
# would lie on. So it is laid with small corners (points), which makes the rim thin, and a little outside the
# panel's own edge; and its field is darkened to this much, so grey and coloured words read on it.
PANEL_CORNER, PANEL_OUT, PANEL_DARK = 10, 3, 0.64
PANEL_FIELD = 0.115           # where its field begins, in from the picture's edge (a part of the picture's width)
PANEL_HAND = False            # (folio() says whether the panel is painted)
MOULD = 32                    # the frame's moulding across, in the pieces; a corner piece is twice that each way
FRAME_RUN = 256               # how much of a side is in its piece (it repeats along the side)
FRAME_MOULD = 10              # the moulding across in the game, in points (the picture begins that far in: Globe.lua)


def hand(name):
    """A hand-made fitting cut from its magenta and cropped to what is drawn, or None."""
    path = os.path.join(ART_IN, name + ".png")
    if not os.path.exists(path):
        return None
    rgba = cut_magenta(path)
    rows = np.nonzero((rgba[..., 3] > 24).any(axis=1))[0]
    cols = np.nonzero((rgba[..., 3] > 24).any(axis=0))[0]
    return rgba[rows.min():rows.max() + 1, cols.min():cols.max() + 1]


def sized(rgba, w, h):
    return np.asarray(Image.fromarray(rgba).resize((w, h), Image.LANCZOS)).copy()


def rounded(w, h, radius, inset=0.0):
    """A rounded box's cover, 0 to 1, drawn four times as large and brought down, for a soft edge."""
    big = Image.new("L", (w * 4, h * 4), 0)
    i = inset * 4
    ImageDraw.Draw(big).rounded_rectangle([i, i, w * 4 - 1 - i, h * 4 - 1 - i], radius=max(1, (radius - inset) * 4), fill=255)
    return np.asarray(big.resize((w, h), Image.LANCZOS), np.float32) / 255


def stone(h, w, seed, colour, rough=0.2):
    """The board's stone in one colour, softly mottled."""
    rng = np.random.default_rng(seed)
    mottle = noise(rng, h, w, max(2, h // 48), max(2, w // 48)) * 0.6 + noise(rng, h, w, max(2, h // 10), max(2, w // 10)) * 0.4
    return np.array(colour, np.float32) * (1 - rough / 2 + rough * mottle[..., None])


def brass(w, h, radius, seed, line=5):
    """A plate of gold: brushed, lighter above, a bevel round it and one engraved line inside its edge."""
    rng = np.random.default_rng(seed)
    y = np.linspace(0, 1, h)[:, None]
    top, low = np.array(GOLD_LIGHT, np.float32), np.array(GOLD_DEEP, np.float32)
    rgb = top + (low - top) * (y ** 0.8)[..., None] * np.ones((h, w, 1), np.float32)
    brushed = blur(rng.normal(0, 1, (h, w)).astype(np.float32), 0.6)
    brushed = np.asarray(Image.fromarray(brushed).resize((w, h), Image.BILINEAR, box=(0, 0, w / 6, h)))
    rgb += brushed[..., None] * 14
    cover = rounded(w, h, radius)
    if line:
        # (the engraved line: dark, with a light line under and right of it)
        ring = np.clip(rounded(w, h, radius, line) - rounded(w, h, radius, line + 1.6), 0, 1)
        rgb = rgb * (1 - 0.55 * ring[..., None]) + slid(ring, 1, 1)[..., None] * 30
    # (the bevel: what is lost of the cover going down and right is lit, going up and left is dark)
    lit = np.clip(cover - slid(cover, 2, 2), 0, 1)
    dark = np.clip(cover - slid(cover, -2, -2), 0, 1)
    rgb = rgb + lit[..., None] * 60 - dark[..., None] * 70
    return np.dstack([np.clip(rgb, 0, 255), cover * 255]).astype(np.uint8)


def tab():
    path = os.path.join(ART_IN, "tab.png")
    if os.path.exists(path):
        # (cut as the book's leather is: the gold's edge keeps nothing of the magenta it was drawn on)
        return book.kept(book.cropped(book.cut_magenta(path)), (TAB_W, TAB_H)), True
    return brass(TAB_W, TAB_H, 9, 21), False


def knob():
    mine = hand("knob")
    if mine is not None:
        return in_the_middle(mine, 64, 0.96), True
    side = 64
    yy, xx = np.mgrid[0:side, 0:side].astype(np.float32)
    d = np.hypot(xx - 31.5, yy - 31.5)
    lightward = np.clip(((31.5 - xx) + (31.5 - yy)) / 60, -1, 1)          # (the light is from the upper left)
    ringness = np.clip(1 - np.abs(d - 26.5) / 3.5, 0, 1)
    dome = np.clip(1 - d / 23, 0, 1) ** 0.6
    base = np.array([238, 186, 74], np.float32)
    rgb = base * (0.62 + 0.38 * dome[..., None]) + lightward[..., None] * (34 + 40 * ringness[..., None])
    rgb = np.where((d > 22.5)[..., None] & (d < 23.5)[..., None], rgb * 0.5, rgb)
    cover = np.clip(30.5 - d, 0, 1)
    img = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), cover * 255]).astype(np.uint8))
    big = Image.new("RGBA", (side * 4, side * 4), (0, 0, 0, 0))
    d4 = ImageDraw.Draw(big)
    for a, b in (((84, 84), (172, 172)), ((172, 84), (84, 172))):         # the cross, in dark red enamel
        d4.line([a, b], fill=(60, 14, 10, 255), width=22)
        d4.line([a, b], fill=(132, 26, 20, 255), width=14)
    img.alpha_composite(big.resize((side, side), Image.LANCZOS))
    return np.asarray(img).copy(), False


def grip():
    """The corner the window is sized by: three gold ridges across the lower right corner."""
    side = 32
    big = Image.new("RGBA", (side * 4, side * 4), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    for k in (36, 68, 100):
        d.line([(side * 4 - 8, side * 4 - 8 - k), (side * 4 - 8 - k, side * 4 - 8)], fill=GOLD_LINE + (255,), width=14)
        d.line([(side * 4 - 10, side * 4 - 10 - k), (side * 4 - 10 - k, side * 4 - 10)], fill=GOLD_LIGHT + (255,), width=8)
    return np.asarray(big.resize((side, side), Image.LANCZOS)).copy()


def thumb():
    """The scroll bar's thumb: a small upright plate of gold."""
    return brass(16, 32, 4, 5, line=0)


def glint():
    """The light that crosses a gold button pointed at: a soft slanted band."""
    side = 64
    yy, xx = np.mgrid[0:side, 0:side].astype(np.float32)
    across = (xx - 31.5) + (yy - 31.5) * 0.35
    a = np.exp(-(across / 7.0) ** 2)
    return np.dstack([np.full((side, side, 3), 255.0), a * 200]).astype(np.uint8)


def folio():
    """A panel: a tablet of the board's stone, a raised rim round a dark sunken field for words. The hand-made
    one is `panel.png` (or the older `folio.png`, of leather)."""
    global PANEL_HAND
    mine = hand("panel")
    if mine is not None:
        PANEL_HAND = True
        rgba = sized(mine, FOLIO_W, FOLIO_H).astype(np.float32)
        inset = PANEL_FIELD * FOLIO_W
        field = blur(rounded(FOLIO_W, FOLIO_H, 30, inset), 4.0)[..., None]
        rgba[..., :3] *= 1 - (1 - PANEL_DARK) * field
        # (and sunk: the rim's shade lies along the field's upper edge, and faintly along the others)
        return sunk(np.clip(rgba, 0, 255).astype(np.uint8), field[..., 0], 7, 5, 0.50, 0.25), True
    mine = hand("folio")
    if mine is not None:
        return sized(mine, FOLIO_W, FOLIO_H), True
    w, h = FOLIO_W, FOLIO_H
    cover, inner = rounded(w, h, 14), rounded(w, h, 14, FOLIO_RIM)
    # (the rim is round: lightest along its middle, darker toward both its edges)
    hump = blur(np.clip(cover - inner, 0, 1), FOLIO_RIM * 0.3)
    hump = hump / max(1e-6, float(hump.max()))
    rim = stone(h, w, 31, STONE_RIM) * (0.56 + 0.56 * hump[..., None])
    # (the field is sunk: the rim's shade lies along its edge, all round alike, as the light is from above)
    foot = blur(1 - inner, 5.0)
    field = stone(h, w, 32, STONE_FIELD, 0.16) * (1 - 0.6 * foot[..., None])
    rgb = rim * (1 - inner[..., None]) + field * inner[..., None]
    # (two or three chips out of the rim, as the board's has)
    rng = np.random.default_rng(33)
    for _ in range(5):
        along, side = rng.random(), rng.integers(0, 4)
        cx, cy = ((along * w, 3), (along * w, h - 4), (3, along * h), (w - 4, along * h))[side]
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        chip = np.clip(1 - np.hypot(xx - cx, yy - cy) / (3.0 + 3 * rng.random()), 0, 1)[..., None]
        rgb = rgb * (1 - 0.45 * chip * (1 - inner[..., None]))
    return np.dstack([np.clip(rgb, 0, 255), cover * 255]).astype(np.uint8), False


def frame_standin():
    """A square frame of the board's stone, 512 on a side and 32 across: one fat round moulding, as the
    board's rim is, lit from above, with a dark seam along its inner edge. Its middle is clear."""
    side, m = 512, 32
    yy, xx = np.mgrid[0:side, 0:side].astype(np.float32)
    left, top = xx, yy
    right, low = side - 1 - xx, side - 1 - yy
    depth = np.minimum(np.minimum(left, right), np.minimum(top, low))      # how far in from the outer edge
    hump = np.clip(np.sin(np.clip(depth / m, 0, 1) * math.pi), 0, 1) ** 0.7               # (the moulding's round)
    rgb = stone(side, side, 41, STONE_RIM, 0.16) * (0.50 + 0.60 * hump[..., None])
    seam = np.clip(1 - np.abs(depth - (m - 2.5)) / 2.5, 0, 1)
    rgb = rgb * (1 - 0.5 * seam[..., None])
    rng = np.random.default_rng(42)
    for _ in range(14):                                                    # (chips out of its outer edge)
        t, edge = rng.random() * side, rng.integers(0, 4)
        cx, cy = ((t, 2), (t, side - 3), (2, t), (side - 3, t))[edge]
        chip = np.clip(1 - np.hypot(xx - cx, yy - cy) / (4.0 + 5 * rng.random()), 0, 1)[..., None]
        rgb = rgb * (1 - 0.4 * chip)
    alpha = (depth < m).astype(np.float32) * 255
    return np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)


def frame():
    """The window's frame in three pictures: its four corners; its upper and lower sides, one above the
    other; its left and right sides, side by side. A side's picture repeats along the side, so it is made
    of a stretch of the side and that stretch turned round, which always joins."""
    mine = hand("frame")
    src = sized(mine, 512, 512) if mine is not None else frame_standin()
    side = src.shape[0]
    # (how wide the moulding is: along the middle row, where the frame's left side ends)
    row = src[side // 2, : side // 2, 3] > 128
    first = int(np.argmax(row)) if row.any() else 0                      # (a painting's very edge is soft: not yet the moulding)
    m = first + int(np.argmin(row[first:])) if not row[first:].all() else side // 8
    m = max(4, min(side // 6, m))
    c = 2 * m
    corners = np.zeros((4 * MOULD, 4 * MOULD, 4), np.uint8)
    for i, (x, y) in enumerate(((0, 0), (side - c, 0), (0, side - c), (side - c, side - c))):
        piece = sized(src[y:y + c, x:x + c].copy(), 2 * MOULD, 2 * MOULD)
        # (what of a stand-in's corner piece lies inside both mouldings is cleared: nothing of the frame is over
        # the picture. A painted frame's corner is round inside, and that round is kept: it lies over a few
        # points of the picture's very corner)
        if mine is None:
            ix, iy = (MOULD if x == 0 else 0), (MOULD if y == 0 else 0)
            piece[iy:iy + MOULD, ix:ix + MOULD] = 0
        corners[(i // 2) * 2 * MOULD:(i // 2 + 1) * 2 * MOULD, (i % 2) * 2 * MOULD:(i % 2 + 1) * 2 * MOULD] = piece
    half = FRAME_RUN // 2

    def run(strip):
        """A stretch from the middle of a side (lying across), `half` long, and itself turned round after it."""
        scale = MOULD / strip.shape[0]
        long = max(half, round(strip.shape[1] * scale))
        strip = sized(strip, long, MOULD)
        seg = strip[:, (long - half) // 2:(long - half) // 2 + half]
        return np.concatenate([seg, seg[:, ::-1]], axis=1)

    across = np.concatenate([run(src[0:m, c:side - c].copy()), run(src[side - m:side, c:side - c].copy())], axis=0)
    lefts = run(np.transpose(src[c:side - c, 0:m], (1, 0, 2)).copy())
    rights = run(np.transpose(src[c:side - c, side - m:side], (1, 0, 2)).copy())
    down = np.concatenate([np.transpose(lefts, (1, 0, 2)), np.transpose(rights, (1, 0, 2))], axis=1)
    return {"frame_c": corners, "frame_h": across, "frame_v": down}, mine is not None



# ------------------------------------------------------------------ what the addon is told, and a look
# ------------------------------------------------------------------ the board: its border and its corner scenes (Things.lua)
SCENE = 1024                  # a scene's picture
SCENE_PART = 0.92             # how much of it the slab takes: the rest is room for the slab's shadow
SCENE_SHADOW = ((9, 13), 9, 0.6)      # the slab's shadow on the border
# a painted scene stands on the board's stone: a close, dark shadow where it touches, a longer and softer
# one under it (both within the room SCENE_PART leaves), and its edge raised
SCENE_TOUCH, SCENE_CAST = ((1, 5), 4, 0.55), ((5, 17), 11, 0.75)
SCENE_EDGE = (6, 0.28, 0.36)
# and a shadow of its own, a picture laid under it by Things.lua: wider than the scene's own picture has
# room for. Its picture's side, how much of the scene's size it spans, and the shadow: how far it is slid
# (parts of the scene's size), how soft, how dark.
SHADE, SHADE_SPAN = 128, 1.30
SHADE_CAST = ((0.010, 0.048), 0.030, 0.72)


def scene_shade(pic):
    """A scene's shadow on the board's stone: its outline (what is not its own small shadow), slid down,
    blurred, in black."""
    n = SHADE
    part = n / SHADE_SPAN
    solid = Image.fromarray(((pic[..., 3] > 215) * 255).astype(np.uint8)).resize((round(part), round(part)), Image.LANCZOS)
    a = np.zeros((n, n), np.float32)
    at = (n - solid.width) // 2
    a[at:at + solid.height, at:at + solid.width] = np.asarray(solid, np.float32) / 255
    (dx, dy), soft, dark = SHADE_CAST
    a = blur(slid(a, round(dx * part), round(dy * part)), soft * part) * dark
    out = np.zeros((n, n, 4), np.uint8)
    out[..., 3] = np.clip(a * 255, 0, 255).astype(np.uint8)
    return out
ICON_SHADOW = ((5, 7), 5, 0.5)        # a stand-in icon's shadow on its slab
PIECE = 256                   # an icon's piece of its scene (the game draws it over the scene, larger, as it is pointed at)
PIECE_PAD = 12                # this many pixels of the scene round an icon's outline go into its piece
HIT = 0.8                     # how much of an icon's box takes the mouse
SIDE_W, SIDE_H = 512, 1024    # the board's side beside the mat: the left one, its outer rim at its left, its lip at its right
SIDE_MOST = 0.40              # a side is at most this much of the picture's height wide (and a little more: its lip over the mat)
SIDE_OVER = 0.010             # its lip lies this far over the mat's edge (a part of the window's height)
# It is drawn in three blocks: its upper and its lower corner, each so much of its picture's height and drawn
# at their own shape, and what is between them, drawn as long as the picture is high. And where a scene's
# picture sits in its corner of a side, in parts of the side's width: from the side's outer edge, from its
# top (an upper scene), from its foot (a lower one), and how large. Both are set by looking at the side's
# picture: a corner block holds the whole bulge of the rim round its corner, and a scene's slab (0.92 of its
# picture) sits in the sunken field, snug against the rim.
# (2026-12-12: a scene's painting was as wide as the field and its foot lay on the rim. It is a little
# smaller now, clear of the rim by 0.015 of the side's width at its sides and its top, and by 0.022 at its
# foot, where its shadow falls. A scene's picture is clear of its painting by 0.040 of itself at the sides,
# 0.047 at the top and 0.045 at the foot; the field begins 0.112 in from the outer edge, 0.111 under the
# top and 0.132 over the foot.)
SIDE_HAND = (0.22, (0.0926, 0.0856, 0.1153, 0.860))     # the painted side.png's (measured 2026-12-11)
# a painted side's field, to sink it: the box it lies in (parts of the picture: left, right, top, foot),
# how dark stone must be to be field and not rim, the rim's shade in it (how far down, how soft, how dark,
# and how dark along every wall), and the outline raised (how deep, how light above, how dark below)
SIDE_FIELD, SIDE_FIELD_DARK = (0.105, 0.935, 0.048, 0.940), 112
SIDE_SUNK, SIDE_EDGE = (30, 17, 0.62, 0.42), (5, 0.25, 0.40)
# a side's shadow on the table and on the mat's edge: a picture of its own, laid under it by Things.lua in
# the same three blocks. Its picture's size, the room round the side in it, how far down the shadow falls,
# how soft it is (all three in parts of the side's width), and how dark.
SIDE_SHADE_W, SIDE_SHADE_H = 256, 512
SIDE_SHADE = (0.10, 0.034, 0.028, 0.62)
SIDE_STANDIN = (0.36, (0.060, 0.060, 0.060, 0.914))     # the stand-in's
SIDE_CUT, SIDE_SCENE = SIDE_STANDIN                      # (side() sets them to the painting's when there is one)
SIDE_SHAPE = SIDE_W / SIDE_H                             # the side's own width against its height (side() sets it)
SIDE_RIM, SIDE_LIP, SIDE_INSET = 0.085, 0.050, 0.050    # the stand-in's: its rim and its lip across, and how far its outer edge is set in between its two lobes
BOARD_FIELD = (100, 80, 108)  # the stand-in's sunken field: the board's stone, darker and plainer than its rim
STICK_CANDLE = (0.216, 0.19)  # the candle's width, and a frame of the flame's, against the stand-in candlestick's size
# Each scene: its corner of the board, and its icons. An icon: its name (what it does is Things.lua's, by
# that name), where its middle is on the slab (parts of the slab's side, from its left and its top), its
# size against the slab's side, and its turn: where the stand-in is put, and where a painted scene's icon
# is taken to be until its outline is set.
SCENES = [
    ("study", "TL", [("folded_map", 0.68, 0.30, 0.36, 10), ("atlas", 0.30, 0.66, 0.40, -8), ("candlestick", 0.74, 0.72, 0.32, 0)]),
    ("post", "BL", [("pins", 0.66, 0.28, 0.36, -5), ("letter", 0.30, 0.68, 0.36, 0), ("spool", 0.72, 0.70, 0.28, 0)]),
    ("lookout", "TR", [("spyglass", 0.30, 0.30, 0.44, 0), ("ledger", 0.66, 0.66, 0.42, 5), ("pocket_compass", 0.24, 0.76, 0.26, -10)]),
    ("workshop", "BR", [("dividers", 0.32, 0.32, 0.34, 0), ("toolroll", 0.64, 0.70, 0.42, 6)]),
]
QUILL = (0.55, 0.40, -0.32)   # the stand-in ledger's inkpot and quill: its size against the ledger's, and how far right and down of it
# A painted scene's icons: scene -> icon -> its outline as points (parts of the scene's picture as the tool
# writes it, world/scene_<name>.png, from its left and its top). Set by looking at that picture.
OUTLINES = {
    "study": {
        "atlas": [(0.125, 0.495), (0.34, 0.445), (0.415, 0.455), (0.54, 0.70), (0.525, 0.735), (0.36, 0.775), (0.355, 0.81),
                  (0.31, 0.815), (0.30, 0.785), (0.245, 0.795), (0.15, 0.60)],
        "folded_map": [(0.59, 0.16), (0.66, 0.165), (0.92, 0.24), (0.915, 0.30), (0.85, 0.545), (0.77, 0.545), (0.515, 0.455), (0.515, 0.42)],
        "candlestick": [(0.66, 0.60), (0.71, 0.585), (0.76, 0.60), (0.76, 0.655), (0.80, 0.65), (0.845, 0.635), (0.89, 0.67), (0.885, 0.72),
                        (0.84, 0.755), (0.80, 0.79), (0.72, 0.82), (0.63, 0.80), (0.58, 0.75), (0.575, 0.70), (0.60, 0.665), (0.665, 0.65)],
    },
    "post": {
        "letter": [(0.155, 0.69), (0.365, 0.63), (0.445, 0.78), (0.24, 0.87), (0.21, 0.855)],
        "spool": [(0.665, 0.53), (0.69, 0.50), (0.74, 0.49), (0.79, 0.505), (0.805, 0.545), (0.84, 0.525), (0.85, 0.545), (0.81, 0.60),
                  (0.80, 0.65), (0.825, 0.69), (0.80, 0.72), (0.735, 0.735), (0.67, 0.72), (0.65, 0.69), (0.675, 0.65), (0.67, 0.58)],
        "pins": [(0.625, 0.18), (0.69, 0.185), (0.91, 0.245), (0.905, 0.30), (0.87, 0.505), (0.80, 0.50), (0.60, 0.465), (0.60, 0.42)],
    },
    "lookout": {
        "spyglass": [(0.10, 0.19), (0.13, 0.115), (0.19, 0.09), (0.26, 0.115), (0.33, 0.155), (0.44, 0.215), (0.50, 0.255), (0.51, 0.30),
                     (0.47, 0.345), (0.42, 0.335), (0.395, 0.36), (0.44, 0.43), (0.435, 0.48), (0.35, 0.51), (0.27, 0.49), (0.255, 0.43),
                     (0.31, 0.385), (0.30, 0.33), (0.27, 0.295), (0.17, 0.285), (0.12, 0.25)],
        "pocket_compass": [(0.10, 0.47), (0.13, 0.42), (0.185, 0.405), (0.245, 0.43), (0.265, 0.49), (0.25, 0.535), (0.32, 0.545), (0.36, 0.60),
                           (0.355, 0.655), (0.31, 0.70), (0.25, 0.715), (0.195, 0.70), (0.165, 0.655), (0.17, 0.59), (0.125, 0.555), (0.10, 0.515)],
        "ledger": [(0.555, 0.485), (0.60, 0.455), (0.66, 0.50), (0.775, 0.53), (0.82, 0.50), (0.885, 0.49), (0.86, 0.555), (0.80, 0.64),
                   (0.785, 0.685), (0.81, 0.72), (0.815, 0.79), (0.74, 0.825), (0.68, 0.80), (0.685, 0.73), (0.60, 0.705), (0.565, 0.75),
                   (0.535, 0.735), (0.545, 0.69), (0.44, 0.69), (0.445, 0.645), (0.48, 0.625)],
    },
    "workshop": {
        "dividers": [(0.235, 0.11), (0.27, 0.095), (0.30, 0.115), (0.335, 0.17), (0.33, 0.215), (0.365, 0.29), (0.37, 0.33), (0.41, 0.335),
                     (0.42, 0.405), (0.20, 0.455), (0.16, 0.42), (0.16, 0.37), (0.20, 0.355), (0.195, 0.30), (0.24, 0.20), (0.235, 0.15)],
        "toolroll": [(0.375, 0.70), (0.50, 0.535), (0.555, 0.53), (0.60, 0.57), (0.80, 0.575), (0.885, 0.61), (0.905, 0.66), (0.855, 0.855),
                     (0.80, 0.87), (0.56, 0.81), (0.46, 0.80), (0.45, 0.865), (0.40, 0.885), (0.345, 0.865), (0.345, 0.83), (0.28, 0.815),
                     (0.27, 0.775), (0.30, 0.745), (0.37, 0.745)],
    },
}
# A painted scene's spots: "study" -> "candle" -> where the candle's foot stands (as above), the candle's
# width and a frame of the flame's (parts of the picture's side).
# (the study's candlestick, measured on the game's picture of the scene: its socket's hole is 0.068 wide
# about u 0.697, and the hole's front edge is lowest at v 0.619. The candle is a hair narrower than the
# hole and its round foot lies along that front edge, so it stands in the socket and not on its rim.)
SPOTS = {"study": {"candle": (0.697, 0.620, 0.066, 0.055)}}


def slab_standin(side):
    """A scene's slab: a rounded square of dark walnut with a fat gold rim."""
    rng = np.random.default_rng(1212)
    cover = rounded(side, side, side * 0.10)
    inner = rounded(side, side, side * 0.10, side * 0.035)
    grain = noise(rng, side, side, 60, 5) - 0.5
    wood = np.array([50, 33, 22], np.float32) + grain[..., None] * 20
    yy, xx = np.mgrid[0:side, 0:side].astype(np.float32) / side
    gold = np.array([232, 190, 92], np.float32) - ((xx + yy) / 2)[..., None] * np.array([92, 86, 50], np.float32)
    rgb = wood * inner[..., None] + gold * (1 - inner[..., None])
    step = max(2, side // 256)
    rgb += np.clip(cover - slid(cover, step, step), 0, 1)[..., None] * 50 - np.clip(cover - slid(cover, -step, -step), 0, 1)[..., None] * 60
    # (the rim's inner edge throws a little shade on the wood)
    rgb -= np.clip(slid(1 - inner, step * 2, step * 2) * inner, 0, 1)[..., None] * 18
    return np.dstack([np.clip(rgb, 0, 255), cover * 255]).astype(np.uint8)


def over(under, top):
    return np.asarray(Image.alpha_composite(Image.fromarray(under), Image.fromarray(top))).copy()


def put(rgba, cx, cy, size):
    """A thing's picture (the thing takes THING_PART of it) laid on an empty scene so the thing is `size`
    pixels, its middle at cx, cy."""
    full = max(2, round(size / THING_PART))
    layer = Image.new("RGBA", (SCENE, SCENE), (0, 0, 0, 0))
    layer.paste(Image.fromarray(rgba).resize((full, full), Image.LANCZOS), (round(cx - full / 2), round(cy - full / 2)))
    return np.asarray(layer).copy()


def piece(base, mask):
    """An icon's piece of its scene: the scene within the icon's outline (soft at its edge), with a little
    round it, as a picture of its own; its box in the scene and the box that takes the mouse (parts of the
    scene's picture: left, top, right, bottom)."""
    ys, xs = np.nonzero(mask > 0.06)
    x0, y0 = max(0, xs.min() - PIECE_PAD), max(0, ys.min() - PIECE_PAD)
    x1, y1 = min(SCENE, xs.max() + 1 + PIECE_PAD), min(SCENE, ys.max() + 1 + PIECE_PAD)
    crop = base[y0:y1, x0:x1].copy()
    crop[..., 3] = np.clip(crop[..., 3].astype(np.float32) * mask[y0:y1, x0:x1], 0, 255).astype(np.uint8)
    ys, xs = np.nonzero(mask > 0.5)
    mx, my = (xs.min() + xs.max() + 1) / 2, (ys.min() + ys.max() + 1) / 2
    hw, hh = (xs.max() + 1 - xs.min()) * HIT / 2, (ys.max() + 1 - ys.min()) * HIT / 2
    return (sized(crop, PIECE, PIECE), (x0 / SCENE, y0 / SCENE, x1 / SCENE, y1 / SCENE),
            ((mx - hw) / SCENE, (my - hh) / SCENE, (mx + hw) / SCENE, (my + hh) / SCENE))


def scene(name, icons, notes):
    """A corner scene: its picture (the painted one, art/.../table/scene_<name>.png on magenta, else a stand-in
    built from the things' pictures on a slab), each icon's piece with its boxes, its spots, and whether it
    is hand-made."""
    span = SCENE * SCENE_PART
    edge = (SCENE - span) / 2
    mine = hand("scene_" + name)
    masks, spots, order = {}, {}, [i[0] for i in icons]
    if mine is not None:
        base = in_the_middle(mine, SCENE, SCENE_PART)
        for icon, cx, cy, size, _turn in icons:
            m = Image.new("L", (SCENE, SCENE), 0)
            outline = OUTLINES.get(name, {}).get(icon)
            if outline:
                ImageDraw.Draw(m).polygon([(u * SCENE, v * SCENE) for u, v in outline], fill=255)
            else:
                notes.append("scene_%s: no outline for %s yet (OUTLINES): its planned place is used" % (name, icon))
                r = size * span / 2
                ImageDraw.Draw(m).ellipse([edge + cx * span - r, edge + cy * span - r, edge + cx * span + r, edge + cy * span + r], fill=255)
            masks[icon] = blur(np.asarray(m, np.float32) / 255, 4)
    else:
        base = np.zeros((SCENE, SCENE, 4), np.uint8)
        slab = Image.fromarray(slab_standin(round(span)))
        img = Image.fromarray(base)
        img.paste(slab, (round(edge), round(edge)))
        base = np.asarray(img).copy()
        for icon, cx, cy, size, turn in icons:
            layers = [put(thing(icon, turn, 512)[0][:, :512], edge + cx * span, edge + cy * span, size * span)]
            if icon == "ledger":
                k, dx, dy = QUILL
                layers.append(put(thing("quill", 0, 512)[0][:, :512], edge + (cx + dx * size) * span, edge + (cy + dy * size) * span, k * size * span))
            cover = np.zeros((SCENE, SCENE), np.float32)
            for layer in layers:
                base = over(base, with_shadow(layer, *ICON_SHADOW))
                cover = np.maximum(cover, layer[..., 3].astype(np.float32) / 255)
            masks[icon] = np.clip(blur(cover, 3) * 1.8, 0, 1)
    # where the candle stands (the study): a painted scene's from SPOTS, else in the stand-in candlestick's socket
    for icon, cx, cy, size, _turn in icons:
        if icon != "candlestick":
            continue
        told = SPOTS.get(name, {}).get("candle")
        if told:
            spots["candle"] = told
            continue
        if mine is not None:
            notes.append("scene_%s: where the candle stands is not set yet (SPOTS): the stand-in's place is used" % name)
        n = 512
        stick = thing(icon, 0, n)[0][:, :n]
        hand_stick = os.path.exists(os.path.join(ART_IN, "candlestick.png"))
        x, y, w, h = box_of(stick)
        if hand_stick:
            fx, fy = CANDLE_SOCKET
        else:
            dx, dy, dw, dh = box_of(drawn.candlestick(n))
            fx = (drawn.CANDLE_SOCKET[0] * n / drawn.BIG - dx) / dw
            fy = (drawn.CANDLE_SOCKET[1] * n / drawn.BIG - dy) / dh
        full = size * span / THING_PART
        u = (edge + cx * span + ((x + fx * w) / n - 0.5) * full) / SCENE
        v = (edge + cy * span + ((y + fy * h) / n - 0.5) * full) / SCENE
        spots["candle"] = (u, v, STICK_CANDLE[0] * size * SCENE_PART, STICK_CANDLE[1] * size * SCENE_PART)
    pieces = {icon: piece(base, masks[icon]) for icon in order}
    if mine is not None:
        # (the icons' pieces are cut before this: a piece swollen over its scene has no edge of its own)
        base = bevel(base, SCENE_EDGE[0], SCENE_EDGE[1], SCENE_EDGE[2], 0.4)
        return with_shadow(with_shadow(base, *SCENE_TOUCH), *SCENE_CAST), pieces, spots, True
    return with_shadow(base, *SCENE_SHADOW), pieces, spots, False


def worn(mask, r):
    """A cover (0 or 1) with r pixels taken off all round. Past the picture's right edge counts as covered,
    past its other edges as bare."""
    m = (mask > 0.5).astype(np.float32)
    m = np.pad(m, ((0, 0), (0, r)), constant_values=1.0)
    m = np.pad(m, ((r, r), (r, 0)))
    k = 2 * r + 1
    for axis in (0, 1):
        c = np.cumsum(m, axis=axis)
        c = np.concatenate([np.zeros_like(np.take(c, [0], axis)), c], axis)
        n = m.shape[axis]
        total = np.take(c, np.arange(k, n + 1), axis) - np.take(c, np.arange(0, n - k + 1), axis)
        m = (total >= k - 0.5).astype(np.float32)
    return m


def side_standin():
    """The board's left side: a slab of the board's stone. A fat round rim runs along its left, its top and
    its foot, and swells outward round each corner; a slimmer lip runs along its right edge, by the mat; and
    all inside them is one sunken field, in whose corners the scenes sit. Lit from straight above, as it is
    mirrored for the right side."""
    w, h = SIDE_W, SIDE_H
    rim, lip, inset = round(SIDE_RIM * w), round(SIDE_LIP * w), SIDE_INSET * w
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    v = yy / (h - 1)

    def step(a, b, t):
        t = np.clip((t - a) / (b - a), 0, 1)
        return t * t * (3 - 2 * t)

    # (between the two lobes the outer edge is set in; each lobe ends in a short cusp, inside its corner's block)
    set_in = inset * step(SIDE_CUT - 0.07, SIDE_CUT - 0.035, v) * (1 - step(1 - SIDE_CUT + 0.035, 1 - SIDE_CUT + 0.07, v))
    cover = rounded(w + 96, h, 56)[:, :w] * np.clip(xx - set_in + 0.5, 0, 1)
    inner = worn(cover, rim) * np.clip(w - lip - xx, 0, 1)
    inner = np.clip((blur(inner, 5) - 0.5) * 5 + 0.5, 0, 1) * np.clip(w - lip - xx, 0, 1)
    hump = blur(np.clip(cover - inner, 0, 1), rim * 0.3)
    hump = hump / max(1e-6, float(hump.max()))
    raised = stone(h, w, 51, STONE_RIM) * (0.54 + 0.58 * hump[..., None])
    foot = blur(1 - inner, 11.0)
    field = stone(h, w, 52, BOARD_FIELD, 0.14) * (1 - 0.55 * foot[..., None])
    rgb = raised * (1 - inner[..., None]) + field * inner[..., None]
    rng = np.random.default_rng(53)
    for _ in range(22):                                     # (chips out of the rim's outer edge)
        t, edge = rng.random(), rng.integers(0, 4)
        cx, cy = ((t * w, 3), (t * w, h - 4), (3 + inset * (0.3 < t < 0.7), t * h), (3 + inset * (0.3 < t < 0.7), t * h))[edge]
        chip = np.clip(1 - np.hypot(xx - cx, yy - cy) / (5.0 + 7 * rng.random()), 0, 1)[..., None]
        rgb = rgb * (1 - 0.4 * chip * (1 - inner[..., None]))
    return np.dstack([np.clip(rgb, 0, 255), np.clip(cover, 0, 1) * 255]).astype(np.uint8)


def side():
    """The board's left side, and whether it is hand-made (`side.png`: cut from its green, and cropped to
    what is drawn, so the lobes of its rim reach the picture's left edge)."""
    global SIDE_CUT, SIDE_SCENE, SIDE_SHAPE
    mine = hand("side")
    if mine is not None:
        SIDE_CUT, SIDE_SCENE = SIDE_HAND
        SIDE_SHAPE = mine.shape[1] / mine.shape[0]
        rgba = sized(mine, SIDE_W, SIDE_H)
        # (its field is sunk: what is dark enough within the rim, which casts its shade down into it; and its
        # outline is raised. The light is from straight above: the right side is this one mirrored.)
        luma = blur(rgba[..., :3].astype(np.float32).mean(axis=2), 2.0)
        x0, x1, y0, y1 = SIDE_FIELD
        within = np.zeros((SIDE_H, SIDE_W), np.float32)
        within[round(y0 * SIDE_H):round(y1 * SIDE_H), round(x0 * SIDE_W):round(x1 * SIDE_W)] = 1
        field = blur(np.clip((SIDE_FIELD_DARK - luma) / 10, 0, 1) * within, 2.5)
        rgba = sunk(rgba, field, SIDE_SUNK[0], SIDE_SUNK[1], SIDE_SUNK[2], SIDE_SUNK[3])
        return bevel(rgba, SIDE_EDGE[0], SIDE_EDGE[1], SIDE_EDGE[2]), True
    return side_standin(), False


def side_shade(rgba):
    """A side's shadow: its outline with room round it, slid down, blurred, in black; and what Things.lua
    needs to lay it: the room (parts of the side's width) and how much of the picture's height a corner
    block takes."""
    pad, drop, soft, dark = SIDE_SHADE
    # (a pixel across is the side's width / SIDE_W; a pixel down is the side's height / SIDE_H, and the side
    # is its width / SIDE_SHAPE high)
    across, down = SIDE_W, SIDE_H * SIDE_SHAPE
    ph, pv = round(pad * across), round(pad * down)
    a = np.zeros((SIDE_H + 2 * pv, SIDE_W + 2 * ph), np.float32)
    a[pv:pv + SIDE_H, ph:ph + SIDE_W] = rgba[..., 3].astype(np.float32) / 255
    a = blur(slid(a, 0, round(drop * down)), soft * (across + down) / 2) * dark
    small = Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8)).resize((SIDE_SHADE_W, SIDE_SHADE_H), Image.LANCZOS)
    out = np.zeros((SIDE_SHADE_H, SIDE_SHADE_W, 4), np.uint8)
    out[..., 3] = np.asarray(small)
    return out, pad, (pv + SIDE_CUT * SIDE_H) / (SIDE_H + 2 * pv)


def apart(hits):
    """The boxes that take the mouse, so that no two in a scene share a place: where two lie over each other,
    each gives up its half of what they share, along the side where that is least."""
    hits = [list(h) for h in hits]
    for i in range(len(hits)):
        for j in range(i + 1, len(hits)):
            a, b = hits[i], hits[j]
            w, h = min(a[2], b[2]) - max(a[0], b[0]), min(a[3], b[3]) - max(a[1], b[1])
            if w <= 0 or h <= 0:
                continue
            k = 0 if w < h else 1                       # (left and right, or top and bottom)
            first, second = (a, b) if a[k] + a[k + 2] < b[k] + b[k + 2] else (b, a)
            mid = (max(a[k], b[k]) + min(a[k + 2], b[k + 2])) / 2
            first[k + 2], second[k] = mid - 0.002, mid + 0.002
    return [tuple(h) for h in hits]


def board(notes):
    """The four scenes: the pictures to write (each scene's and each icon's piece), what TableArt.lua says of
    them, and which are hand-made."""
    pictures, told, mine = {}, [], []
    for name, corner, icons in SCENES:
        pic, pieces, spots, hand_made = scene(name, icons, notes)
        pictures["scene_" + name] = pic
        pictures["shade_" + name] = scene_shade(pic)
        if hand_made:
            mine.append("scene_" + name)
        entry = {"name": name, "corner": corner, "icons": [], "spots": spots}
        hits = apart([pieces[i[0]][2] for i in icons])
        for (icon, _cx, _cy, _size, _turn), hit in zip(icons, hits):
            rgba, box, _hit = pieces[icon]
            pictures["%s_%s" % (name, icon)] = rgba
            entry["icons"].append((icon, box, hit))
        told.append(entry)
    return pictures, told, mine


def ring_numbers():
    """The ring's numbers from Art.lua (globe_art.py writes them): cx, cy, inner, top, bottom; None without."""
    text = open(os.path.join(ADDON, "Art.lua"), encoding="utf-8").read()
    line = re.search(r"ns\.RING = \{(.*?)\}", text)
    if not line:
        return None
    return {k: float(v) for k, v in re.findall(r"(\w+) = ([0-9.]+)", line.group(1))}


def write_lua(has_ring, scenes, candle_shape, side_shade_numbers):
    lines = [
        "-- Globe (Thread): the table's pictures, and how each is laid (made by tools/globe_table.py; not edited by hand).",
        "local ADDON, ns = ...",
        "local T = 'Interface\\\\AddOns\\\\' .. ADDON .. '\\\\Art\\\\Table\\\\'",
        "ns.TABLE = {",
        "\t-- the table top: its width against its height (it is laid to cover the window, cut at its edges)",
        "\ttable = { file = T .. 'table', shape = %g }," % (TABLE_W / TABLE_H),
        "\t-- the mat: how much of its picture's side the mat itself takes (the rest is its shadow's room)",
        "\tmat = { file = T .. 'mat', part = %.4f }," % MAT_PART,
    ]
    if has_ring:
        lines += [
            "\t-- the ring's shadow: its picture against the ring's, and how far it is slid right and up (parts of the ring's side)",
            "\tring = { file = T .. 'ringshadow', scale = %.4f, slide = { %.4f, %.4f } }," % ((RING_SCALE,) + RING_SLIDE),
        ]
    lines += ["\t-- the board's side beside the mat: the left one's picture (the right one is it mirrored), its width against",
              "\t-- its height, how wide a side is at most (a part of the picture's height), how far its lip lies over the",
              "\t-- mat's edge (a part of the window's height), how much of its picture's height each of its two corners is",
              "\t-- (drawn at their own shape; what is between them is drawn as long as the picture is high), and where a",
              "\t-- scene sits in its corner: from the side's outer edge, from its top (an upper scene), from its foot (a",
              "\t-- lower one), and how large (parts of the side's width)",
              "\tside = { file = T .. 'side', shape = %.4f, most = %.4f, over = %.4f, cut = %.4f, scene = { %.4f, %.4f, %.4f, %.4f },"
              % ((SIDE_SHAPE, SIDE_MOST, SIDE_OVER, SIDE_CUT) + SIDE_SCENE),
              "\t\t-- its shadow, laid under it: a picture of the side with room round it (pad: parts of the side's width),",
              "\t\t-- of which a corner block takes so much of the height (cut)",
              "\t\tshade = { file = T .. 'side_shade', pad = %.4f, cut = %.4f } }," % side_shade_numbers,
              "\t-- the corner scenes: each a square picture set into its corner of the board's side (T or B, then L",
              "\t-- or R). An icon: its name (what it does: Things.lua), its piece of the scene, the piece's box in the",
              "\t-- scene's picture and the box that takes the mouse (parts of the picture: left, top, right, bottom)",
              "\tscenes = {"]
    candle_at = None
    for entry in scenes:
        lines.append("\t\t%s = { file = T .. 'scene_%s', corner = '%s', shade = { file = T .. 'shade_%s', size = %.4f }, icons = {"
                     % (entry["name"], entry["name"], entry["corner"], entry["name"], SHADE_SPAN))
        for icon, box, hit in entry["icons"]:
            lines.append("\t\t\t{ name = '%s', file = T .. '%s_%s', box = { %.4f, %.4f, %.4f, %.4f }, hit = { %.4f, %.4f, %.4f, %.4f } },"
                         % ((icon, entry["name"], icon) + tuple(box) + tuple(hit)))
        lines.append("\t\t} },")
        if "candle" in entry["spots"]:
            candle_at = (entry["name"],) + tuple(entry["spots"]["candle"])
    lines += ["\t},", "\t-- the scenes in the order they settle as the window opens",
              "\tsceneOrder = { %s }," % ", ".join("'%s'" % e["name"] for e in scenes)]
    lines += [
        "\t-- the fittings: a gold button's ends (parts of its picture's width); a panel's corners (parts of its",
        "\t-- width and height); the frame's corners (four in one picture), its upper and lower sides (one above the",
        "\t-- other, repeating along the side) and its left and right ones (side by side), how many points across the",
        "\t-- moulding is drawn, how many points of a side one picture covers, and half a pixel of a side's picture",
        "\tfit = {",
        "\t\ttab = { file = T .. 'tab', ends = %.4f, shape = %g }," % (TAB_END / TAB_W, TAB_W / TAB_H),
        "\t\tknob = { file = T .. 'knob' },",
        "\t\tgrip = { file = T .. 'grip' },",
        "\t\tthumb = { file = T .. 'thumb' },",
        "\t\tglint = { file = T .. 'glint' },",
        "\t\tfolio = { file = T .. 'folio', u = %.4f, v = %.4f%s }," % (FOLIO_CORNER / FOLIO_W, FOLIO_CORNER / FOLIO_H,
                                                                       ", corner = %d, out = %d" % (PANEL_CORNER, PANEL_OUT) if PANEL_HAND else ""),
        "\t\tframe = { corners = T .. 'frame_c', across = T .. 'frame_h', down = T .. 'frame_v', mould = %d, run = %d, half = %.5f },"
        % (FRAME_MOULD, FRAME_MOULD * FRAME_RUN // MOULD, 0.5 / (2 * MOULD)),
        "\t},",
        "\t-- the light (Life.lua). The candle: its picture's width against its height, the scene it stands in and",
        "\t-- where its foot stands there (parts of the scene's picture, from its left and its top), its width",
        "\t-- against the scene's side, how much of it is its top and its foot (kept as it burns down), how far under",
        "\t-- its top the flame stands, and how short it burns. The flame: its frames across and down, a frame's",
        "\t-- width against the scene's side and against its own height, and where its foot is in a frame. The",
        "\t-- candle's pool, the window's light and the smoke of a candle put out.",
        "\tlight = {",
        "\t\tcandle = { file = T .. 'candle', shape = %.4f, scene = '%s', at = { %.4f, %.4f }, wide = %.4f, top = %.4f, foot = %.4f, wick = %.4f, least = %.4f },"
        % (candle_shape, candle_at[0], candle_at[1], candle_at[2], candle_at[3], CANDLE_TOP, CANDLE_FOOT, CANDLE_WICK, CANDLE_LEAST),
        "\t\tflame = { file = T .. 'flame', across = %d, down = %d, wide = %.4f, shape = %.4f, foot = %.4f },"
        % (FLAME_ACROSS, FLAME_DOWN, candle_at[4], FLAME_W / FLAME_H, FLAME_FOOT),
        "\t\tpool = { file = T .. 'pool' },",
        "\t\tday = { file = T .. 'daylight' },",
        "\t\tsmoke = { file = T .. 'smoke' },",
        "\t},",
        "}",
        "",
    ]
    with open(os.path.join(ADDON, "TableArt.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


def look(pictures, numbers, night=False):
    """The whole scene as a 1920 x 1080 screen would show it, laid out as Table.lua, Things.lua and Life.lua lay
    it: by day (world/look_table.png), or by night with the candle lit (world/look_table_night.png)."""
    W, H = 1920, 1080
    R = ring_numbers()
    scene = Image.fromarray(pictures["table"]).resize((2 * H, H), Image.LANCZOS).crop(((2 * H - W) // 2, 0, (2 * H + W) // 2, H))

    def lay(rgba, cx, cy, side, show=1.0):
        img = Image.fromarray(rgba).resize((max(1, round(side)), max(1, round(side))), Image.LANCZOS)
        if show < 1:
            img.putalpha(img.getchannel("A").point(lambda v: int(v * show)))
        scene.alpha_composite(img, (round(cx - side / 2), round(cy - side / 2)))

    vw, vh = W - 20, H - 64                                  # (Globe.lua: the picture in its window)
    vx, vy = 10 + vw / 2, 30 + vh / 2
    if R:
        span = min(vh - 16, 0.95 * H)                        # (Table.lua: ROOM)
        side = min(span / (R["bottom"] - R["top"]), vw)
        lift = (R["bottom"] + R["top"] - 2 * R["cy"]) * side / 2
        gx, gy = vx, vy - lift                               # the globe's middle
        mid = (R["top"] + R["bottom"]) / 2
        lay(pictures["mat"], gx + (0.5 - R["cx"]) * side, gy + (mid - R["cy"]) * side,
            1.03 * (R["bottom"] - R["top"]) * side / MAT_PART)      # (Table.lua: MAT)
        rx, ry = gx + (0.5 - R["cx"]) * side, gy + (0.5 - R["cy"]) * side
        if "ringshadow" in pictures:
            lay(pictures["ringshadow"], rx + RING_SLIDE[0] * side, ry - RING_SLIDE[1] * side, side * RING_SCALE)
        ball = R["inner"] * side / 1.03
        ImageDraw.Draw(scene).ellipse([gx - ball, gy - ball, gx + ball, gy + ball], fill=(176, 186, 180, 255))
        ring, _ = read_blp(os.path.join(ADDON, "Art", "ring.blp"))
        lay(ring, rx, ry, side)
    def lit(rgba, left, top, w, h, much, tint=(1, 1, 1)):
        """A light added to the scene (Life.lua's pool and window light), as much of it as is in the picture."""
        nonlocal scene
        img = np.asarray(Image.fromarray(rgba).resize((max(1, round(w)), max(1, round(h))), Image.BICUBIC), np.float32)
        x0, y0 = round(left), round(top)
        a0, b0, a1, b1 = max(0, x0), max(0, y0), min(W, x0 + img.shape[1]), min(H, y0 + img.shape[0])
        if a1 <= a0 or b1 <= b0:
            return
        part = img[b0 - y0:b1 - y0, a0 - x0:a1 - x0]
        base = np.asarray(scene, np.float32).copy()
        base[b0:b1, a0:a1, :3] += part[..., 3:4] * much * np.array(tint, np.float32)
        scene = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))

    # the board's side at each side of the mat, and where a scene sits in it (Things.lua)
    room = (vw - 1.03 * (R["bottom"] - R["top"]) * side) / 2 if R else 0
    lap = SIDE_OVER * H
    slab_w = round(min(room, SIDE_MOST * vh) + lap)
    slab = Image.fromarray(pictures["side"])
    cut = round(SIDE_CUT * SIDE_H)
    corner = min(round(SIDE_CUT / SIDE_SHAPE * slab_w), round(vh / 2))
    # (its shadow first, as Things.lua lays it: the same three blocks, with room round them)
    shade = Image.fromarray(pictures["side_shade"])
    pad = round(numbers["side_pad"] * slab_w)
    scut = round(numbers["side_shade_cut"] * SIDE_SHADE_H)
    under = Image.new("RGBA", (slab_w + 2 * pad, round(vh) + 2 * pad))
    under.paste(shade.crop((0, 0, SIDE_SHADE_W, scut)).resize((slab_w + 2 * pad, pad + corner), Image.BICUBIC), (0, 0))
    under.paste(shade.crop((0, scut, SIDE_SHADE_W, SIDE_SHADE_H - scut)).resize((slab_w + 2 * pad, round(vh) - 2 * corner), Image.BICUBIC), (0, pad + corner))
    under.paste(shade.crop((0, SIDE_SHADE_H - scut, SIDE_SHADE_W, SIDE_SHADE_H)).resize((slab_w + 2 * pad, pad + corner), Image.BICUBIC), (0, pad + round(vh) - corner))
    block = Image.new("RGBA", (slab_w, round(vh)))
    block.paste(slab.crop((0, 0, SIDE_W, cut)).resize((slab_w, corner), Image.LANCZOS), (0, 0))
    block.paste(slab.crop((0, cut, SIDE_W, SIDE_H - cut)).resize((slab_w, round(vh) - 2 * corner), Image.LANCZOS), (0, corner))
    block.paste(slab.crop((0, SIDE_H - cut, SIDE_W, SIDE_H)).resize((slab_w, corner), Image.LANCZOS), (0, round(vh) - corner))
    left_x = round(10 + room + lap) - slab_w                  # the left side's outer edge
    right_x = round(10 + vw - room - lap)                   # the right side's lip
    for x, mirrored in ((left_x, False), (right_x, True)):
        piece = under.transpose(Image.FLIP_LEFT_RIGHT) if mirrored else under
        # (only what lies in the window is drawn)
        box = (max(0, pad - x), max(0, pad - 30), min(piece.width, W - x + pad), min(piece.height, H - 30 + pad))
        scene.alpha_composite(piece.crop(box), (x - pad + box[0], 30 - pad + box[1]))
    scene.alpha_composite(block, (left_x, 30))
    scene.alpha_composite(block.transpose(Image.FLIP_LEFT_RIGHT), (right_x, 30))
    S = SIDE_SCENE[3] * slab_w

    def corner_of(where):
        x = left_x + SIDE_SCENE[0] * slab_w if where[1] == "L" else right_x + slab_w - SIDE_SCENE[0] * slab_w - S
        return x, 30 + (SIDE_SCENE[1] * slab_w if where[0] == "T" else vh - SIDE_SCENE[2] * slab_w - S)

    # where the candle stands, and its flame (Life.lua)
    study = [e for e in numbers["scenes"] if "candle" in e["spots"]][0]
    u, v, wide, flame_wide = study["spots"]["candle"]
    x0, y0 = corner_of(study["corner"])
    fx, fy = x0 + u * S, y0 + v * S
    cw = wide * S
    ch = cw / numbers["candle"]
    flame_x, flame_y = fx, fy - ch + CANDLE_WICK * ch
    # the light on the table, under the scenes: the window's by day (the moon's, faint, by night), the candle's pool by night
    if night:
        dark = Image.new("RGBA", (W, H), (5, 8, 20, round(255 * 0.30)))     # (Life.lua: NIGHT)
        scene.alpha_composite(dark)
    lit(pictures["daylight"], 0, 0, H, H, 0.05 if night else 0.20, (0.55, 0.68, 1.0) if night else (1, 0.96, 0.84))
    if night:
        lit(pictures["pool"], flame_x - 1.2 * S, flame_y - 1.2 * S, 2.4 * S, 2.4 * S, 0.60, (1, 0.80, 0.50))
    for entry in numbers["scenes"]:
        x0, y0 = corner_of(entry["corner"])
        wide = round(S * SHADE_SPAN)
        scene.alpha_composite(Image.fromarray(pictures["shade_" + entry["name"]]).resize((wide, wide), Image.BICUBIC),
                              (round(x0 - (wide - S) / 2), round(y0 - (wide - S) / 2)))
        pic = np.asarray(Image.fromarray(pictures["scene_" + entry["name"]]).resize((round(S), round(S)), Image.LANCZOS), np.float32).copy()
        if night:
            # (Things.lua: a scene is darker by night, the candle's own less so and warmed by it)
            lit_by = 1.0 if entry is study else 0.0
            pic[..., :3] *= np.array([0.68, 0.70, 0.72], np.float32) + lit_by * 0.19
            pic[..., :3] += pic[..., :3] * lit_by * 0.22 * np.array([1, 0.80, 0.50], np.float32)
        scene.alpha_composite(Image.fromarray(np.clip(pic, 0, 255).astype(np.uint8)), (round(x0), round(y0)))
    img = Image.fromarray(pictures["candle"]).resize((max(1, round(cw)), max(1, round(ch))), Image.LANCZOS)
    scene.alpha_composite(img, (round(fx - cw / 2), round(fy - ch)))
    if night:
        fw = flame_wide * S
        fh = fw * FLAME_H / FLAME_W
        frame = Image.fromarray(pictures["flame"][:FLAME_H, :FLAME_W]).resize((round(fw), round(fh)), Image.LANCZOS)
        scene.alpha_composite(frame, (round(flame_x - fw / 2), round(flame_y - fh * FLAME_FOOT)))
        lit(pictures["pool"], flame_x - 2 * fw, flame_y - fh / 2 - 2 * fw, 4 * fw, 4 * fw, 0.45, (1, 0.80, 0.50))
    # (the candle's shade: as by day, or as by night)
    shade, _ = read_blp(os.path.join(more.FX, "light.blp"))
    dark = Image.fromarray(shade).resize((W, H), Image.BICUBIC)
    dark.putalpha(dark.getchannel("A").point(lambda v: int(v * (0.68 if night else 0.34))))
    scene.alpha_composite(dark)
    scene.convert("RGB").save(os.path.join(WORLD, "look_table_night.png" if night else "look_table.png"))


def look_window(pictures):
    """A window of 840 x 664 with its fittings, as Fittings.lua lays them (world/look_window.png): the frame,
    the gold buttons with their words, the knob, the corner it is sized by, and the quest log's tablet of stone."""
    from PIL import ImageFont
    W, H, side_w = 840, 664, 262
    scene = Image.fromarray(pictures["table"]).resize((2 * H, H), Image.LANCZOS).crop(((2 * H - W) // 2, 0, (2 * H + W) // 2, H))
    scene = scene.convert("RGBA")
    try:
        font = ImageFont.truetype("georgiab.ttf", 12)
    except OSError:
        font = ImageFont.load_default()

    def paste(rgba, x, y, w, h):
        scene.alpha_composite(Image.fromarray(rgba).resize((max(1, round(w)), max(1, round(h))), Image.LANCZOS), (round(x), round(y)))

    def nine(rgba, x, y, w, h, cu, cv, corner):
        ph, pw = rgba.shape[:2]
        us, vs = (0, round(cu * pw), pw - round(cu * pw), pw), (0, round(cv * ph), ph - round(cv * ph), ph)
        xs, ys = (x, x + corner, x + w - corner, x + w), (y, y + corner, y + h - corner, y + h)
        for i in range(3):
            for j in range(3):
                paste(rgba[vs[j]:vs[j + 1], us[i]:us[i + 1]], xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])

    def button(words, x, y, w, h=22):
        t, end = pictures["tab"], round(h * TAB_END / TAB_H)
        paste(t[:, :TAB_END], x, y, end, h)
        paste(t[:, TAB_END:TAB_W - TAB_END], x + end, y, w - 2 * end, h)
        paste(t[:, TAB_W - TAB_END:], x + w - end, y, end, h)
        d = ImageDraw.Draw(scene)
        box = d.textbbox((0, 0), words, font=font)
        tx, ty = x + (w - (box[2] - box[0])) / 2, y + (h - (box[3] - box[1])) / 2 - box[1]
        d.text((tx + 1, ty + 1), words, font=font, fill=(250, 226, 160, 150))
        d.text((tx, ty), words, font=font, fill=(52, 30, 10, 255))

    # the quest log's tablet at the right of the picture, and the frame round the window
    out, corner = (PANEL_OUT, PANEL_CORNER) if PANEL_HAND else (0, 24)
    nine(pictures["folio"], W - 10 - 256 - out, 30 - out, 256 + 2 * out, H - 64 + 2 * out, FOLIO_CORNER / FOLIO_W, FOLIO_CORNER / FOLIO_H, corner)
    m, run = FRAME_MOULD, FRAME_MOULD * FRAME_RUN // MOULD
    h_piece, v_piece, c_piece = pictures["frame_h"], pictures["frame_v"], pictures["frame_c"]
    for x in range(2 * m, W - 2 * m, run):
        w = min(run, W - 2 * m - x)
        part = round(FRAME_RUN * w / run)
        paste(h_piece[:MOULD, :part], x, 0, w, m)
        paste(h_piece[MOULD:, :part], x, H - m, w, m)
    for y in range(2 * m, H - 2 * m, run):
        h = min(run, H - 2 * m - y)
        part = round(FRAME_RUN * h / run)
        paste(v_piece[:part, :MOULD], 0, y, m, h)
        paste(v_piece[:part, MOULD:], W - m, y, m, h)
    c = 2 * MOULD
    for i, (x, y) in enumerate(((0, 0), (W - 2 * m, 0), (0, H - 2 * m), (W - 2 * m, H - 2 * m))):
        paste(c_piece[(i // 2) * c:(i // 2 + 1) * c, (i % 2) * c:(i % 2 + 1) * c], x, y, 2 * m, 2 * m)
    for words, x, w in (("Go To", 8, 64), ("Route", 76, 64), ("Show", 144, 64), ("Quest Log", 212, 80)):
        button(words, x, 4, w)
    button("World Map", W - 130 - 84, 4, 84)
    button("Full Screen", W - 30 - 96, 4, 96)
    button("Where I Am", W - 24 - 110, H - 7 - 22, 110)
    button("Tools", W - 24 - 110 - 6 - 64, H - 7 - 22, 64)
    button("41.2, 63.8", (W - side_w) // 2 - 50, H - 34 - 8 - 18, 100, 18)
    paste(pictures["knob"], W - 24, 0, 24, 24)
    paste(pictures["grip"], W - 2 - 16, H - 2 - 16, 16, 16)
    scene.convert("RGB").save(os.path.join(WORLD, "look_window.png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    pictures, mine = {}, []
    pictures["table"], hand = table()
    if hand:
        mine.append("table")
    pictures["mat"], hand = mat()
    if hand:
        mine.append("mat")
    shadow = ring_shadow()
    if shadow is not None:
        pictures["ringshadow"] = shadow
    numbers, notes = {}, []
    scenes, numbers["scenes"], hand_scenes = board(notes)
    pictures.update(scenes)
    mine += hand_scenes
    pictures["side"], hand = side()
    if hand:
        mine.append("side")
    pictures["side_shade"], numbers["side_pad"], numbers["side_shade_cut"] = side_shade(pictures["side"])
    for name, old in (("letter", "letter"), ("dividers", "dividers"), ("inkpot_quill", "quill")):
        if all("scene_" + s[0] in mine for s in SCENES):
            break                                      # (every scene is painted: the things' own pictures are not used)
        if os.path.exists(os.path.join(ART_IN, name + ".png")) or more.hand_made(old) is not None:
            mine.append(name + " (in a stand-in scene)")
    pictures["candle"], numbers["candle"], hand = candle()
    if hand:
        mine.append("candle_wax")
    # (what lies in the board's own field: Telltales.lua. The letter there is the post's own piece)
    if os.path.exists(os.path.join(ART_IN, "hearthstone.png")):
        pictures["hearthstone"] = with_shadow(in_the_middle(cut_magenta(os.path.join(ART_IN, "hearthstone.png")), THING, THING_PART), *SHADOW)
        mine.append("hearthstone")
    pictures["flame"], pictures["pool"], pictures["daylight"], pictures["smoke"] = flame(), pool(), daylight(), smoke()
    scene = dict(pictures)
    for name, make in (("tab", tab), ("knob", knob), ("folio", folio)):
        pictures[name], hand_made = make()
        if hand_made:
            mine.append("panel" if name == "folio" and os.path.exists(os.path.join(ART_IN, "panel.png")) else name)
    pictures["grip"], pictures["thumb"], pictures["glint"] = grip(), thumb(), glint()
    pieces, hand_made = frame()
    pictures.update(pieces)
    if hand_made:
        mine.append("frame")
    total = 0
    for name, rgba in pictures.items():
        path = os.path.join(OUT, name + ".blp")
        write_blp(path, rgba)
        total += os.path.getsize(path)
    # (what an earlier run wrote and this one does not: the things' own pictures)
    for old in os.listdir(OUT):
        if old.endswith(".blp") and old[:-4] not in pictures:
            os.remove(os.path.join(OUT, old))
    for name in sorted(scenes):
        if name.startswith("scene_"):
            Image.fromarray(scenes[name]).save(os.path.join(WORLD, name + ".png"))
    write_lua(shadow is not None, numbers["scenes"], numbers["candle"], (numbers["side_pad"], numbers["side_shade_cut"]))
    look(scene, numbers)
    look(scene, numbers, night=True)
    look_window(pictures)
    print("written %d pictures into Art/Table (%.2f MB), TableArt.lua, world/look_table.png, look_table_night.png and look_window.png" % (len(pictures), total / 1e6))
    print("hand-made: %s" % (", ".join(mine) or "none yet (the stand-ins are drawn here)"))
    print("the table's light is %.0f%% of white on average" % (100 * pictures["table"][..., :3].mean() / 255))
    # (the pictures cut from green: how many of their pixels still look green)
    left = ["%s %d" % (n, greenish(pictures[n])) for n in ("mat", "side", "folio", "frame_c", "frame_h", "frame_v") if greenish(pictures[n]) > 0]
    print("green left along the cut edges: %s" % (", ".join(left) or "none"))
    for note in notes:
        print("NOTE " + note)


if __name__ == "__main__":
    main()
