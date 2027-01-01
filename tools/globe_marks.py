"""Draw the small pictures Globe (Thread) marks places with.

    python globe_marks.py

Writes each as a 64 x 64, 32-bit TGA into the addon's Media folder (mark_<name>.tga), and a sheet of
all of them, on parchment and on dark, into world/media_preview/globe_marks.png to look at here.
Every shape is drawn from the numbers in this file: none is copied from anywhere.

    badge     a pale disc with an ink rim: a numbered stop or quest (the game tints it)
    pin       a red map pin
    pinoff    the same as an outline, hollow: the pin while it is not the one tracked
    boat      an anchor on a blue disc
    zeppelin  an airship on a tan disc
    flight    a wing on a green disc (where the game has no picture of its own for a flight point)
    flightoff a dark disc with a pale rim and wing: a flight point you have not found
    bang      a gold !: a quest to pick up
    ask       a gold ?: a quest to hand in
    person    a small pale disc with an ink rim: one of your group (tinted with their class's colour)
    dead      the person's disc with a cross through it: one of your group, or a rare, that is dead
    grave     a headstone: where you died
    done      a tick on a green disc: a quest done, a zone done whole
    place     a pale diamond: a place with no picture of its own
    sun, moon, star, cloud, clock     for lines of a list: day, night, a level reached, the weather, how long
    ring      a soft ring: the area a quest is done in (tinted)
    dot       a small soft dot: the end of a stretch of trail (tinted)
    door      a dark doorway in a stone arch: the way into a dungeon
    boss      a skull: where a boss stands
    fallen    the same, dark, with a cross through it: one that has fallen
    chest     a chest: something to take
    note      a sheet of paper with lines on it: a note of yours
    flag      a flag on a pole: a place to meet
    inn       a tankard: an innkeeper's house    smith     an anvil: who makes and mends arms
    trainer   an open book: who teaches          bank      a pile of coins
    auction   a gavel                            stable    a horseshoe
    shop      a bag: who sells                   cave      a dark mouth in a hill
    mine      a pick                             tower     a tower
    you       an ivory arrowhead on a blue glow: your place, turned the way you face
    next      a ring with four points turned in: round the place you go next
    point     a gold arrowhead, pointing up: at the picture's edge, the way to a place out of view

With names after it, only those pictures are written: python globe_marks.py you next
"""
import math
import os
import struct
import sys

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
MEDIA = os.path.normpath(os.path.join(HERE, "..", "addons", "PatchwerkForever_Thread_Globe", "Media"))
PREVIEW = os.path.join(HERE, "world", "media_preview")

BIG, SIZE = 512, 64
INK = (38, 26, 14, 255)
PALE = (247, 240, 222, 255)


def at(x, y):
    """A place in the picture: x, y from -1 to 1, y up."""
    return ((x + 1) / 2 * BIG, (1 - y) / 2 * BIG)


def canvas():
    img = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def disc(d, r, fill, rim=INK, width=0.11, x=0.0, y=0.0):
    d.ellipse([at(x - r, y + r), at(x + r, y - r)], fill=rim)
    r -= width
    d.ellipse([at(x - r, y + r), at(x + r, y - r)], fill=fill)


def line(d, points, width, fill=INK):
    pts = [at(*p) for p in points]
    w = int(width / 2 * BIG)
    d.line(pts, fill=fill, width=w, joint="curve")
    for p in (pts[0], pts[-1]):
        d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=fill)


def arc(cx, cy, r, a0, a1, n=40):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n)))
            for i in range(n + 1)]


def outlined(shape, fill, grow=0.07):
    """A shape (drawn in white on clear by `shape`) in `fill`, with an ink edge round it."""
    mask_img, d = canvas()
    shape(d, (255, 255, 255, 255))
    mask = mask_img.getchannel("A")
    wide = mask.filter(ImageFilter.MaxFilter(int(grow * BIG / 2) * 2 + 1))
    img = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    img.paste(Image.new("RGBA", (BIG, BIG), INK), (0, 0), wide)
    img.paste(Image.new("RGBA", (BIG, BIG), fill), (0, 0), mask)
    return img


