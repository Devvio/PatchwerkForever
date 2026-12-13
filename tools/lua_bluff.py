"""Check that Thunder Bluff is climbed only by its lifts, on the packed data with the addon's own planner.

    python lua_bluff.py

The planner knows no heights: it steps between any two cells side by side that are a way. Until Routes 1.5.3 a
floor that walls.py made ground was joined to the land beside it whatever their heights, so a plank on the bluff's
top, over the cliff, was a way down to its foot: (-1380, 60) to (-1260, 60) went up the cliff at (-1317, -121), from
height 51 to 164 between two cells side by side, in 66 s and by no lift. This asks, of the data as the game gets it
(Planner.lua and Kalimdor's map data):

  * no cell whose ground is a floor and cell of land or water beside it, both a way, anywhere at the bluff (WINDOW),
    are more than walls.py's STEP apart in height. The heights are not in the packed data; they are made again from
    the game's files for this window as walls.py makes them (walls.find, about ten seconds): each cell's ground is
    its open land and the floors it holds (walls.leaks; a cell with two floors one over the other meets both, as
    the one layer of cells has it; land beside land is the terrain's own, which is too steep to walk at a cliff);
  * from each place at the bluff's foot (FOOT) to each on its top (TOP), on foot: there is a way, it takes one of
    the lifts told by hand (hand_links.txt), every other link on it is a bridge between two rises (both ends on
    top) or told by hand, and no step of the walk is between two cells that do not meet in height.

Returns 1 (and says what) where any of that is not so. Needs the game's files, as walls.py does.
"""
import math
import re
import sys

import walls
from casc import Storage
from links import height
from lua_journeys import runtime
from nav import Ground, cell_of, world_of
from wmo import placements, scenery_placements
from world import map_files

MAP = 1
WINDOW = (-1500.0, -900.0, -300.0, 400.0)         # world X from, to; world Y from, to
HIGH = 100.0                                      # yards: ground over this is on the bluff (its foot is at 40 to 60,
                                                  # its rises at 120 to 170)
# world x, y (read off walls.py's picture of the bluff and the ground's heights; main() checks each one's height)
FOOT = [("south of the bluff", (-1380.0, 60.0)), ("under the plank at its south-east", (-1325.0, -135.0)),
        ("under the bridge to Hunter Rise", (-1346.0, -10.0)), ("east of the bluff", (-1031.0, -35.0))]
TOP = [("the main rise, south", (-1260.0, 60.0)), ("the main rise, its middle", (-1200.0, -30.0)),
       ("Spirit Rise", (-998.0, 260.0)), ("Elder Rise", (-1073.0, -210.0)), ("Hunter Rise", (-1377.0, -127.0))]
LIFT_NEAR = 45.0                                  # yards from a link's two ends to a lift's, to be that lift


def told():
    """The ways at the bluff told by hand (hand_links.txt): [(x, y, x, y, a lift or not)]."""
    out = []
    for line in open("hand_links.txt", encoding="utf-8"):
        got = re.match(r"\s*(\d+)\s+(-?[\d.]+)\s+(-?[\d.]+)\s+(-?[\d.]+)\s+(-?[\d.]+)\s+[\d.]+\s+(.*)", line)
        if got and int(got.group(1)) == MAP:
            ax, ay, bx, by = (float(got.group(n)) for n in range(2, 6))
            if WINDOW[0] <= ax <= WINDOW[1] and WINDOW[2] <= ay <= WINDOW[3]:
                out.append((ax, ay, bx, by, "lift" in got.group(6)))
    return out


