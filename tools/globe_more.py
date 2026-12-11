"""The pictures of the globe's chart lines, tide, night, seasons, desk and furniture (Globe (Thread) 1.3.0).
All our own, drawn here; stand-ins for hand-made ones where a hand would do better (art/PROMPTS.md).

    python globe_more.py      writes into Art/Fx: chart, tide, nightdisc, frost, glint, lamp, dial, hand, cartouche,
                              blot, stipple, cross, hearth, weather, storm, plaque, dividers, quill,
                              letter, north;
                              and world/look_more.png to look at

    chart      the lines of a sea chart for the whole sphere (longitude across, latitude down): parallels and
               meridians every 15 degrees in faint ink, the equator dashed and a little stronger, and from the
               compass rose a fan of 32 rhumb lines out across the open sea, cut at the coasts
    tide       a second set of ripple lines off every coast, further out than the painted ones: the addon
               lets them breathe in and out
    nightdisc  the night side as the eye sees it on the globe, dark with a soft band of dusk round it: 64
               discs, one for each tip of the night's middle away from the eye (drawn flat, turned in the game)
    frost      frost creeping in at a picture's corner (one: the top left, turned for the others), for winter
    glint      a soft spot of light, added to the brass ring where the candle catches it
    lamp       a light seen from far off: a bright middle in a soft glow, white, for the places lit at night
    dial, hand the hour circle at the top of the ring: a brass dial of 24 hours with the sun and moon on it,
               and its hand
    cartouche  an ink frame on old paper, for the name of the zone or continent in view
    blot       an ink blot, under a new mark as it is inked in
    stipple    pencil stipple, for the ground you have walked
    cross      a small ink cross, where you died
    hearth     the mark of your hearthstone's inn
    weather    the marks of the weather where you are, four in a row: rain, snow, a sandstorm, other weather
    storm      the weather as it moves over a zone: two storm clouds seen from above, and under them a drop
               of rain, a snowflake, a gust of sand and a bolt of lightning (white: the addon colours them)
    plaque     a brass plate, for the dock board and the backing of names
    dividers, quill, letter   the things on the table, as marks (the dividers on the globe, measuring); the
               table itself, and the things as they lie on it with their shadows, are globe_table.py's
    north      a small arrow, north, for the cartouche
"""
import math
import os
import re

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from blp import write_blp
from globe_art import ADDON, WORLD, TILE, basis, distance_wrap, dry_chunks, grown_wrap, soft

FX = os.path.join(ADDON, "Art", "Fx")
W, H = 1024, 512                       # the sphere's pictures: longitude across, latitude down
INK = (62, 46, 32)
BRASS = (196, 150, 72)
ART_IN = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "PatchwerkForever_Thread_Globe", "globe")


def rose():
    """Where the compass rose's own middle is on the sphere (latitude, longitude), and how far its longest points
    reach from it (radians): from the compass's place in Art.lua and from compass.png itself, whose rose is not
    in the middle of the picture (the fleur-de-lis on its north point pushes it down). The ink piece is laid as
    globe_art.py lays it: the drawing in the middle 480 of 512 pixels, a square `size` radians across."""
    text = open(os.path.join(ADDON, "Art.lua"), encoding="utf-8").read()
    m = re.search(r"decor_compass', kind = 'decor', lat = ([-\d.]+), lon = ([-\d.]+), size = ([\d.]+)", text)
    lat, lon, size = float(m.group(1)), float(m.group(2)), float(m.group(3))
    fx, fy, reach = 0.5, 0.5, 0.40
    path = os.path.join(ART_IN, "compass.png")
    if os.path.exists(path):
        a = np.asarray(Image.open(path).convert("L"), np.float32)
        dark = a < 140
        h, w = dark.shape
        # (the east and west points: the row whose ink reaches furthest out on both sides; the north and south
        # points: the column under the southern tip)
        spans = [(np.ptp(np.nonzero(dark[y])[0]) if dark[y].any() else 0) for y in range(h)]
        most = max(spans)
        rows = [y for y in range(h) if spans[y] >= most - 4]
        row = int(np.mean(rows))
        xs = np.nonzero(dark[row])[0]
        fx, fy = (xs.min() + xs.max()) / 2 / w, (np.mean(rows) + 0.5) / h
        reach = (xs.max() - xs.min()) / 2 / w
    k = 480 / 512                       # (the drawing's share of its square)
    e, n = (16 / 512 + fx * k - 0.5) * size, (0.5 - (16 / 512 + fy * k)) * size
    C, E, N = basis(lat, lon)
    d = np.hypot(e, n)
    P = C if d < 1e-9 else np.cos(d) * C + np.sin(d) * (e * E + n * N) / d
    return (float(np.arcsin(P[2])), float(np.arctan2(P[1], P[0]))), reach * k * size


def layout():
    """The continents' places on the sphere, as Art.lua has them (written with the world picture)."""
    text = open(os.path.join(ADDON, "Art.lua"), encoding="utf-8").read()
    rw = float(re.search(r"rw = ([\d.]+)", text).group(1))
    out = []
    for m in re.finditer(r"\[(\d+)\] = \{ lat = ([-\d.]+), lon = ([-\d.]+), cx = ([-\d.]+), cy = ([-\d.]+) \}", text):
        out.append((int(m.group(1)), float(m.group(2)), float(m.group(3)), float(m.group(4)), float(m.group(5))))
    return rw, out