def badge():
    img, d = canvas()
    disc(d, 0.86, PALE, width=0.13)
    return img


def pin(colour, hollow=False):
    def shape(d, fill):
        d.ellipse([at(-0.46, 0.84), at(0.46, -0.08)], fill=fill)
        d.polygon([at(-0.40, 0.18), at(0.40, 0.18), at(0, -0.86)], fill=fill)
    img = outlined(shape, colour)
    d = ImageDraw.Draw(img)
    if hollow:
        d.ellipse([at(-0.29, 0.67), at(0.29, 0.09)], fill=INK)
    else:
        d.ellipse([at(-0.17, 0.55), at(0.17, 0.21)], fill=PALE)
    return img


def boat():
    img, d = canvas()
    disc(d, 0.86, (120, 170, 205, 255))
    line(d, [(0, 0.34), (0, -0.50)], 0.20)                       # the shank
    line(d, [(-0.26, 0.16), (0.26, 0.16)], 0.18)                 # the stock
    line(d, arc(0, -0.12, 0.40, 200, 340), 0.18)                 # the arms
    d.ellipse([at(-0.14, 0.60), at(0.14, 0.32)], outline=INK, width=int(0.07 * BIG))
    return img


def zeppelin():
    img, d = canvas()
    disc(d, 0.86, (214, 178, 120, 255))
    d.ellipse([at(-0.56, 0.38), at(0.56, -0.12)], fill=INK)      # the bag
    d.polygon([at(-0.52, 0.13), at(-0.70, 0.40), at(-0.70, -0.14)], fill=INK)   # its fin
    d.rectangle([at(-0.18, -0.30), at(0.22, -0.46)], fill=INK)   # the car
    line(d, [(-0.12, -0.12), (-0.12, -0.32)], 0.05)
    line(d, [(0.16, -0.12), (0.16, -0.32)], 0.05)
    return img


def tram():
    img, d = canvas()
    disc(d, 0.86, (204, 140, 112, 255))
    d.rounded_rectangle([at(-0.40, 0.50), at(0.40, -0.24)], radius=int(0.12 * BIG), fill=INK)      # the car, from its end
    d.rectangle([at(-0.28, 0.38), at(-0.04, 0.10)], fill=(204, 140, 112, 255))                   # its two windows
    d.rectangle([at(0.04, 0.38), at(0.28, 0.10)], fill=(204, 140, 112, 255))
    d.ellipse([at(-0.30, -0.02), at(-0.16, -0.16)], fill=PALE)                                   # its lamps
    d.ellipse([at(0.16, -0.02), at(0.30, -0.16)], fill=PALE)
    line(d, [(-0.56, -0.44), (0.56, -0.44)], 0.10)                                               # the rail
    line(d, [(-0.22, -0.24), (-0.30, -0.44)], 0.08)
    line(d, [(0.22, -0.24), (0.30, -0.44)], 0.08)
    return img


def lift():
    wood = (196, 164, 112, 255)
    img, d = canvas()
    disc(d, 0.86, wood)
    line(d, [(-0.50, 0.50), (0.50, 0.50)], 0.10)                                                 # the beam it hangs from
    line(d, [(-0.30, 0.50), (-0.30, -0.22)], 0.06)                                               # its two ropes
    line(d, [(0.30, 0.50), (0.30, -0.22)], 0.06)
    d.rectangle([at(-0.46, -0.20), at(0.46, -0.40)], fill=INK)                                   # the platform
    d.polygon([at(0.0, 0.40), at(-0.17, 0.16), at(0.17, 0.16)], fill=INK)                        # up
    d.polygon([at(0.0, -0.12), at(-0.17, 0.10), at(0.17, 0.10)], fill=INK)                       # and down
    return img


