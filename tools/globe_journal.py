"""The pictures of the quest journal (Globe (Thread) 1.13.0: QuestLog.lua).

    python globe_journal.py     writes into Art/Journal, and world/look_journal.png (the open book, laid out
                                as the game lays it, to look at)

    boards      the book's covers seen from inside, open flat: leather, a rim round where the pages lie
    page_l, page_r   the two pages of the open book, parchment, shaded toward the spine between them
    cover       the front cover, outside: leather, a gold-tooled border, brass corners and a gold emblem
    cover_in    the front cover's inside, seen while it swings open: a leather turn-in round a marbled paper
    ribbon      the silk bookmark that hangs from the top of the book
    ring        the gold ring round the portrait of what a quest asks you to slay
    shadow      the soft shadow the book throws on the globe
    soft        a soft shadow round a box, for what lies on the page (the overview, the buttons), drawn in nine
                pieces: its corners kept as they are, its sides and middle stretched (a quarter of it is one corner)
    round       a soft round shadow (under the portrait's ring)
    gutter      a shadow from one side, gone by the other (the fold at the spine, a leaf's shadow as it turns)
    well        the shadow inside the portrait's ring, deepest under its upper left, where the light comes from
    vignette    a box's edges darkened, its middle clear (the pages' corners)
    press       the same, narrower: the overview's edges pressed into the page

A hand-made picture takes a stand-in's place where one is saved in art/PatchwerkForever_Thread_Globe/globe/journal/
(prompts in art/PROMPTS.md, "The quest journal"), each on flat magenta: cover.png, cover_inside.png, pages.png
(the two pages side by side, as one picture), boards.png, ribbon.png, ring.png. Until then the stand-ins are made
from the base addon's own parchment and leather (art/PatchwerkForever/parchment.png, leather.png).

The book is drawn 3:2 (two pages of 3:4); each picture is drawn at that shape and brought to a power of two, and
the game stretches it back.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from blp import write_blp
from globe_art import ADDON, WORLD
import globe_more as more

OUT = os.path.join(ADDON, "Art", "Journal")
ART_IN = os.path.join(more.ART_IN, "journal")
BASE_ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "PatchwerkForever")
PAGE = (768, 1024)            # a page as it is drawn (3:4) ...
PAGE_BLP = (512, 1024)        # ... and as it is kept
BOARDS = (1536, 1024)         # the open book's boards (3:2) ...
BOARDS_BLP = (1024, 512)
GOLD = np.array([212, 170, 84], np.float32)
INK = np.array([62, 38, 18], np.float32)


def blur(a, sigma):
    img = Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8))
    return np.asarray(img.filter(ImageFilter.GaussianBlur(sigma)), np.float32) / 255


def base(name, size):
    """One of the base addon's own painted materials, cut to size (cropped to the shape first, not squeezed)."""
    img = Image.open(os.path.join(BASE_ART, name + ".png")).convert("RGB")
    w, h = size
    s = img.size[0]
    if w / h >= 1:
        crop = (0, (s - s * h // w) // 2, s, (s + s * h // w) // 2)
    else:
        crop = ((s - s * w // h) // 2, 0, (s + s * w // h) // 2, s)
    return np.asarray(img.crop(crop).resize(size, Image.LANCZOS), np.float32)


def spread(mask, n):
    """A mask grown by n pixels."""
    img = Image.fromarray((mask * 255).astype(np.uint8))
    return np.asarray(img.filter(ImageFilter.MaxFilter(2 * n + 1))) > 127


def cut_magenta(path):
    """A hand-made picture on flat magenta, the magenta made clear. Along its edge a pixel is part picture, part magenta: how
    much is told by what red and blue have over green (nothing in the book is purple), and that part is taken out again."""
    rgb = np.asarray(Image.open(path).convert("RGB"), np.float32)
    over = np.clip((np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]) / 220, 0, 1)
    near = spread(over > 0.45, 9)
    part = np.where(near, np.where(over < 0.06, 0, over), 0)
    a = 1 - part
    rgb = (rgb - part[..., None] * np.array([250, 5, 250], np.float32)) / np.maximum(a, 0.08)[..., None]
    a = np.clip((a - 0.12) / 0.8, 0, 1)
    # (what is purple still, in the shade of an edge, takes the blue its green allows)
    near = spread(near, 20) & (rgb[..., 0] > rgb[..., 1])
    rgb[..., 2] = np.where(near, np.minimum(rgb[..., 2], rgb[..., 1] + 12), rgb[..., 2])
    return np.dstack([np.clip(rgb, 0, 255), a * 255]).astype(np.uint8)


def cropped(rgba, least=0.0):
    """Cut to what shows of it; least: a row or column of which no more than this part shows is cut too."""
    shows = rgba[..., 3] > 24
    rows, cols = np.nonzero(shows.mean(axis=1) > least)[0], np.nonzero(shows.mean(axis=0) > least)[0]
    return rgba[rows.min():rows.max() + 1, cols.min():cols.max() + 1]


def hand(name, least=0.0):
    """The hand-made picture, or None."""
    path = os.path.join(ART_IN, name + ".png")
    return cropped(cut_magenta(path), least) if os.path.exists(path) else None


def kept(rgba, size):
    """Made this size. Each pixel counts by how much of it shows, and the clear ones round the edge take the colour of their
    neighbours: the game blends the colours of neighbours too, and would draw the clear ones' as a fringe."""
    a = rgba[..., 3:].astype(np.float32) / 255
    weighed = np.dstack([rgba[..., :3] * a, a * 255])
    small = np.dstack([np.asarray(Image.fromarray(weighed[..., c]).resize(size, Image.LANCZOS), np.float32) for c in range(4)])
    a = np.clip(small[..., 3], 0, 255)
    rgb, have = np.clip(small[..., :3] / np.maximum(a, 1)[..., None] * 255, 0, 255), (a > 24).astype(np.float32)
    rgb *= have[..., None]
    for _ in range(16):
        more_, n = np.zeros_like(rgb), np.zeros_like(have)
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            h = np.roll(have, (dy, dx), (0, 1))
            more_ += np.roll(rgb, (dy, dx), (0, 1)) * h[..., None]
            n += h
        new = (have == 0) & (n > 0)
        rgb[new] = more_[new] / n[new][..., None]
        have[new] = 1
    return np.dstack([rgb, a]).astype(np.uint8)


def rounded(w, h, radius, inset=0.0):
    big = Image.new("L", (w * 4, h * 4), 0)
    i = inset * 4
    ImageDraw.Draw(big).rounded_rectangle([i, i, w * 4 - 1 - i, h * 4 - 1 - i], radius=max(1, (radius - inset) * 4), fill=255)
    return np.asarray(big.resize((w, h), Image.LANCZOS), np.float32) / 255


def rgba_of(rgb, a):
    return np.dstack([np.clip(rgb, 0, 255), np.clip(a, 0, 1) * 255]).astype(np.uint8)


# ------------------------------------------------------------------ the pages
def page(left):
    """A page of the open book: parchment, its outer edges a little darker and worn, the side at the spine
    shaded where the page curves down into it."""
    w, h = PAGE
    rgb = base("parchment", PAGE) * 1.04
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    spine = (w - 1 - xx) if left else xx                      # (how far from the spine)
    outer = xx if left else (w - 1 - xx)
    # the curve into the spine: dark at it, gone a sixth of the page away
    into = np.clip(1 - spine / (w * 0.17), 0, 1) ** 2.2
    # a soft light along the page's rise just off the spine
    rise = np.exp(-((spine - w * 0.09) / (w * 0.05)) ** 2)
    # worn edges
    edge = np.clip(1 - np.minimum(np.minimum(outer, yy), h - 1 - yy) / 26, 0, 1) ** 1.6
    shade = 1 - 0.55 * into - 0.18 * edge + 0.05 * rise
    rgb = rgb * shade[..., None]
    a = rounded(w, h, 10)
    return kept(rgba_of(rgb, a), PAGE_BLP)


def parchment_only(rgba):
    """The painted pages cut to the paper: a leather edge painted round them is the boards' part, not theirs.
    The rows and columns kept are those mostly of light paper."""
    rgb = rgba[..., :3].astype(np.float32)
    paper = (rgb[..., 0] > 170) & (rgb[..., 1] > 120) & (rgb[..., 2] < 210) & (rgba[..., 3] > 200)
    rows = np.nonzero(paper.mean(axis=1) > 0.6)[0]
    cols = np.nonzero(paper.mean(axis=0) > 0.6)[0]
    if len(rows) < rgba.shape[0] // 2 or len(cols) < rgba.shape[1] // 2:
        return rgba
    rgba = rgba[rows.min():rows.max() + 1, cols.min():cols.max() + 1].copy()
    # (where a corner or an edge of the paper is torn off, the leather painted behind it goes too: our own boards are there)
    h, w = rgba.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    edge = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)) < 60
    spine = np.abs(xx - w / 2) < w * 0.06
    green = blur(rgba[..., 1] / 255, 1) * 255
    rgba[..., 3] = np.where(edge & ~spine, np.minimum(rgba[..., 3], np.clip((green - 42) * 8, 0, 255)), rgba[..., 3]).astype(np.uint8)
    return rgba


def pages():
    mine = hand("pages")
    if mine is not None:
        mine = parchment_only(mine)
        h, w = mine.shape[:2]
        return kept(mine[:, :w // 2], PAGE_BLP), kept(mine[:, w // 2:], PAGE_BLP), True
    return page(True), page(False), False


# ------------------------------------------------------------------ the leather
def tooling(w, h, inset, width):
    """A tooled line round a box, 0 to 1."""
    big = Image.new("L", (w * 2, h * 2), 0)
    ImageDraw.Draw(big).rounded_rectangle([inset * 2, inset * 2, (w - inset) * 2, (h - inset) * 2], radius=18, outline=255, width=int(width * 2))
    return np.asarray(big.resize((w, h), Image.LANCZOS), np.float32) / 255


def gilt(rgb, mask, light=1.0):
    """Gold laid into the leather where the mask is, pressed in: a thin dark line below it."""
    under = np.roll(mask, 2, axis=0) * (1 - mask)
    rgb = rgb * (1 - 0.45 * under[..., None])
    sheen = GOLD * light
    return rgb * (1 - mask[..., None]) + sheen * mask[..., None]


def emblem(w, h):
    """A compass rose in gold for the cover's middle: four long points and four short."""
    big = Image.new("L", (w * 2, h * 2), 0)
    d = ImageDraw.Draw(big)
    cx, cy, r = w, h * 0.86, w * 0.36
    for k in range(8):
        a = k * np.pi / 4
        long_ = r if k % 2 == 0 else r * 0.55
        tip = (cx + long_ * np.sin(a), cy - long_ * np.cos(a))
        side = r * 0.12
        l = (cx + side * np.sin(a - np.pi / 2), cy - side * np.cos(a - np.pi / 2))
        rt = (cx + side * np.sin(a + np.pi / 2), cy - side * np.cos(a + np.pi / 2))
        d.polygon([l, tip, rt, (cx, cy)], fill=255)
    d.ellipse([cx - r * 0.72, cy - r * 0.72, cx + r * 0.72, cy + r * 0.72], outline=255, width=int(w * 0.012))
    d.ellipse([cx - r * 0.1, cy - r * 0.1, cx + r * 0.1, cy + r * 0.1], fill=0)
    return np.asarray(big.resize((w, h), Image.LANCZOS), np.float32) / 255


def corners(w, h, size):
    """Brass corner pieces, 0 to 1."""
    big = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(big)
    for cx, cy, sx, sy in ((0, 0, 1, 1), (w - 1, 0, -1, 1), (0, h - 1, 1, -1), (w - 1, h - 1, -1, -1)):
        d.polygon([(cx, cy), (cx + sx * size, cy), (cx, cy + sy * size)], fill=255)
    return blur(np.asarray(big, np.float32) / 255, 1.2)


def cover():
    mine = hand("cover")
    if mine is not None:
        return kept(mine, PAGE_BLP), True
    w, h = PAGE
    rgb = base("leather", PAGE) * 0.92
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    # (the boards' edge rounded over, lighter along its top, darker toward the spine at the left)
    edge = np.clip(1 - np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)) / 18, 0, 1)
    rgb = rgb * (1 - 0.35 * edge[..., None]) * (0.86 + 0.14 * np.clip(xx / (w * 0.2), 0, 1))[..., None]
    rgb = gilt(rgb, tooling(w, h, 44, 5))
    rgb = gilt(rgb, tooling(w, h, 62, 2), 0.9)
    rgb = gilt(rgb, emblem(w, h) * 0.95)
    brass = corners(w, h, 92)
    rgb = rgb * (1 - brass[..., None]) + (GOLD * 0.82) * brass[..., None]
    return kept(rgba_of(rgb, rounded(w, h, 16)), PAGE_BLP), False


def cover_in():
    mine = hand("cover_inside")
    if mine is not None:
        return kept(mine, PAGE_BLP), True
    w, h = PAGE
    rgb = base("leather", PAGE) * 0.8
    paper = base("parchment", PAGE)
    # (a marbled paper inside the leather's turn-in: the parchment, swirled and tinted a dusky red)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    swirl = 0.5 + 0.5 * np.sin(xx / 23 + 3 * np.sin(yy / 61) + 2 * np.sin(xx / 97))
    marble = paper * np.array([0.72, 0.50, 0.46]) * (0.75 + 0.25 * swirl[..., None])
    inner = rounded(w, h, 8, 36)
    rgb = rgb * (1 - inner[..., None]) + marble * inner[..., None]
    rgb = gilt(rgb, tooling(w, h, 30, 2), 0.85)
    return kept(rgba_of(rgb, rounded(w, h, 16)), PAGE_BLP), False


def boards():
    mine = hand("boards", 0.6)
    if mine is not None:
        return kept(mine, BOARDS_BLP), True
    w, h = BOARDS
    rgb = base("leather", BOARDS) * 0.78
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    edge = np.clip(1 - np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)) / 22, 0, 1)
    spine = np.exp(-((xx - w / 2) / 26) ** 2)
    rgb = rgb * (1 - 0.4 * edge[..., None]) * (1 - 0.5 * spine[..., None])
    rgb = gilt(rgb, tooling(w, h, 14, 2), 0.8)
    brass = corners(w, h, 70)
    rgb = rgb * (1 - brass[..., None]) + (GOLD * 0.8) * brass[..., None]
    return kept(rgba_of(rgb, rounded(w, h, 18)), BOARDS_BLP), False