def main():
    lua, ns = runtime()
    P = ns.Planner
    P.smooth = False                                  # (the walk cell by cell, not the line drawn)
    wrong = []

    def way(cell):
        return P.Nearest(MAP, cell[0], cell[1], 0) is not None

    # the ground at the bluff as walls.py makes it, for the heights
    store = Storage(r"G:/Games/World of Warcraft", "wowf")
    terrain = Ground("world/map_%d.bin" % MAP, walls=False)
    files = map_files(store)[MAP]
    shut, over, made, floors, _heights, _closed, count = walls.find(
        store, terrain, placements(store, files), walls.kept(walls.link_ends(MAP)), list(WINDOW), None,
        scenery_placements(store, files))
    found = walls.leaks(terrain, shut, over, made, floors, count["levels"], way=way)
    apart = {}
    for far, a, b in found:
        apart[(a, b)] = apart[(b, a)] = far
    print("  cells side by side that are a way and do not meet in height, at the bluff: %d%s" % (
        len(found), "   WRONG" if found else ""))
    for far, a, b in found[:12]:
        print("    at world (%.0f, %.0f): %.0f yards between the two cells' ground" % (world_of(a[0] + 0.5, a[1] + 0.5) + (far,)))
    if found:
        wrong.append("%d pairs of cells side by side at the bluff do not meet in height (the furthest %.0f yards apart, "
                     "at world (%.0f, %.0f))" % ((len(found), found[0][0]) + world_of(found[0][1][0] + 0.5, found[0][1][1] + 0.5)))

    ground = Ground("world/map_%d.bin" % MAP)         # (with walls.py's floors: a cell's height where it is a floor)
    hand = told()
    lifts = [h for h in hand if h[4]]
    if len(lifts) < 4:
        wrong.append("hand_links.txt has %d lifts at the bluff, not its four" % len(lifts))

    def cell(spot):
        got = P.Nearest(MAP, int(cell_of(*spot)[0]), int(cell_of(*spot)[1]), 6)
        return (got[0], got[1]) if got else None

    def is_told(a, b, only_lifts):
        (ax, ay), (bx, by) = world_of(a[0] + 0.5, a[1] + 0.5), world_of(b[0] + 0.5, b[1] + 0.5)
        for x0, y0, x1, y1, lift in hand:
            if only_lifts and not lift:
                continue
            for (px, py), (qx, qy) in (((x0, y0), (x1, y1)), ((x1, y1), (x0, y0))):
                if math.hypot(ax - px, ay - py) <= LIFT_NEAR and math.hypot(bx - qx, by - qy) <= LIFT_NEAR:
                    return True
        return False

    ends = {}
    for name, spot in FOOT + TOP:
        at = cell(spot)
        ends[name] = at
        low = (name, spot) in FOOT
        h = at and height(ground, *at)
        if at is None or (h > HIGH) == low:
            wrong.append("%s, world (%.0f, %.0f): %s" % (name, spot[0], spot[1], "no ground there" if at is None else
                                                         "its ground is at height %.0f: not at the bluff's %s" % (
                                                             h, "foot" if low else "top")))
            ends[name] = None

    for low, a in FOOT:
        for high, b in TOP:
            s, g = ends[low], ends[high]
            if not s or not g:
                continue
            got = P.Route(MAP, s[0], s[1], g[0], g[1], lua.table())
            if not got:
                print("  %s to %s: no way   WRONG" % (low, high))
                wrong.append("no way from %s to %s" % (low, high))
                continue
            line = P.Line(MAP, s[0], s[1], g[0], g[1], got)
            pts = [(int(p[1]), int(p[2]), p[3]) for p in line.points.values()]
            bad, by_lift, bridges, worst = [], 0, 0, 0.0
            for (ax, ay, _), (bx, by, how) in zip(pts, pts[1:]):
                if how == "link":
                    if is_told((ax, ay), (bx, by), True):
                        by_lift += 1
                    elif height(ground, ax, ay) > HIGH and height(ground, bx, by) > HIGH:
                        bridges += 1
                    elif not is_told((ax, ay), (bx, by), False):
                        bad.append("a link that is no lift, from height %.0f at world (%.0f, %.0f) to %.0f" % (
                            (height(ground, ax, ay),) + world_of(ax + 0.5, ay + 0.5) + (height(ground, bx, by),)))
                    continue
                # a straight run of cells: each step of it
                n = max(abs(bx - ax), abs(by - ay))
                dx, dy = (bx - ax) // n if n else 0, (by - ay) // n if n else 0
                for i in range(n):
                    c, d = (ax + dx * i, ay + dy * i), (ax + dx * (i + 1), ay + dy * (i + 1))
                    steps = [(c, d)] if not (dx and dy) else [(c, (d[0], c[1])), ((d[0], c[1]), d), (c, (c[0], d[1])),
                                                              ((c[0], d[1]), d)]
                    for pair in steps:
                        far = apart.get(pair)
                        if far:
                            worst = max(worst, far)
                            bad.append("a step between two cells %.0f yards apart in height at world (%.0f, %.0f)" % (
                                (far,) + world_of(pair[0][0] + 0.5, pair[0][1] + 0.5)))
            if not by_lift:
                bad.append("it takes no lift")
            print("  %s to %s: %.0f s, %.0f yd on foot, %d lift(s), %d bridge(s)%s" % (
                low, high, line.seconds, line.yards, by_lift, bridges, ("   WRONG: " + "; ".join(bad[:3])) if bad else ""))
            wrong += ["%s to %s: %s" % (low, high, b) for b in bad[:3]]

    print("wrong: %d%s" % (len(wrong), "".join("\n  " + w for w in wrong)))
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())