def flight(colour, wing=INK):
    img, d = canvas()
    if wing != INK:                                              # (not yours yet: told by its face and rim, not its color)
        disc(d, 0.86, wing)
        disc(d, 0.64, colour, rim=colour)
    else:
        disc(d, 0.86, colour)
    # a wing: three feathers swept back from a shoulder
    for i, (reach, drop) in enumerate(((0.62, 0.34), (0.50, 0.08), (0.36, -0.16))):
        line(d, [(-0.46, 0.20 - i * 0.04), (-0.10, drop + 0.10), (reach - 0.12, drop)], 0.17, wing)
    return img


def bang():
    def shape(d, fill):
        d.polygon([at(-0.19, 0.86), at(0.19, 0.86), at(0.10, -0.22), at(-0.10, -0.22)], fill=fill)
        d.ellipse([at(-0.17, -0.44), at(0.17, -0.78)], fill=fill)
    return outlined(shape, (255, 209, 0, 255))


def ask():
    def shape(d, fill):
        pts = arc(0, 0.42, 0.34, 170, -55) + [(0.02, -0.02), (0.0, -0.24)]
        p = [at(*q) for q in pts]
        w = int(0.14 * BIG)
        d.line(p, fill=fill, width=w, joint="curve")
        for q in (p[0], p[-1]):
            d.ellipse([q[0] - w / 2, q[1] - w / 2, q[0] + w / 2, q[1] + w / 2], fill=fill)
        d.ellipse([at(-0.17, -0.46), at(0.17, -0.80)], fill=fill)
    return outlined(shape, (255, 209, 0, 255))


def person():
    img, d = canvas()
    disc(d, 0.66, PALE, width=0.17)
    return img


def dead():
    img = person()
    d = ImageDraw.Draw(img)
    line(d, [(-0.30, 0.30), (0.30, -0.30)], 0.17)
    line(d, [(-0.30, -0.30), (0.30, 0.30)], 0.17)
    return img


def done():
    """A tick on a green disc."""
    img, d = canvas()
    disc(d, 0.80, (74, 148, 66, 255), width=0.13)
    for width, fill in ((0.34, INK), (0.20, PALE)):
        line(d, [(-0.36, 0.00), (-0.10, -0.28), (0.38, 0.32)], width, fill)
    return img


def grave():
    def shape(d, fill):
        d.ellipse([at(-0.42, 0.80), at(0.42, -0.04)], fill=fill)
        d.rectangle([at(-0.42, 0.38), at(0.42, -0.62)], fill=fill)
        d.rectangle([at(-0.62, -0.50), at(0.62, -0.74)], fill=fill)
    img = outlined(shape, (176, 172, 164, 255))
    d = ImageDraw.Draw(img)
    line(d, [(0, 0.50), (0, -0.14)], 0.10)
    line(d, [(-0.20, 0.28), (0.20, 0.28)], 0.10)
    return img


def place():
    def shape(d, fill):
        d.polygon([at(0, 0.62), at(0.62, 0), at(0, -0.62), at(-0.62, 0)], fill=fill)
    return outlined(shape, PALE, grow=0.09)


def sun():
    def shape(d, fill):
        for i in range(8):
            a = math.radians(i * 45)
            d.line([at(0.52 * math.cos(a), 0.52 * math.sin(a)), at(0.80 * math.cos(a), 0.80 * math.sin(a))], fill=fill, width=int(0.15 / 2 * BIG))
        d.ellipse([at(-0.44, 0.44), at(0.44, -0.44)], fill=fill)
    return outlined(shape, (255, 210, 64, 255), grow=0.10)


def moon():
    def shape(d, fill):
        d.ellipse([at(-0.72, 0.72), at(0.72, -0.72)], fill=fill)
        d.ellipse([at(-0.22, 0.92), at(1.06, -0.36)], fill=(0, 0, 0, 0))
    return outlined(shape, (226, 232, 244, 255), grow=0.10)


