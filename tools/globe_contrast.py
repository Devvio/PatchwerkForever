"""Globe (Thread): can it be read? Every word drawn, and every line that tells something, against the ground it lies on.

    python lua_globe.py contrast            the scenes below, side by side; fails under the least
    python lua_globe.py contrast book       only that, with every word and what it has

The pictures are globe_shot.py's. As each word is about to be drawn, what is there already is its ground: the contrast
of its colour with that is worked out as the web's rules have it (WCAG 2: 1 to 21), and what three quarters of its
ground gives at least is what it has. A word with an outline stands on that: it has the better of the two. A line has the
better of its middle and its edges, against what is beside it.
"""
import math
import multiprocessing
import os
import sys
import time

import numpy as np

import globe_shot

WORDS, LINES = 4.5, 3.0               # the least a word and a line are to have
SCENES = ["whole", "night", "zone", "close", "book", "here", "find", "card", "ways", "said", "hints", "wherenext", "window", "firstwindow", "lists", "board", "group", "letters", "tip", "long", "controls", "fight", "settings"]
LINE_ART = ["Interface\\AddOns\\PatchwerkForever_Thread_Globe\\Art\\" + n for n in ("line",)]


def light(rgb):
    c = np.asarray(rgb, np.float64)
    c = np.where(c <= 0.03928, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return c @ np.array([0.2126, 0.7152, 0.0722])


def ratio(a, b):
    a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
    return (np.maximum(a, b) + 0.05) / (np.minimum(a, b) + 0.05)


class Measured(globe_shot.Canvas):
    def __init__(self, *a):
        super().__init__(*a)
        self.found = []               # (kind, what, contrast, size in points)
        self.strokes = {}

    def words(self, e, rect, clip, alpha):
        r = e.o
        L, T, R, B = rect
        x0, x1 = max(0, int(max(L, clip[0]))), min(self.w, int(math.ceil(min(R, clip[2]))))
        y0, y1 = max(0, int(max(T, clip[1]))), min(self.h, int(math.ceil(min(B, clip[3]))))
        seen = alpha * (r.calpha or 1)
        # (a word more than half faded is on its way out; a button that cannot be pressed now is dim to say so)
        if e.text and x1 - x0 > 3 and y1 - y0 > 3 and seen >= 0.5:
            ground = self.a[y0:y1, x0:x1].reshape(-1, 3).copy()
            base = tuple((r.colour or r.base).values())[:3]
            font = globe_shot.font_of(r.font, (r.size or 12) * self.k)
            runs = {}
            for line, _ in globe_shot.wrapped(e.text, base, font, 0, True, 0):
                for s, c in line:
                    if s.strip():
                        runs[tuple(c[:3])] = runs.get(tuple(c[:3]), "") + s
            flags = str(r.flags or "")
            for c, s in runs.items():
                mixed = np.array(c) * seen + ground * (1 - seen)
                has = float(np.percentile(ratio(light(mixed), light(ground)), 25))
                if "OUTLINE" in flags:
                    edge = ground * (1 - seen)
                    has = max(has, float(np.percentile(ratio(light(mixed), light(edge)), 25)))
                self.found.append(("word", s.strip() + ("  " + " ".join("%.2f" % q for q in c) if has < WORDS else ""), has, r.size or 12))
        super().words(e, rect, clip, alpha)

    def quad(self, pts, uv, colour, alpha, clip, mips, *rest):
        file = next((f for f in (LINE_ART if mips is not None else ()) if globe_shot.picture(f) is mips), None)
        if not file or alpha < 0.05:
            return super().quad(pts, uv, colour, alpha, clip, mips, *rest)
        p = np.array(pts, np.float64)
        x0, y0 = max(0, int(p[:, 0].min()) - 1, int(clip[0])), max(0, int(p[:, 1].min()) - 1, int(clip[1]))
        x1, y1 = min(self.w, int(p[:, 0].max()) + 2, int(clip[2])), min(self.h, int(p[:, 1].max()) + 2, int(clip[3]))
        before = self.a[y0:y1, x0:x1].copy()
        super().quad(pts, uv, colour, alpha, clip, mips, *rest)
        if before.size > 60:
            has = ratio(light(self.a[y0:y1, x0:x1]), light(before))
            drawn = has[has > 1.02]
            if drawn.size > 8:
                self.strokes.setdefault("%s, colour %s" % (file.split("\\")[-1], " ".join("%.2f" % c for c in colour[:3])), []).append(float(np.percentile(drawn, 90)))


def measure(name, w=1920, h=1080):
    g = globe_shot.Game(w, h)
    globe_shot.SHOTS[name][0](g)
    c = Measured(g.w, g.h, g.k)
    c.draw(g.lua.globals().SHOT.Scene())
    for what, each in c.strokes.items():
        if len(each) >= 6:            # (what three quarters of its strokes have)
            c.found.append(("line", what + ", %d strokes" % len(each), float(np.percentile(each, 25)), 0))
    return name, c.found


def main(args):
    began = time.time()
    names = args or SCENES
    bad = 0
    with multiprocessing.Pool(min(len(names), max(1, (os.cpu_count() or 2)))) as pool:
        for name, found in pool.imap(measure, names):
            low = sorted({(round(c, 1), kind, what[:60], size) for kind, what, c, size in found if args or c < (WORDS if kind == "word" else LINES)})
            bad += sum(1 for one in low if one[0] < (WORDS if one[1] == "word" else LINES))
            print("  %-12s %3d words and lines, the least %.1f" % (name, len(found), min(c for _, _, c, _ in found)))
            for one in low:
                print("      %4.1f  %s  %r  (%s points)" % one)
    print("Globe (Thread), to be read: %s  (%d s)" % ("%d too faint." % bad if bad else "all passed.", time.time() - began))
    return bad


if __name__ == "__main__":
    sys.exit(1 if main(sys.argv[1:]) else 0)
