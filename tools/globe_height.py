"""How high the land is, for Globe (Thread) to raise its map by (Globe.lua: Raised Land).

    python globe_height.py      writes addons/PatchwerkForever_Thread_Globe/Heights.lua and world/look_heights.png

What it reads: world/globe_base_<map>.npz, each continent's 33-yard chunks (how wet, how high, whether there
is terrain), as tools/globe_art.py keeps them. Nothing of the game's own files is read here.

What it writes: for each continent a grid of heights, PER to a terrain tile each way (133 yards apart), over
the tiles its land lies in. A height is the land's, in yards above the sea, smoothed a little so that the map
rises and falls as hills do and not in steps; the sea, lakes and anything below the sea are 0. Each is one
character of a row's text: '?' (63) is 0 and '~' (126) is MOST yards, 64 steps in all. (Those characters need no
escaping in a Lua long string, and none of them is '=': so the string's end, ]=], cannot be among them.)
"""
import os

import numpy as np
from PIL import Image

from globe_art import ADDON, PLACE, WORLD, dry_chunks, soft

PER = 4                       # heights to a terrain tile, each way (a tile is 16 chunks: one height to 4 x 4 chunks)
MOST = 1200                   # yards: the highest a height is written (Hyjal's top is above it, and flat there)
SMOOTH = 3.0                  # how far the heights are smoothed (in heights: about 100 yards)
ZERO = 63                     # the character of height 0 ('?'); the 64 steps go up to '~'


def heights_of(map_id):
    """A continent's heights (yards, PER to a tile), and the first tile column and row they cover."""
    base = dict(np.load(os.path.join(WORLD, "globe_base_%d.npz" % map_id)))
    dry = dry_chunks(base)
    h = np.where(dry, np.clip(base["height"], 0, MOST), 0).astype(np.float32)
    n = 16 // PER
    grid = h.reshape(1024 // n, n, 1024 // n, n).mean(axis=(1, 3))
    land = dry.reshape(1024 // n, n, 1024 // n, n).any(axis=(1, 3))
    ys, xs = np.nonzero(land)
    # (whole tiles, and one more all round, so that the land's edge falls away to the sea within the grid)
    tx0, tx1 = max(0, xs.min() // PER - 1), min(64, xs.max() // PER + 2)
    ty0, ty1 = max(0, ys.min() // PER - 1), min(64, ys.max() // PER + 2)
    # (soft takes what it is given as 0 to 1, and keeps 256 steps of it: finer than the 64 written)
    grid = soft(grid / MOST, SMOOTH)[ty0 * PER:ty1 * PER, tx0 * PER:tx1 * PER] * MOST
    return np.clip(grid, 0, MOST), tx0, ty0


def main():
    lines = ["-- Globe (Thread): how high the land is, for the globe to raise its map by. Written by",
             "-- tools/globe_height.py (python globe_height.py).",
             "local _, ns = ...", "",
             "-- per: heights to a terrain tile, each way; most: the yards the highest character ('~') stands for,",
             "-- '?' being 0; each continent: the first tile column and row its heights cover, and its rows, one",
             "-- character a height",
             "ns.HEIGHTS = { per = %d, most = %d, zero = %d, steps = 63, continents = {" % (PER, MOST, ZERO)]
    looks = []
    for map_id in PLACE:
        grid, tx0, ty0 = heights_of(map_id)
        steps = np.clip(np.round(grid / MOST * 63), 0, 63).astype(np.uint8)
        lines.append("\t[%d] = { x0 = %d, y0 = %d, w = %d, h = %d, rows = {" % (map_id, tx0, ty0, steps.shape[1], steps.shape[0]))
        for row in steps:
            text = bytes((row + ZERO).tolist()).decode("ascii")
            assert "]=]" not in text and "\n" not in text
            lines.append("\t\t[=[%s]=]," % text)
        lines.append("\t} },")
        looks.append(Image.fromarray((steps * 4).astype(np.uint8)))
        print("  %d: %d x %d heights from tile %d, %d; the highest %d yards, %.0f%% of them land"
              % (map_id, steps.shape[1], steps.shape[0], tx0, ty0, grid.max(), 100 * (steps > 0).mean()))
    lines.append("} }")
    path = os.path.join(ADDON, "Heights.lua")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    sheet = Image.new("L", (sum(i.width for i in looks), max(i.height for i in looks)), 0)
    x = 0
    for i in looks:
        sheet.paste(i, (x, 0))
        x += i.width
    sheet.save(os.path.join(WORLD, "look_heights.png"))
    print("written Heights.lua (%.0f KB) and world/look_heights.png" % (os.path.getsize(path) / 1e3))


if __name__ == "__main__":
    main()