def star():
    def shape(d, fill):
        r = lambda i: 0.80 if i % 2 == 0 else 0.35
        d.polygon([at(r(i) * math.sin(math.radians(36 * i)), r(i) * math.cos(math.radians(36 * i)) - 0.06) for i in range(10)], fill=fill)
    return outlined(shape, (255, 210, 64, 255), grow=0.10)


def cloud():
    def shape(d, fill):
        for x, y, r in ((-0.42, -0.14, 0.34), (0.02, 0.14, 0.44), (0.46, -0.10, 0.34)):
            d.ellipse([at(x - r, y + r), at(x + r, y - r)], fill=fill)
        d.rectangle([at(-0.44, -0.10), at(0.48, -0.47)], fill=fill)
    return outlined(shape, (204, 216, 228, 255), grow=0.10)


def clock():
    img, d = canvas()
    disc(d, 0.78, PALE, width=0.13)
    line(d, [(0, 0.44), (0, 0), (0.30, -0.18)], 0.15)
    return img


def soft(inner, outer, peak):
    """White, its alpha by the distance from the middle: 0 at `inner`, 1 at `peak`, 0 at `outer`."""
    img = Image.new("RGBA", (BIG, BIG), (255, 255, 255, 0))
    px = img.load()
    for j in range(BIG):
        for i in range(BIG):
            r = math.hypot((i + 0.5) / BIG * 2 - 1, (j + 0.5) / BIG * 2 - 1)
            if inner < r < outer:
                t = (r - inner) / (peak - inner) if r < peak else (outer - r) / (outer - peak)
                t = max(0.0, min(1.0, t))
                px[i, j] = (255, 255, 255, int(255 * t * t * (3 - 2 * t)))
    return img


def you():
    img = soft(-0.2, 1.0, 0.25)                                  # (a glow, so it is found at a glance among gold marks)
    glow = Image.new("RGBA", img.size, (90, 190, 255, 255))
    glow.putalpha(img.getchannel("A").point(lambda a: int(a * 0.75)))

    def shape(d, fill):
        d.polygon([at(0, 0.74), at(0.50, -0.56), at(0, -0.30), at(-0.50, -0.56)], fill=fill)
    glow.alpha_composite(outlined(shape, (255, 252, 240, 255), grow=0.10))
    d = ImageDraw.Draw(glow)
    d.polygon([at(0, 0.74), at(0.50, -0.56), at(0, -0.30)], fill=(196, 222, 240, 255))      # (its far side in shade)
    return glow


def next_ring():
    def shape(d, fill):
        d.ellipse([at(-0.74, 0.74), at(0.74, -0.74)], outline=fill, width=int(0.11 * BIG / 2))
        for k in range(4):
            c, s = math.cos(k * math.pi / 2), math.sin(k * math.pi / 2)
            d.polygon([at(0.92 * c - 0.15 * s, 0.92 * s + 0.15 * c), at(0.92 * c + 0.15 * s, 0.92 * s - 0.15 * c), at(0.52 * c, 0.52 * s)], fill=fill)
    return outlined(shape, (255, 214, 70, 255), grow=0.06)


def point():
    def shape(d, fill):
        d.polygon([at(0, 0.80), at(0.66, -0.52), at(0, -0.22), at(-0.66, -0.52)], fill=fill)
    return outlined(shape, (255, 214, 70, 255), grow=0.10)


def door():
    def shape(d, fill):
        d.ellipse([at(-0.60, 0.82), at(0.60, -0.38)], fill=fill)
        d.rectangle([at(-0.60, 0.22), at(0.60, -0.78)], fill=fill)
    img = outlined(shape, (206, 196, 176, 255))
    d = ImageDraw.Draw(img)
    d.ellipse([at(-0.36, 0.56), at(0.36, -0.16)], fill=INK)
    d.rectangle([at(-0.36, 0.20), at(0.36, -0.78)], fill=INK)
    for a in (40, 90, 140):                                      # (the arch's stones)
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        line(d, [(0.40 * c, 0.21 + 0.40 * s), (0.57 * c, 0.21 + 0.57 * s)], 0.05)
    d.polygon([at(0, -0.10), at(0.20, -0.36), at(0.08, -0.36), at(0.08, -0.66), at(-0.08, -0.66), at(-0.08, -0.36), at(-0.20, -0.36)], fill=(255, 214, 70, 255))
    return img