# ------------------------------------------------------------------ the small things
def ribbon():
    mine = hand("ribbon")
    if mine is not None:
        return kept(mine, (64, 256)), True
    w, h = 64, 256
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    body = ((xx > 12) & (xx < 52)).astype(np.float32)
    # (a swallow-tail cut at its foot)
    notch = yy > h - 28 + np.abs(xx - 32) * 0.9
    body[notch] = 0
    body = blur(body, 0.8)
    fold = 0.75 + 0.25 * np.cos((xx - 32) / 20 * np.pi / 2) + 0.05 * np.sin(yy / 9)
    rgb = np.array([150, 28, 34], np.float32) * fold[..., None]
    return rgba_of(rgb, body), False


def ring():
    mine = hand("ring")
    if mine is not None:
        return kept(mine, (256, 256)), True
    n = 256
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    r = np.hypot(xx - n / 2 + 0.5, yy - n / 2 + 0.5) / (n / 2)
    band = np.clip((1 - np.abs(r - 0.9) / 0.085) * 3, 0, 1)
    # (round: light along its upper left, dark along its lower right)
    lit = 0.7 + 0.45 * np.clip(((n / 2 - xx) + (n / 2 - yy)) / n, -1, 1) * np.sign(r - 0.9 + 1e-6) * -1
    groove = 1 - 0.35 * np.exp(-((r - 0.9) / 0.012) ** 2)
    rgb = GOLD * (lit * groove)[..., None]
    return rgba_of(rgb, band), False