def land_mask(w=W, h=H):
    """Where there is land on the sphere, at w x h, from the terrain the world picture was painted from
    (world/globe_base_<id>.npz) and the layout in Art.lua."""
    rw, places = layout()
    lon = -np.pi + (np.arange(w) + 0.5) / w * 2 * np.pi
    lat = np.pi / 2 - (np.arange(h) + 0.5) / h * np.pi
    LON, LAT = np.meshgrid(lon, lat)
    P = np.stack([np.cos(LAT) * np.cos(LON), np.cos(LAT) * np.sin(LON), np.sin(LAT)], axis=-1)
    land = np.zeros((h, w), bool)
    for map_id, plat, plon, cx, cy in places:
        path = os.path.join(WORLD, "globe_base_%d.npz" % map_id)
        if not os.path.exists(path):
            raise SystemExit("%s is missing: python globe_art.py world makes it from the game's files" % path)
        base = dict(np.load(path))
        dry = dry_chunks(base)
        C, E, N = basis(plat, plon)
        rho = np.arccos(np.clip(P @ C, -1, 1))
        e, n = P @ E, P @ N
        hyp = np.sqrt(e * e + n * n) + 1e-12
        gx = cx + rho * rw * e / hyp / TILE
        gy = cy - rho * rw * n / hyp / TILE
        chx, chy = np.floor(gx * 16).astype(np.int64), np.floor(gy * 16).astype(np.int64)
        ok = (rho < 1.7) & (chx >= 0) & (chx < 1024) & (chy >= 0) & (chy < 1024)
        land[ok] |= dry[chy[ok], chx[ok]]
    return land


def to_xy(lat, lon, w, h):
    return (lon + np.pi) / (2 * np.pi) * w, (np.pi / 2 - lat) / np.pi * h


def polyline(draw, pts, w, colour, width):
    """A line on the sphere's picture, broken where it wraps round from one side to the other."""
    run = []
    for x, y in pts:
        if run and abs(x - run[-1][0]) > w / 2:
            if len(run) > 1:
                draw.line(run, fill=colour, width=width)
            run = []
        run.append((x, y))
    if len(run) > 1:
        draw.line(run, fill=colour, width=width)


def chart(land):
    S = 2                                   # drawn twice as large, then made smaller (smooth lines)
    w, h = W * S, H * S
    grid = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(grid)
    step = np.pi / 12
    for k in range(-5, 6):                  # the parallels (the equator dashed, below)
        if k == 0:
            continue
        lat = k * step
        y = (np.pi / 2 - lat) / np.pi * h
        d.line([(0, y), (w, y)], fill=150, width=S)
    for k in range(24):                     # the meridians, short of the poles
        x = k / 24 * w
        d.line([(x, h * 0.06), (x, h * 0.94)], fill=150, width=S)
    eq = h / 2
    x = 0
    while x < w:                            # the equator, dashed and stronger
        d.line([(x, eq), (x + 18 * S, eq)], fill=230, width=2 * S)
        x += 30 * S
    rhumb = Image.new("L", (w, h), 0)
    d2 = ImageDraw.Draw(rhumb)
    (rlat, rlon), arms = rose()
    C, E, N = basis(rlat, rlon)
    for i in range(32):
        # (32 winds: every second one along one of the rose's 16 points, every fourth along one of its 8 longest)
        bearing = i / 32 * 2 * np.pi
        way = np.cos(bearing) * N + np.sin(bearing) * E
        t = np.linspace(arms * (1.02 if i % 4 == 0 else 0.85), 1.9, 900)
        P = np.cos(t)[:, None] * C + np.sin(t)[:, None] * way
        lat = np.arcsin(np.clip(P[:, 2], -1, 1))
        lon = np.arctan2(P[:, 1], P[:, 0])
        xs, ys = to_xy(lat, lon, w, h)
        strong = 210 if i % 4 == 0 else 150 if i % 2 == 0 else 110
        polyline(d2, list(zip(xs, ys)), w, strong, S if i % 4 else 2 * S)
    grid = np.asarray(grid.resize((W, H), Image.LANCZOS), np.float32) / 255
    rhumb = np.asarray(rhumb.resize((W, H), Image.LANCZOS), np.float32) / 255
    # the rhumb lines fade with distance from the rose, and are cut at the coasts (a little off them)
    lon = -np.pi + (np.arange(W) + 0.5) / W * 2 * np.pi
    lat = np.pi / 2 - (np.arange(H) + 0.5) / H * np.pi
    LON, LAT = np.meshgrid(lon, lat)
    P = np.stack([np.cos(LAT) * np.cos(LON), np.cos(LAT) * np.sin(LON), np.sin(LAT)], axis=-1)
    far = np.arccos(np.clip(P @ C, -1, 1))
    rhumb *= np.clip(1.25 - far / 1.6, 0, 1)
    sea = soft((~grown_wrap(land, 2)).astype(np.float32), 1.0)
    rhumb *= sea
    # (and do not run over the rose itself: they begin at its points)
    rhumb *= np.clip((far - arms * 0.8) / 0.02, 0, 1)
    grid *= 0.55 + 0.45 * sea                # (over land, fainter)
    a = np.clip(np.maximum(grid * 0.55, rhumb * 0.6), 0, 1)
    rgba = np.zeros((H, W, 4), np.uint8)
    rgba[..., :3] = INK
    rgba[..., 3] = (a * 255).astype(np.uint8)
    return rgba


def tide(land):
    d = distance_wrap(land, 12)
    wet = ~land
    a = np.zeros(land.shape, np.float32)
    for k, strength in ((4, 0.9), (6, 0.65), (8, 0.4), (10, 0.22)):
        a = np.maximum(a, soft((wet & (d == k)).astype(np.float32), 0.7) * strength)
    rgba = np.zeros(land.shape + (4,), np.uint8)
    rgba[..., :3] = INK
    rgba[..., 3] = (np.clip(a * 1.6, 0, 1) * 255).astype(np.uint8)
    return rgba