def skull(fill, fallen=False):
    def shape(d, c):
        d.ellipse([at(-0.62, 0.80), at(0.62, -0.34)], fill=c)
        d.rounded_rectangle([at(-0.36, -0.10), at(0.36, -0.72)], radius=int(0.06 * BIG), fill=c)
    img = outlined(shape, fill)
    d = ImageDraw.Draw(img)
    d.ellipse([at(-0.42, 0.34), at(-0.10, -0.02)], fill=INK)
    d.ellipse([at(0.10, 0.34), at(0.42, -0.02)], fill=INK)
    d.polygon([at(0, -0.02), at(0.09, -0.22), at(-0.09, -0.22)], fill=INK)
    for x in (-0.16, 0, 0.16):
        line(d, [(x, -0.46), (x, -0.70)], 0.05)
    if fallen:
        for a in (1, -1):
            line(d, [(-0.70, 0.70 * a), (0.70, -0.70 * a)], 0.26)
            line(d, [(-0.70, 0.70 * a), (0.70, -0.70 * a)], 0.13, PALE)
    return img


def chest():
    def shape(d, fill):
        d.rounded_rectangle([at(-0.76, 0.56), at(0.76, -0.60)], radius=int(0.10 * BIG), fill=fill)
    img = outlined(shape, (176, 112, 52, 255))
    d = ImageDraw.Draw(img)
    line(d, [(-0.74, 0.10), (0.74, 0.10)], 0.08)
    for x in (-0.50, 0.50):
        d.rectangle([at(x - 0.08, 0.54), at(x + 0.08, -0.58)], fill=(255, 214, 70, 255))
    d.rectangle([at(-0.15, 0.24), at(0.15, -0.14)], fill=(255, 214, 70, 255), outline=INK, width=int(0.02 * BIG))
    d.ellipse([at(-0.05, 0.10), at(0.05, 0.0)], fill=INK)
    return img


def note():
    def shape(d, fill):
        d.polygon([at(-0.56, 0.76), at(0.28, 0.76), at(0.56, 0.48), at(0.56, -0.76), at(-0.56, -0.76)], fill=fill)
    img = outlined(shape, PALE)
    d = ImageDraw.Draw(img)
    for y, r in ((0.36, 0.30), (0.08, 0.34), (-0.20, 0.34), (-0.48, 0.10)):
        line(d, [(-0.34, y), (r, y)], 0.09)
    return img


def flag():
    def shape(d, fill):
        d.polygon([at(-0.40, 0.76), at(0.70, 0.42), at(-0.40, 0.04)], fill=fill)
    img = outlined(shape, (60, 130, 220, 255))
    d = ImageDraw.Draw(img)
    line(d, [(-0.44, 0.76), (-0.44, -0.80)], 0.22)
    line(d, [(-0.44, 0.76), (-0.44, -0.80)], 0.10, PALE)
    return img


def inn():
    img, d = canvas()
    disc(d, 0.92, (232, 176, 92, 255))
    line(d, arc(0.30, -0.08, 0.24, -80, 80), 0.13)                                               # its handle
    d.rounded_rectangle([at(-0.42, 0.24), at(0.30, -0.56)], radius=int(0.05 * BIG), fill=INK)
    for x in (-0.24, -0.06, 0.12):                                                               # its staves
        line(d, [(x, 0.06), (x, -0.42)], 0.05, (232, 176, 92, 255))
    for x, y, r in ((-0.34, 0.30, 0.17), (-0.06, 0.40, 0.21), (0.22, 0.30, 0.17)):                # the froth
        d.ellipse([at(x - r, y + r), at(x + r, y - r)], fill=INK)
    for x, y, r in ((-0.34, 0.30, 0.10), (-0.06, 0.40, 0.14), (0.22, 0.30, 0.10), (-0.18, 0.28, 0.10), (0.06, 0.28, 0.10)):
        d.ellipse([at(x - r, y + r), at(x + r, y - r)], fill=PALE)
    return img