def shadow():
    w, h = 256, 128
    a = rounded(w, h, 10, 18)
    return rgba_of(np.zeros((h, w, 3)), blur(a, 7) * 0.75), False


def soft():
    n = 64
    box = np.zeros((n, n), np.float32)
    box[16:n - 16, 16:n - 16] = 1
    return rgba_of(np.zeros((n, n, 3)), np.clip(blur(box, 5.5) * 1.05, 0, 1)), False


def round_():
    n = 128
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    r = np.hypot(xx - n / 2 + 0.5, yy - n / 2 + 0.5) / (n / 2)
    return rgba_of(np.zeros((n, n, 3)), np.clip((1 - r) / 0.45, 0, 1) ** 1.6), False


def gutter():
    w, h = 256, 8
    x = np.linspace(0, 1, w, dtype=np.float32)
    a = np.tile((1 - x) ** 2.2, (h, 1))
    return rgba_of(np.zeros((h, w, 3)), a), False


def well():
    n = 256
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    dx, dy = (xx - n / 2 + 0.5) / (n / 2), (yy - n / 2 + 0.5) / (n / 2)
    r = np.hypot(dx, dy)
    # (from clear at half the ring to dark at its gold; heavier under the upper left edge, which hides the light)
    depth = np.clip((r - 0.48) / 0.34, 0, 1) ** 1.8 * (r < 0.86)
    side = 0.75 + 0.25 * np.clip(-(dx + dy) / np.maximum(r, 1e-3) / 1.414, -1, 1)
    return rgba_of(np.zeros((n, n, 3)), depth * side), False