TIDE_CELL = 16                # the tide's picture in cells of this many pixels: Chart.lua does not draw a piece with no ripple in it


def tide_cells(rgba):
    """Which cells of the tide's picture have a ripple in them, or within two pixels (the picture is drawn
    smaller than it is, and a ripple spreads a little): a row of cells to a line, four cells to a hex digit."""
    d = rgba[..., 3] > 0
    for _ in range(2):
        e = d | np.roll(d, 1, axis=1) | np.roll(d, -1, axis=1)      # (round the sphere, left meets right)
        e[1:] |= d[:-1]
        e[:-1] |= d[1:]
        d = e
    h, w = d.shape
    grid = d.reshape(h // TIDE_CELL, TIDE_CELL, w // TIDE_CELL, TIDE_CELL).any(axis=(1, 3))
    return ["".join("%x" % int("".join("1" if c else "0" for c in row[i:i + 4]), 2) for i in range(0, grid.shape[1], 4)) for row in grid], grid.mean()


def write_tide_cells(rows):
    """The tide's cells written into Chart.lua, between its two marks. True if they changed."""
    path = os.path.join(ADDON, "Chart.lua")
    text = open(path, encoding="utf-8", newline="").read()
    nl = "\r\n" if "\r\n" in text else "\n"
    first, last = "-- (the tide's cells)" + nl + "local TIDE_CELLS = {" + nl, "}" + nl + "-- (the end of the tide's cells)"
    a = text.index(first) + len(first)
    b = text.index(last, a)
    new = "".join("\t'%s'," % row + nl for row in rows)
    if text[a:b] == new:
        return False
    open(path, "w", encoding="utf-8", newline="").write(text[:a] + new + text[b:])
    return True


def radial(size):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    return np.hypot((x + 0.5) / size - 0.5, (y + 0.5) / size - 0.5) / 0.5     # 0 in the middle, 1 at the sides' middles


# The night side is drawn flat on the screen, not laid on the sphere in pieces (pieces crossing the globe's
# edge came and went as it turned, and flickered there): how dark a point is goes only by how far it is from
# the middle of the night, so one disc, turned in the game to face the night's middle, shows it truly. The
# disc depends on one thing more, how far the night's middle is tipped away from the eye: a sheet of
# NIGHT_FRAMES discs, from the middle facing the eye (0) to facing away (pi), each as the eye sees the globe
# (from EYE radii) with the night's middle to the right. In the game each disc is drawn the size of the
# globe as seen (2 x its radius x LIMB), and the two nearest the tip blended.
NIGHT_REACH = math.pi / 2 + 0.26        # (Sky.lua: how far from the middle of the night the dusk reaches)
NIGHT_EYE = 4.0                         # (Globe.lua: EYE)
NIGHT_FRAMES, NIGHT_GRID, NIGHT_CELL = 64, 8, 128


def night_shade(angle):
    """How dark (0 to 1) and how warm the dusk is (0 to 1), at this angle from the middle of the night:
    dark to 0.80 of the reach, then dusk out to it, with a warm band at 0.86."""
    d = angle / NIGHT_REACH
    dark = 1 - np.clip((d - 0.80) / 0.20, 0, 1)
    dark = dark * dark * (3 - 2 * dark)
    band = np.clip(1 - abs(d - 0.86) / 0.08, 0, 1) * (d < 1)
    return dark, band


def night():
    cell, grid, eye = NIGHT_CELL, NIGHT_GRID, NIGHT_EYE
    limb = eye / math.sqrt(eye * eye - 1)
    sub = 3                                 # (each pixel looked at 3 x 3 times, for a smooth edge)
    k = (np.arange(cell * sub, dtype=np.float64) + 0.5) / (cell * sub) * 2 - 1
    u = k[None, :] * limb
    v = -k[:, None] * limb
    a, c = u / eye, v / eye
    s = a * a + c * c
    disc = eye * eye - (s + 1) * (eye * eye - 1)
    inside = disc >= 0
    w = (eye - np.sqrt(np.maximum(disc, 0))) / (s + 1)
    px, pz = a * w, eye - w                 # (east and out; north does not matter, the middle lying east)
    sheet = np.zeros((cell * grid, cell * grid, 4), np.uint8)
    for i in range(NIGHT_FRAMES):
        tip = math.pi * i / (NIGHT_FRAMES - 1)
        angle = np.arccos(np.clip(px * math.sin(tip) + pz * math.cos(tip), -1, 1))
        dark, band = night_shade(angle)
        dark, band = dark * inside, band * inside
        # (averaged down: colour weighted by how much shows)
        def down(x):
            return x.reshape(cell, sub, cell, sub).mean(axis=(1, 3))
        alpha = down(dark)
        warm = down(band * dark) / np.maximum(alpha, 1e-6)
        rgba = np.zeros((cell, cell, 4), np.uint8)
        rgba[..., 0] = np.clip(14 + warm * 90, 0, 255).astype(np.uint8)
        rgba[..., 1] = np.clip(16 + warm * 40, 0, 255).astype(np.uint8)
        rgba[..., 2] = 40
        rgba[..., 3] = np.clip(alpha * 255 + 0.5, 0, 255).astype(np.uint8)
        row, col = divmod(i, grid)
        sheet[row * cell:(row + 1) * cell, col * cell:(col + 1) * cell] = rgba
    return sheet


def corner_fade(alpha):
    """A corner's frost thinned away toward its two inner edges (right and bottom), so the four turned
    copies never meet in a hard line."""
    h, w = alpha.shape
    ramp = lambda n: np.clip((1 - (np.arange(n) + 0.5) / n) / 0.22, 0, 1) ** 1.5
    return alpha * ramp(w)[None, :] * ramp(h)[:, None]


def frost():
    """One corner of frost (the top left), thick in the corner: the game turns it for the other three."""
    size = 256
    rng = np.random.default_rng(11)
    img = Image.new("L", (size, size), 0)
    dr = ImageDraw.Draw(img)
    for _ in range(140):                    # crystals, thick in the corner
        cx, cy = rng.random(2) ** 2.2
        x, y = cx * size * 0.9, cy * size * 0.9
        r = 3 + rng.random() * 12
        for k in range(6):
            ang = k * np.pi / 3 + rng.random() * 0.3
            dr.line([(x, y), (x + r * np.cos(ang), y + r * np.sin(ang))], fill=int(120 + rng.random() * 135), width=1)
    crystals = np.asarray(img.filter(ImageFilter.GaussianBlur(0.6)), np.float32) / 255
    yy, xx = np.mgrid[0:size, 0:size] / size
    near = np.clip(1 - np.sqrt(xx * xx + yy * yy) / 1.1, 0, 1)
    a = corner_fade(np.clip(np.maximum(crystals * np.clip(near / 0.5, 0, 1), (near ** 3) * 0.4), 0, 1))
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., 0], rgba[..., 1], rgba[..., 2] = 225, 238, 255
    rgba[..., 3] = (a * 255).astype(np.uint8)
    return rgba