def smith():
    img, d = canvas()
    disc(d, 0.92, (182, 192, 202, 255))
    d.polygon([at(-0.68, 0.30), at(-0.28, 0.30), at(-0.28, 0.38), at(0.56, 0.38), at(0.56, 0.08), at(0.26, 0.02), at(0.18, -0.20), at(0.40, -0.36),
               at(0.40, -0.52), at(-0.36, -0.52), at(-0.36, -0.36), at(-0.14, -0.20), at(-0.20, 0.0), at(-0.42, 0.08)], fill=INK)
    return img


def trainer():
    img, d = canvas()
    disc(d, 0.92, (184, 158, 214, 255))
    for s in (-1, 1):
        d.polygon([at(0, 0.24), at(s * 0.18, 0.36), at(s * 0.60, 0.32), at(s * 0.60, -0.34), at(s * 0.18, -0.30), at(0, -0.44)], fill=INK)
        d.polygon([at(s * 0.05, 0.18), at(s * 0.20, 0.27), at(s * 0.51, 0.24), at(s * 0.51, -0.26), at(s * 0.20, -0.22), at(s * 0.05, -0.31)], fill=PALE)
        for y in (0.12, -0.04):
            line(d, [(s * 0.18, y), (s * 0.42, y - 0.01)], 0.06)
    return img


def bank():
    img, d = canvas()
    disc(d, 0.92, (120, 158, 124, 255))
    for x, y in ((-0.26, -0.36), (0.26, -0.36), (-0.26, -0.16), (0.26, -0.16), (-0.26, 0.04), (0.0, 0.26)):
        d.ellipse([at(x - 0.34, y + 0.18), at(x + 0.34, y - 0.18)], fill=INK)
        d.ellipse([at(x - 0.27, y + 0.12), at(x + 0.27, y - 0.10)], fill=(255, 214, 70, 255))
    return img


def auction():
    img, d = canvas()
    disc(d, 0.92, (222, 128, 108, 255))
    line(d, [(0.04, 0.06), (0.50, -0.40)], 0.15)                                                 # its handle
    c, s = math.cos(math.radians(45)), math.sin(math.radians(45))
    box = lambda a, b: at(-0.12 + a * c - b * s, 0.22 + a * s + b * c)                              # its head, across that
    d.polygon([box(-0.36, 0.17), box(0.36, 0.17), box(0.36, -0.17), box(-0.36, -0.17)], fill=INK)
    for a in (-0.36, 0.36):
        d.polygon([box(a - 0.07, 0.24), box(a + 0.07, 0.24), box(a + 0.07, -0.24), box(a - 0.07, -0.24)], fill=INK)
    d.rounded_rectangle([at(-0.52, -0.42), at(0.10, -0.58)], radius=int(0.03 * BIG), fill=INK)      # what it strikes
    return img


def stable():
    img, d = canvas()
    disc(d, 0.92, (200, 160, 112, 255))
    line(d, [(0.28, -0.50), *arc(0, 0.10, 0.42, -35, 215), (-0.28, -0.50)], 0.22)
    for a in (-10, 40, 90, 140, 190):
        x, y = 0.42 * math.cos(math.radians(a)), 0.10 + 0.42 * math.sin(math.radians(a))
        d.ellipse([at(x - 0.045, y + 0.045), at(x + 0.045, y - 0.045)], fill=PALE)
    return img