def vignette(reach=0.22):
    n = 128
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / (n - 1)
    edge = np.minimum(np.minimum(xx, 1 - xx), np.minimum(yy, 1 - yy))
    a = np.clip(1 - edge / reach, 0, 1) ** 2
    return rgba_of(np.zeros((n, n, 3)), a), False


def press():
    return vignette(0.07)


# ------------------------------------------------------------------ a look at it
def look(pics):
    """The open book over a dark ground, as the game lays it: the boards, the two pages, the ribbon."""
    W, H = 1200, 800
    scene = Image.new("RGB", (W, H), (30, 36, 44))
    def put(name, box):
        img = Image.fromarray(pics[name]).resize((box[2] - box[0], box[3] - box[1]), Image.LANCZOS)
        scene.paste(img, box[:2], img)
    put("shadow", (20, 30, W - 10, H - 0))
    put("boards", (20, 20, W - 20, H - 20))
    m = 34
    put("page_l", (20 + m, 20 + m - 8, W // 2, H - 20 - m + 8))
    put("page_r", (W // 2, 20 + m - 8, W - 20 - m, H - 20 - m + 8))
    # (the shadows over the pages, at the strengths QuestLog.lua gives them)
    def shade(name, box, strength, flip=False):
        a = pics[name][..., 3].astype(np.float32) * strength
        if flip:
            a = a[:, ::-1]
        img = Image.fromarray(np.dstack([np.zeros(a.shape + (3,)), a]).astype(np.uint8)).resize((box[2] - box[0], box[3] - box[1]), Image.LANCZOS)
        scene.paste(img, box[:2], img)
    pw = W // 2 - 20 - m
    shade("vignette", (20 + m, 20 + m - 8, W // 2, H - 20 - m + 8), 0.22)
    shade("vignette", (W // 2, 20 + m - 8, W - 20 - m, H - 20 - m + 8), 0.22)
    shade("gutter", (W // 2 - int(pw * 0.2), 20 + m - 8, W // 2, H - 20 - m + 8), 0.38, flip=True)
    shade("gutter", (W // 2, 20 + m - 8, W // 2 + int(pw * 0.2), H - 20 - m + 8), 0.38)
    rx = W // 2 + 14
    shade("ribbon", (rx + 2, 23, rx + 2 + 20, 23 + 240), 0.4)
    put("ribbon", (rx, 20, rx + 18, 260))
    def nine(box, spread, strength):
        a = pics["soft"][..., 3].astype(np.float32) * strength
        x0, y0, x1, y1 = box[0] - spread, box[1] - spread, box[2] + spread, box[3] + spread
        c = 2 * spread
        out = np.zeros((y1 - y0, x1 - x0), np.float32)
        def piece(src, w, h):
            return np.asarray(Image.fromarray(src).resize((max(1, w), max(1, h)), Image.LANCZOS), np.float32)
        q = a.shape[0] // 2
        tl, tr, bl, br = a[:q, :q], a[:q, q:], a[q:, :q], a[q:, q:]
        mw, mh = (x1 - x0) - 2 * c, (y1 - y0) - 2 * c
        out[:c, :c], out[:c, -c:], out[-c:, :c], out[-c:, -c:] = piece(tl, c, c), piece(tr, c, c), piece(bl, c, c), piece(br, c, c)
        out[:c, c:-c] = piece(a[:q, q - 1:q + 1], mw, c)
        out[-c:, c:-c] = piece(a[q:, q - 1:q + 1], mw, c)
        out[c:-c, :c] = piece(a[q - 1:q + 1, :q], c, mh)
        out[c:-c, -c:] = piece(a[q - 1:q + 1, q:], c, mh)
        out[c:-c, c:-c] = a[q, q]
        img = Image.fromarray(np.dstack([np.zeros(out.shape + (3,)), out]).astype(np.uint8))
        scene.paste(img, (x0, y0), img)
    ob = (W // 2 + 70, 140, W // 2 + 370, 340)
    nine((ob[0] + 3, ob[1] + 4, ob[2] + 3, ob[3] + 4), 7, 0.5)
    scene.paste(Image.new("RGB", (300, 200), (196, 170, 128)), ob[:2])
    shade("press", ob, 0.35)
    shade("round", (W - 190 - 90 + 3, 150 - 90 + 4, W - 190 + 90 + 3, 150 + 90 + 4), 0.55)
    disc = Image.new("RGB", (130, 130), (80, 60, 40))
    roundel = Image.new("L", (130, 130), 0)
    ImageDraw.Draw(roundel).ellipse([0, 0, 129, 129], fill=255)
    scene.paste(disc, (W - 190 - 65, 150 - 65), roundel)
    shade("well", (W - 190 - 80, 150 - 80, W - 190 + 80, 150 + 80), 0.7)
    put("ring", (W - 190 - 80, 150 - 80, W - 190 + 80, 150 + 80))
    scene.save(os.path.join(WORLD, "look_journal.png"))
    closed = Image.new("RGB", (700, 800), (30, 36, 44))
    img = Image.fromarray(pics["cover"]).resize((600, 760), Image.LANCZOS)
    closed.paste(img, (50, 20), img)
    closed.save(os.path.join(WORLD, "look_journal_closed.png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    pics, mine = {}, []
    pics["page_l"], pics["page_r"], h = pages()
    if h:
        mine.append("pages")
    for name, make, painted in (("cover", cover, "cover"), ("cover_in", cover_in, "cover_inside"), ("boards", boards, "boards"),
                                ("ribbon", ribbon, "ribbon"), ("ring", ring, "ring"), ("shadow", shadow, None), ("soft", soft, None),
                                ("round", round_, None), ("gutter", gutter, None), ("well", well, None), ("vignette", vignette, None),
                                ("press", press, None)):
        pics[name], h = make()
        if h:
            mine.append(painted)
    total = 0
    for name, rgba in pics.items():
        path = os.path.join(OUT, name + ".blp")
        write_blp(path, rgba)
        total += os.path.getsize(path)
    look(pics)
    print("written %d pictures into Art/Journal (%.2f MB), world/look_journal.png and look_journal_closed.png" % (len(pics), total / 1e6))
    print("hand-made: %s" % (", ".join(mine) or "none yet (the stand-ins are made from the base's parchment and leather)"))


if __name__ == "__main__":
    main()