def glint():
    size = 64
    d = radial(size)
    a = np.clip(1 - d, 0, 1) ** 2.2
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., 0], rgba[..., 1], rgba[..., 2] = 255, 236, 190
    rgba[..., 3] = (a * 255).astype(np.uint8)
    return rgba


def lamp():
    """A light seen from far off at night: a small bright middle in a wide soft glow. White: the addon tints it."""
    size = 64
    d = radial(size)
    a = 0.55 * np.clip(1 - d, 0, 1) ** 2.4 + 0.45 * np.exp(-(d / 0.24) ** 2) * np.clip(1 - d, 0, 1)
    rgba = np.full((size, size, 4), 255, np.uint8)
    rgba[..., 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    return rgba


def disc(size, colour, edge=1.0):
    d = radial(size)
    a = np.clip((edge - d) * size / 3, 0, 1)
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., :3] = colour
    rgba[..., 3] = (a * 255).astype(np.uint8)
    return rgba


def dial():
    size = 128
    S = 4
    img = Image.new("RGBA", (size * S, size * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c, r = size * S / 2, size * S / 2 - 2 * S
    d.ellipse([c - r, c - r, c + r, c + r], fill=(120, 84, 36, 255))
    r2 = r - 6 * S
    d.ellipse([c - r2, c - r2, c + r2, c + r2], fill=(226, 206, 160, 255), outline=BRASS + (255,), width=3 * S)
    # day above, night below: a sun at noon (the top) and a moon at midnight (the bottom)
    d.pieslice([c - r2, c - r2, c + r2, c + r2], 0, 180, fill=(60, 62, 96, 255))
    for k in range(24):
        ang = k / 24 * 2 * np.pi - np.pi / 2
        inner = r2 - (10 if k % 6 == 0 else 5) * S
        d.line([(c + inner * np.cos(ang), c + inner * np.sin(ang)), (c + r2 * np.cos(ang), c + r2 * np.sin(ang))],
               fill=INK + (255,), width=2 * S if k % 6 == 0 else S)
    sun = r2 * 0.55
    d.ellipse([c - 9 * S, c - sun - 9 * S, c + 9 * S, c - sun + 9 * S], fill=(240, 186, 60, 255), outline=INK + (255,), width=S)
    d.ellipse([c - 8 * S, c + sun - 8 * S, c + 8 * S, c + sun + 8 * S], fill=(236, 232, 210, 255))
    d.ellipse([c - 4 * S, c + sun - 9 * S, c + 10 * S, c + sun + 6 * S], fill=(60, 62, 96, 255))
    d.ellipse([c - 5 * S, c - 5 * S, c + 5 * S, c + 5 * S], fill=BRASS + (255,))
    return np.asarray(img.resize((size, size), Image.LANCZOS))


def hand():
    size = 64
    S = 4
    img = Image.new("RGBA", (size * S, size * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = size * S / 2
    # pointing up (the picture is turned about its middle)
    d.polygon([(c, 4 * S), (c + 4 * S, c), (c, c + 6 * S), (c - 4 * S, c)], fill=(70, 44, 20, 255))
    d.polygon([(c, 8 * S), (c + 2 * S, c - 2 * S), (c - 2 * S, c - 2 * S)], fill=BRASS + (255,))
    return np.asarray(img.resize((size, size), Image.LANCZOS))


def north():
    size = 64
    S = 4
    img = Image.new("RGBA", (size * S, size * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = size * S / 2
    d.polygon([(c, 3 * S), (c + 9 * S, c + 18 * S), (c, c + 10 * S), (c - 9 * S, c + 18 * S)], fill=INK + (255,))
    d.polygon([(c, 3 * S), (c, c + 10 * S), (c - 9 * S, c + 18 * S)], fill=(150, 40, 30, 255))
    return np.asarray(img.resize((size, size), Image.LANCZOS))


def paper(w, h, seed):
    rng = np.random.default_rng(seed)
    grain = np.asarray(Image.fromarray((rng.random((h, w)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)),
                       np.float32) / 255
    blotch = np.asarray(Image.fromarray((rng.random((h // 8, w // 8)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC),
                        np.float32) / 255
    base = np.array((232, 216, 176), np.float32)
    rgb = base[None, None, :] * (0.9 + 0.1 * grain[..., None]) * (0.92 + 0.1 * blotch[..., None])
    return rgb


def cartouche():
    w, h = 256, 128
    S = 4
    rgb = paper(w, h, 3)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    # a rounded shape with scrolled ends
    nx, ny = (x + 0.5) / w * 2 - 1, (y + 0.5) / h * 2 - 1
    body = (np.abs(nx) ** 6 + np.abs(ny) ** 3) < 0.78
    a = soft(body.astype(np.float32), 1.2)
    rgba = np.zeros((h, w, 4), np.uint8)
    rgba[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    rgba[..., 3] = (a * 255).astype(np.uint8)
    img = Image.fromarray(rgba).resize((w * S, h * S), Image.LANCZOS)
    d = ImageDraw.Draw(img)
    pad = 10 * S
    d.rounded_rectangle([pad, pad, w * S - pad, h * S - pad], radius=18 * S, outline=INK + (230,), width=2 * S)
    pad2 = 15 * S
    d.rounded_rectangle([pad2, pad2, w * S - pad2, h * S - pad2], radius=12 * S, outline=INK + (150,), width=S)
    for x, y in ((pad2, pad2), (w * S - pad2, pad2), (pad2, h * S - pad2), (w * S - pad2, h * S - pad2)):
        d.ellipse([x - 3 * S, y - 3 * S, x + 3 * S, y + 3 * S], fill=INK + (200,))     # (a dot at each corner)
    return np.asarray(img.resize((w, h), Image.LANCZOS))


def blot():
    size = 64
    rng = np.random.default_rng(5)
    img = Image.new("L", (size * 4, size * 4), 0)
    d = ImageDraw.Draw(img)
    c = size * 2
    d.ellipse([c - 70, c - 70, c + 70, c + 70], fill=255)
    for _ in range(14):
        ang, dist = rng.random() * 2 * np.pi, 70 + rng.random() * 50
        r = 8 + rng.random() * 22
        x, y = c + dist * np.cos(ang), c + dist * np.sin(ang)
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    a = np.asarray(img.filter(ImageFilter.GaussianBlur(5)).resize((size, size), Image.LANCZOS), np.float32) / 255
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., :3] = INK
    rgba[..., 3] = (np.clip(a, 0, 1) * 200).astype(np.uint8)
    return rgba


def stipple():
    size = 64
    rng = np.random.default_rng(9)
    a = np.zeros((size, size), np.float32)
    d = radial(size)
    for _ in range(70):
        x, y = rng.integers(2, size - 2, 2)
        if d[y, x] < 0.9:
            a[y, x] = 1
            a[y, x + 1] = 0.5
    a = soft(a, 0.5) * 2.2
    a *= np.clip((1 - d) * 3, 0, 1)
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., :3] = (70, 60, 52)
    rgba[..., 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    return rgba


def cross():
    size = 64
    S = 4
    img = Image.new("RGBA", (size * S, size * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = 14 * S
    for (x1, y1, x2, y2) in ((m, m, size * S - m, size * S - m), (size * S - m, m, m, size * S - m)):
        d.line([(x1, y1), (x2, y2)], fill=(240, 228, 200, 255), width=11 * S)
        d.line([(x1, y1), (x2, y2)], fill=(110, 24, 18, 255), width=6 * S)
    return np.asarray(img.resize((size, size), Image.LANCZOS))


def hearth():
    size = 64
    S = 4
    img = Image.new("RGBA", (size * S, size * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = size * S / 2
    d.ellipse([6 * S, 6 * S, size * S - 6 * S, size * S - 6 * S], fill=(240, 228, 200, 255), outline=INK + (255,), width=3 * S)
    # a hearthstone: a rounded stone with a rune
    d.ellipse([18 * S, 14 * S, size * S - 18 * S, size * S - 12 * S], fill=(110, 116, 128, 255), outline=INK + (255,), width=2 * S)
    d.line([(c, 22 * S), (c, size * S - 22 * S)], fill=(80, 180, 255, 255), width=3 * S)
    d.line([(c - 7 * S, 30 * S), (c + 7 * S, 30 * S)], fill=(80, 180, 255, 255), width=3 * S)
    return np.asarray(img.resize((size, size), Image.LANCZOS))


def weather():
    """The weather's marks, four side by side (Weather.lua: its KINDS): rain, snow, a sandstorm, other weather.
    Each a paper disc with an ink edge, as the hearth's, and the weather drawn on it."""
    size, S = 64, 4
    s = size * S
    sheet = Image.new("RGBA", (s * 4, s), (0, 0, 0, 0))
    ink = INK + (255,)

    def cell(i):
        img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.ellipse([6 * S, 6 * S, s - 6 * S, s - 6 * S], fill=(240, 228, 200, 255), outline=ink, width=3 * S)
        return img, d

    def cloud(d, top, fill):
        # (three heaps on a flat foot, the ink edge first and the cloud's colour a little inside it)
        for grow, colour in ((1.5 * S, ink), (0, fill)):
            for cx, cy, r in ((24, top + 9, 7), (33, top + 6, 9), (41, top + 10, 6)):
                d.ellipse([cx * S - r * S - grow, cy * S - r * S - grow, cx * S + r * S + grow, cy * S + r * S + grow], fill=colour)
            d.rounded_rectangle([18 * S - grow, (top + 9) * S - grow, 46 * S + grow, (top + 16) * S + grow], radius=3 * S, fill=colour)

    # rain: a grey cloud, drops falling aslant under it
    img, d = cell(0)
    cloud(d, 14, (150, 158, 172, 255))
    for x in (23, 31, 39):
        d.line([(x * S, 35 * S), ((x - 3) * S, 45 * S)], fill=(52, 104, 190, 255), width=3 * S)
    sheet.alpha_composite(img, (0, 0))
    # snow: a pale cloud, flakes under it
    img, d = cell(1)
    cloud(d, 14, (214, 222, 232, 255))
    for x, y in ((23, 38), (32, 43), (41, 38)):
        for k in range(3):
            a = k * math.pi / 3
            dx, dy = 4 * S * math.cos(a), 4 * S * math.sin(a)
            d.line([(x * S - dx, y * S - dy), (x * S + dx, y * S + dy)], fill=(70, 118, 190, 255), width=int(1.5 * S))
    sheet.alpha_composite(img, (s, 0))
    # a sandstorm: three gusts curling over, grains flying before them
    img, d = cell(2)
    for y, x0, x1 in ((23, 16, 42), (32, 20, 47), (41, 15, 38)):
        d.line([(x0 * S, y * S), (x1 * S, y * S)], fill=(176, 122, 50, 255), width=3 * S)
        d.arc([(x1 - 4) * S, (y - 8) * S, (x1 + 4) * S, y * S], -90, 90, fill=(176, 122, 50, 255), width=3 * S)
    for x, y in ((46, 37), (44, 44), (20, 27), (48, 22)):
        d.ellipse([x * S - 1.5 * S, y * S - 1.5 * S, x * S + 1.5 * S, y * S + 1.5 * S], fill=(140, 92, 36, 255))
    sheet.alpha_composite(img, (2 * s, 0))
    # other weather: a dark cloud and a bolt out of it
    img, d = cell(3)
    cloud(d, 13, (96, 96, 112, 255))
    bolt = [(34, 31), (27, 41), (32, 41), (29, 50), (39, 38), (34, 38), (37, 31)]
    d.polygon([(x * S, y * S) for x, y in bolt], fill=(244, 196, 54, 255), outline=ink)
    sheet.alpha_composite(img, (3 * s, 0))
    return np.asarray(sheet.resize((size * 4, size), Image.LANCZOS))


def storm():
    """The weather as it moves over a zone (Storms.lua), on one sheet of 256 x 256. The top half: two storm
    clouds seen from above, 128 each, white heaps with greyer rims (the addon colours them: grey for rain,
    pale for snow, ochre for sand). Under them four pieces of 64: a drop of rain as a streak with its head
    down, a snowflake, a gust of sand with grains before it, and a bolt of lightning. Everything is white
    where it is clear too, so that nothing darkens at an edge."""
    sheet = np.zeros((256, 256, 4), np.float32)
    sheet[..., :3] = 255
    rng = np.random.default_rng(58)

    def cloud(heaps):
        n = 128
        y, x = np.mgrid[0:n, 0:n].astype(np.float32)
        thick, fine = np.zeros((n, n), np.float32), np.zeros((n, n), np.float32)
        for _ in range(heaps):
            a, d = rng.uniform(0, 2 * math.pi), 30 * math.sqrt(rng.uniform(0, 1))
            cx, cy, r = 64 + d * math.cos(a), 64 + d * math.sin(a) * 0.85, rng.uniform(11, 20)
            thick += np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / (2 * (r * 0.62) ** 2))
            # (the heaps' tops: each a little up and to the left of its middle, where the light comes from)
            fine += np.exp(-((x - cx + r * 0.25) ** 2 + (y - cy + r * 0.25) ** 2) / (2 * (r * 0.34) ** 2))
        ramp = lambda lo, hi, v: np.clip((v - lo) / (hi - lo), 0, 1) ** 2 * (3 - 2 * np.clip((v - lo) / (hi - lo), 0, 1))
        alpha = ramp(0.45, 1.15, thick) * ramp(62, 48, np.hypot(x - 64, y - 64))
        light = 0.66 + 0.20 * ramp(0.8, 2.2, thick) + 0.14 * ramp(0.5, 1.6, fine)
        out = np.zeros((n, n, 4), np.float32)
        out[..., :3] = (255 * np.clip(light, 0, 1))[..., None]
        out[..., 3] = 255 * alpha
        return out

    sheet[0:128, 0:128] = cloud(15)
    sheet[0:128, 128:256] = cloud(11)

    S = 4

    def piece(draw_fn, blur):
        img = Image.new("L", (64 * S, 64 * S), 0)
        draw_fn(ImageDraw.Draw(img))
        img = img.filter(ImageFilter.GaussianBlur(blur * S)).resize((64, 64), Image.LANCZOS)
        return np.asarray(img, np.float32)

    def put(col, alpha):
        sheet[128:192, col * 64:(col + 1) * 64, 3] = np.clip(alpha, 0, 255)

    # a drop of rain: a streak, strongest at its head (down), thinning out to nothing behind it
    def drop(d):
        for i in range(40):
            f = i / 39
            y, w = (10 + 44 * f) * S, (1.0 + 2.2 * f) * S
            d.ellipse([32 * S - w, y - w, 32 * S + w, y + w], fill=int(40 + 215 * f ** 1.5))
    put(0, piece(drop, 0.7))

    # a snowflake: six arms and a soft middle
    def flake(d):
        for k in range(3):
            a = k * math.pi / 3 + 0.26
            dx, dy = 15 * S * math.cos(a), 15 * S * math.sin(a)
            d.line([(32 * S - dx, 32 * S - dy), (32 * S + dx, 32 * S + dy)], fill=235, width=int(3.2 * S))
        d.ellipse([24 * S, 24 * S, 40 * S, 40 * S], fill=255)
    put(1, piece(flake, 1.6))

    # a gust of sand: a long streak blown to the right, thin at both ends, grains flying before it
    def gust(d):
        for i in range(60):
            f = i / 59
            x, w = (6 + 44 * f) * S, (0.6 + 3.0 * math.sin(math.pi * f) ** 0.7) * S
            d.ellipse([x - w, 32 * S - w * 0.8, x + w, 32 * S + w * 0.8], fill=int(60 + 170 * f))
        for x, y, r in ((55, 27, 1.6), (58, 35, 1.3), (52, 40, 1.4), (47, 24, 1.1), (60, 30, 1.0)):
            d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=255)
    put(2, piece(gust, 0.8))

    # a bolt of lightning: a jagged line from the cloud down, a fork off it, and its glow round it
    bolt = [(34, 4), (27, 20), (35, 24), (25, 42), (31, 45), (26, 60)]
    fork = [(35, 24), (43, 34), (41, 44)]
    def line(width):
        def draw(d):
            d.line([(x * S, y * S) for x, y in bolt], fill=255, width=int(width * S), joint="curve")
            d.line([(x * S, y * S) for x, y in fork], fill=255, width=int(width * 0.7 * S), joint="curve")
        return draw
    put(3, piece(line(2.4), 0.5) + 0.55 * piece(line(7), 3.5))
    return np.clip(sheet, 0, 255).astype(np.uint8)


def plaque():
    w, h = 128, 64
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    shine = 0.75 + 0.35 * np.cos((y / h - 0.3) * np.pi)
    rgb = np.array(BRASS, np.float32)[None, None, :] * shine[..., None]
    edge = np.minimum.reduce([x, w - 1 - x, y, h - 1 - y])
    rgb[edge < 3] *= 0.55
    rgb[(edge >= 3) & (edge < 5)] *= 1.15
    rgba = np.zeros((h, w, 4), np.uint8)
    rgba[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    rgba[..., 3] = 255
    return rgba


def wood():
    size = 512
    rng = np.random.default_rng(21)
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    noise = np.asarray(Image.fromarray((rng.random((size // 16, size // 4)) * 255).astype(np.uint8))
                       .resize((size, size), Image.BICUBIC), np.float32) / 255
    rings = np.sin((y / size * 2 * np.pi * 9) + noise * 6 + np.sin(x / size * 2 * np.pi) * 1.5)
    fine = np.asarray(Image.fromarray((rng.random((size, size // 8)) * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC),
                      np.float32) / 255
    t = 0.5 + 0.25 * rings + 0.25 * (fine - 0.5)
    dark, light = np.array((52, 30, 16), np.float32), np.array((104, 64, 34), np.float32)
    rgb = dark[None, None, :] + (light - dark)[None, None, :] * t[..., None]
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    rgba[..., 3] = 255
    return rgba


def thing(draw_fn, size=128):
    S = 4
    img = Image.new("RGBA", (size * S, size * S), (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(img), size * S, S)
    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    a = np.asarray(img)[..., 3]
    sh = np.zeros(a.shape + (4,), np.uint8)
    sh[..., 3] = (a * 0.5).astype(np.uint8)
    shadow = Image.fromarray(sh).filter(ImageFilter.GaussianBlur(5 * S))
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.alpha_composite(shadow, (4 * S, 6 * S))
    out.alpha_composite(img)
    return np.asarray(out.resize((size, size), Image.LANCZOS))


def dividers_drawing(d, s, S):
    top = (s * 0.5, s * 0.12)
    d.ellipse([top[0] - 8 * S, top[1] - 8 * S, top[0] + 8 * S, top[1] + 8 * S], fill=BRASS + (255,), outline=INK + (255,), width=S)
    for foot in ((s * 0.22, s * 0.9), (s * 0.78, s * 0.9)):
        d.line([top, foot], fill=(70, 50, 30, 255), width=7 * S)
        d.line([top, foot], fill=BRASS + (255,), width=4 * S)
        d.line([foot, (foot[0], foot[1] + 4 * S)], fill=(200, 200, 210, 255), width=2 * S)


def quill_drawing(d, s, S):
    d.ellipse([s * 0.05, s * 0.62, s * 0.45, s * 0.95], fill=(30, 26, 30, 255), outline=(10, 10, 10, 255), width=S)
    d.ellipse([s * 0.12, s * 0.64, s * 0.38, s * 0.72], fill=(70, 60, 90, 255))
    d.line([(s * 0.25, s * 0.68), (s * 0.88, s * 0.06)], fill=(240, 236, 226, 255), width=3 * S)
    for k in range(14):
        t = 0.35 + k * 0.045
        x, y = s * (0.25 + 0.63 * t), s * (0.68 - 0.62 * t)
        d.line([(x, y), (x - 16 * S * (1 - t / 2), y - 6 * S)], fill=(232, 226, 214, 255), width=2 * S)
        d.line([(x, y), (x + 6 * S, y + 14 * S * (1 - t / 2))], fill=(222, 214, 200, 255), width=2 * S)


def letter_drawing(d, s, S):
    d.polygon([(s * 0.08, s * 0.25), (s * 0.92, s * 0.18), (s * 0.95, s * 0.78), (s * 0.1, s * 0.85)],
              fill=(236, 222, 186, 255), outline=(120, 100, 70, 255))
    d.line([(s * 0.08, s * 0.25), (s * 0.52, s * 0.55), (s * 0.92, s * 0.18)], fill=(150, 126, 90, 255), width=2 * S)
    d.ellipse([s * 0.44, s * 0.47, s * 0.6, s * 0.63], fill=(150, 30, 24, 255), outline=(100, 16, 12, 255), width=S)


# A hand-made picture takes a stand-in's place where one is saved in art/PatchwerkForever_Thread_Globe/globe/
# (prompts in art/PROMPTS.md): its name there, the size it is made, and how its background is taken away.
#   magenta   drawn on flat magenta (#FF00FF), which is cut away, softly at its edge
#   black     light on pure black: how bright it is, is how much shows (frost)
#   corner    as black, and only the picture's top-left quarter is kept, thinned toward its inner edges: one
#             corner, turned in the game for the other three (frost, so it is never stretched)
#   solid     as it is, every pixel shown (the wood, which repeats)
HAND_MADE = {
    "cartouche": ("cartouche", (512, 256), "magenta"), "dial": ("dial", (256, 256), "magenta"),
    "hand": ("dial_hand", (128, 128), "magenta"), "north": ("north_arrow", (128, 128), "magenta"),
    "plaque": ("plaque", (256, 128), "magenta"), "hearth": ("hearth", (128, 128), "magenta"),
    "cross": ("death_cross", (128, 128), "magenta"), "dividers": ("dividers", (256, 256), "magenta"),
    "quill": ("quill", (256, 256), "magenta"), "letter": ("letter", (256, 256), "magenta"),
    "frost": ("frost", (512, 512), "corner"),
}


def hand_made(name):
    """The hand-made picture for a stand-in, made ready (RGBA), or None where there is none."""
    if name not in HAND_MADE:
        return None
    file, (w, h), how = HAND_MADE[name]
    path = os.path.join(ART_IN, file + ".png")
    if not os.path.exists(path):
        return None
    img = Image.open(path).convert("RGB")
    if how == "corner":
        img = img.crop((0, 0, img.width // 2, img.height // 2))
    # (the picture is made the size wanted, keeping its shape: what does not fit is the background)
    scale = min(w / img.width, h / img.height)
    img = img.resize((max(1, round(img.width * scale)), max(1, round(img.height * scale))), Image.LANCZOS)
    a = np.asarray(img, np.float32)
    if how == "magenta":
        # (how far each pixel is from magenta: none of it shows at magenta, all of it a little way off)
        d = np.sqrt((255 - a[..., 0]) ** 2 + a[..., 1] ** 2 + (255 - a[..., 2]) ** 2)
        alpha = np.clip((d - 60) / 90, 0, 1)
        # (the magenta that tints the edge taken back out of its colour)
        rgb = np.where(alpha[..., None] > 0, a, 0)
        rgb[..., 1] = np.maximum(rgb[..., 1], np.minimum(rgb[..., 0], rgb[..., 2]) * (1 - alpha))
    elif how in ("black", "corner"):
        alpha = np.clip(a.max(axis=2) / 255, 0, 1)
        if how == "corner":
            alpha = corner_fade(alpha)
        rgb = np.full(a.shape, 255, np.float32)
        rgb[..., :] = a / np.maximum(alpha[..., None], 1e-3)
    else:
        alpha = np.ones(a.shape[:2], np.float32)
        rgb = a
    out = np.zeros((h, w, 4), np.uint8)
    y0, x0 = (h - a.shape[0]) // 2, (w - a.shape[1]) // 2
    out[y0:y0 + a.shape[0], x0:x0 + a.shape[1], :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    out[y0:y0 + a.shape[0], x0:x0 + a.shape[1], 3] = (alpha * 255).astype(np.uint8)
    return out


def look(pictures):
    """All of them on one sheet, on the parchment's colour (world/look_more.png)."""
    tiles = []
    for name, rgba in pictures:
        img = Image.fromarray(rgba)
        if img.width > 256:
            img = img.resize((256, max(1, int(256 * img.height / img.width))))
        bg = Image.new("RGBA", img.size, (184, 170, 132, 255))
        bg.alpha_composite(img)
        tiles.append(bg)
    w = sum(t.width for t in tiles[:6])
    rows = [tiles[i:i + 6] for i in range(0, len(tiles), 6)]
    sheet = Image.new("RGBA", (max(sum(t.width for t in r) for r in rows), sum(max(t.height for t in r) for r in rows)),
                      (40, 40, 40, 255))
    y = 0
    for r in rows:
        x = 0
        for t in r:
            sheet.paste(t, (x, y))
            x += t.width
        y += max(t.height for t in r)
    sheet.convert("RGB").save(os.path.join(WORLD, "look_more.png"))


def main():
    os.makedirs(FX, exist_ok=True)
    land = land_mask()
    print("  land: %.1f%% of the sphere's picture" % (100 * land.mean()))
    (rlat, rlon), arms = rose()
    print("  the rose's middle: latitude %.4f, longitude %.4f; its points reach %.3f radians" % (rlat, rlon, arms))
    pictures = [
        ("chart", chart(land)), ("tide", tide(land)), ("nightdisc", night()), ("frost", frost()), ("glint", glint()),
        ("lamp", lamp()),
        ("dial", dial()), ("hand", hand()), ("north", north()), ("cartouche", cartouche()), ("blot", blot()),
        ("stipple", stipple()), ("cross", cross()), ("hearth", hearth()), ("weather", weather()), ("storm", storm()), ("plaque", plaque()),
        ("dividers", thing(dividers_drawing)), ("quill", thing(quill_drawing)), ("letter", thing(letter_drawing)),
    ]
    total = 0
    mine = []
    for i, (name, rgba) in enumerate(pictures):
        theirs = hand_made(name)
        if theirs is not None:
            pictures[i] = (name, theirs)
            mine.append(name)
    for name, rgba in pictures:
        path = os.path.join(FX, name + ".blp")
        write_blp(path, rgba)
        total += os.path.getsize(path)
    rows, part = tide_cells(dict(pictures)["tide"])
    changed = write_tide_cells(rows)
    print("  the tide: a ripple in %.0f%% of its picture's cells (Chart.lua%s)" % (100 * part, ": written anew" if changed else ", as it was"))
    look(pictures)
    print("written %d pictures into Art/Fx (%.2f MB) and world/look_more.png" % (len(pictures), total / 1e6))
    print("hand-made: %s" % (", ".join(mine) or "none yet (the stand-ins are drawn here)"))


if __name__ == "__main__":
    main()