def shop():
    img, d = canvas()
    disc(d, 0.92, (150, 186, 204, 255))
    d.ellipse([at(-0.46, 0.22), at(0.46, -0.60)], fill=INK)                                       # the bag
    d.polygon([at(-0.16, 0.30), at(0.16, 0.30), at(0.30, 0.0), at(-0.30, 0.0)], fill=INK)
    d.polygon([at(-0.30, 0.58), at(0.30, 0.58), at(0.14, 0.30), at(-0.14, 0.30)], fill=INK)       # its mouth
    line(d, [(-0.20, 0.27), (0.20, 0.27)], 0.09, PALE)                                           # the string
    d.ellipse([at(-0.17, -0.06), at(0.17, -0.40)], fill=(255, 214, 70, 255))
    return img


def cave():
    def shape(d, fill):
        d.polygon([at(-0.86, -0.66), at(-0.66, 0.10), at(-0.34, 0.42), at(-0.10, 0.74), at(0.26, 0.60), at(0.52, 0.24), at(0.72, -0.02), at(0.86, -0.66)], fill=fill)
    img = outlined(shape, (166, 146, 118, 255), grow=0.10)
    d = ImageDraw.Draw(img)
    d.polygon([at(-0.10, 0.74), at(0.26, 0.60), at(0.52, 0.24), at(0.72, -0.02), at(0.86, -0.66), at(0.46, -0.66), at(0.30, 0.10)], fill=(136, 116, 92, 255))
    d.ellipse([at(-0.40, 0.18), at(0.36, -0.62)], fill=INK)
    d.rectangle([at(-0.40, -0.22), at(0.36, -0.66)], fill=INK)
    return img


def mine():
    img = cave()
    d = ImageDraw.Draw(img)
    line(d, [(-0.36, -0.60), (0.30, 0.30)], 0.24)                                                # a pick across it
    line(d, arc(-0.18, -0.24, 0.72, 14, 92), 0.26)
    line(d, [(-0.36, -0.60), (0.30, 0.30)], 0.12, (222, 168, 96, 255))
    line(d, arc(-0.18, -0.24, 0.72, 14, 92), 0.13, (214, 220, 226, 255))
    return img


def tower():
    def shape(d, fill):
        d.polygon([at(-0.36, 0.30), at(0.36, 0.30), at(0.46, -0.78), at(-0.46, -0.78)], fill=fill)
        d.rectangle([at(-0.52, 0.56), at(0.52, 0.20)], fill=fill)
        for x in (-0.52, -0.13, 0.26):
            d.rectangle([at(x, 0.82), at(x + 0.26, 0.50)], fill=fill)
    img = outlined(shape, (196, 188, 174, 255), grow=0.09)
    d = ImageDraw.Draw(img)
    d.rectangle([at(-0.07, 0.06), at(0.07, -0.20)], fill=INK)
    d.ellipse([at(-0.16, -0.34), at(0.16, -0.66)], fill=INK)
    d.rectangle([at(-0.16, -0.50), at(0.16, -0.78)], fill=INK)
    return img


# Whose a place of a battleground is, by shape as well as by color: a shield, a diamond, a round. Being taken: the taker's
# shape with an empty middle.
def held(points, colour, taking=False):
    def shape(d, fill):
        d.polygon([at(x, y) for x, y in points], fill=fill)
    img = outlined(shape, colour, grow=0.08)
    if taking:
        ImageDraw.Draw(img).polygon([at(x * 0.52, y * 0.52) for x, y in points], fill=PALE)
    return img


SHIELD = [(-0.66, 0.74), (0.66, 0.74), (0.66, 0.02), (0.44, -0.42), (0.0, -0.80), (-0.44, -0.42), (-0.66, 0.02)]
DIAMOND = [(0.0, 0.88), (0.84, 0.0), (0.0, -0.88), (-0.84, 0.0)]
ROUND = [(0.60 * math.cos(math.pi * i / 18), 0.60 * math.sin(math.pi * i / 18)) for i in range(36)]
BLUE, RED, GREY = (52, 116, 224, 255), (206, 44, 32, 255), (150, 146, 138, 255)

MARKS = {
    "ally": lambda: held(SHIELD, BLUE),
    "allytake": lambda: held(SHIELD, BLUE, True),
    "horde": lambda: held(DIAMOND, RED),
    "hordetake": lambda: held(DIAMOND, RED, True),
    "nobody": lambda: held(ROUND, GREY),
    "cave": cave,
    "mine": mine,
    "tower": tower,
    "inn": inn,
    "smith": smith,
    "trainer": trainer,
    "bank": bank,
    "auction": auction,
    "stable": stable,
    "shop": shop,
    "door": door,
    "boss": lambda: skull((240, 232, 214, 255)),
    "fallen": lambda: skull((132, 126, 118, 255), True),
    "chest": chest,
    "note": note,
    "flag": flag,
    "badge": badge,
    "pin": lambda: pin((206, 44, 32, 255)),
    "pinoff": lambda: pin(PALE, hollow=True),
    "boat": boat,
    "zeppelin": zeppelin,
    "tram": tram,
    "lift": lift,
    "flight": lambda: flight((118, 190, 96, 255)),
    "flightoff": lambda: flight((58, 50, 42, 255), (186, 180, 168, 255)),
    "bang": bang,
    "ask": ask,
    "person": person,
    "dead": dead,
    "done": done,
    "grave": grave,
    "place": place,
    "sun": sun,
    "moon": moon,
    "star": star,
    "cloud": cloud,
    "clock": clock,
    "ring": lambda: soft(0.62, 0.98, 0.86),
    "dot": lambda: soft(-0.2, 0.9, 0.0001),
    "you": you,
    "next": next_ring,
    "point": point,
}


def write_tga(path, img):
    """Uncompressed, 32 bits, rows from the bottom up, 8 bits of alpha."""
    width, height = img.size
    px = img.load()
    with open(path, "wb") as f:
        f.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, width, height, 32, 8))
        for j in range(height - 1, -1, -1):
            f.write(b"".join(bytes((px[i, j][2], px[i, j][1], px[i, j][0], px[i, j][3])) for i in range(width)))


def main():
    os.makedirs(MEDIA, exist_ok=True)
    os.makedirs(PREVIEW, exist_ok=True)
    names = list(MARKS)
    sheet = Image.new("RGBA", (len(names) * 80, 240), (0, 0, 0, 255))
    ImageDraw.Draw(sheet).rectangle([0, 0, sheet.width, 80], fill=(222, 204, 160, 255))
    ImageDraw.Draw(sheet).rectangle([0, 80, sheet.width, 160], fill=(70, 96, 60, 255))
    ImageDraw.Draw(sheet).rectangle([0, 160, sheet.width, 240], fill=(30, 30, 34, 255))
    for n, name in enumerate(names):
        # (the colour of clear pixels is that of the nearest drawn one, so the game's smoothing does not
        # bring a dark fringe in from them)
        big = MARKS[name]()
        small = big.resize((SIZE, SIZE), Image.LANCZOS)
        if len(sys.argv) == 1 or name in sys.argv[1:]:
            write_tga(os.path.join(MEDIA, "mark_%s.tga" % name), small)
        for row in range(3):
            sheet.alpha_composite(small, (n * 80 + 8, row * 80 + 8))
            tiny = big.resize((20, 20), Image.LANCZOS)
            sheet.alpha_composite(tiny, (n * 80 + 56, row * 80 + 56))
        lit = sum(1 for p in small.get_flattened_data() if p[3] > 8)
        print("%-10s %d%% of it drawn" % (name, 100 * lit // (SIZE * SIZE)))
    sheet.save(os.path.join(PREVIEW, "globe_marks.png"))
    print("sheet:", os.path.join(PREVIEW, "globe_marks.png"))


if __name__ == "__main__":
    main()
