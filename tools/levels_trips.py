"""Routes into the insides of buildings, caves and cities, and out again, by the prototype.

    python levels_trips.py                                   every trip below; returns 1 where one fails
    python levels_trips.py look <map> <world x> <world y> [yards]    what each level holds round a spot

INTERIORS-BLUEPRINT.md, milestone 1. Read from world/ as walls.py leaves it (the walls, the levels of levels.py,
and the graph with the joins as links), with nav.py's search: the same search the addon's planner makes, on the
same graph, before any of it is packed.

A spot inside is given with its height. The game tells an addon no height, but the tools know every floor's: the
spot's cell is the one within REACH yards, on whatever level, whose ground is nearest that height. Asked of each
trip, in and out:

  * the spot inside is on the level it should be (a higher one, or the ground for the places that are ground);
  * there is a route, no longer than the trip says;
  * walked cell by cell, it never steps between two cells side by side whose grounds are more than STEEP yards
    apart, and changes level only by a join (levels.py) or a link laid by hand (a lift);
  * where the trip says so, it takes a link laid by hand (Thunder Bluff is climbed by its lifts and by nothing
    else, with levels as without).

And of Ironforge, which is ground: every place in it is walked to from its gate in no more seconds than in the
data before levels (backup/world-2026-12-13-before-levels).
"""
import math
import os
import sys

import walls as W
from links import height
from nav import CELL, WIDE, Coarse, Ground, _F, cell_of, cells_of, nearest_passable, route, world_of
from world import WALK

REACH = 14.0                     # yards from a spot inside to its cell
STEEP = 13.0                     # yards between the grounds of two cells side by side, at most
BEFORE = "backup/world-2026-12-13-before-levels"

# (name, map, the spot outside (world x, y), the spot inside (world x, y, height), "up" for a higher level or
# "ground", the most yards the walk may be, whether it must take a link laid by hand)
TRIPS = [
    # Goldshire's inn: a house on the land, with a room over it and a cellar under it
    ("Goldshire inn, the ground floor", 0, (-9462.0, 62.0), (-9466.0, 16.0, 57.0), "ground", 120.0, False),
    ("Goldshire inn, the upper floor", 0, (-9462.0, 62.0), (-9462.0, 4.0, 64.0), "up", 160.0, False),
    ("Goldshire inn, the cellar", 0, (-9462.0, 62.0), (-9475.0, -13.0, 50.0), "up", 200.0, False),
    # the Fargodeep Mine: two tunnels under a hill that is itself walked
    ("Fargodeep Mine, the upper tunnel", 0, (-9740.0, 250.0), (-9781.0, 127.0, 26.0), "up", 500.0, False),
    ("Fargodeep Mine, the lower tunnel", 0, (-9740.0, 250.0), (-9831.0, 85.0, 1.0), "up", 600.0, False),
    # the Undercity: tiers of a city under a ruin, entered by its lifts (hand_links.txt) from the hall in the ruins
    ("the Undercity, the Trade Quarter", 0, (2060.0, 290.0), (1594.0, 215.0, -66.0), "up", 900.0, True),
    ("the Undercity, an outer quarter", 0, (2060.0, 290.0), (1602.0, 131.0, -62.0), "up", 1000.0, True),
    ("the Undercity, the upper ring", 0, (2060.0, 290.0), (1598.0, 165.0, -41.0), "up", 900.0, True),
    ("the Undercity, the hall before its lifts", 0, (2060.0, 290.0), (1596.0, 217.0, 58.0), "up", 700.0, False),
    ("the Undercity's flight master", 0, (2060.0, 290.0), (1567.0, 267.0, -43.0), "up", 900.0, True),
    # Kalimdor: the largest place under the ground (in Tanaris, 11,610 cells), and the one in Desolace
    ("Tanaris, the caves in its south", 1, (-7224.0, -3735.0), (-8396.0, -4383.0, -212.0), "up", 4500.0, False),
    ("Desolace, the caves in its west", 1, (-1768.0, 3264.0), (-1400.0, 2867.0, 79.0), "up", 2500.0, False),
    # Zephras Isle: its largest building, three levels of it
    ("Zephras Isle, its largest building", 2991, (3020.0, 490.0), (3092.0, 562.0, 816.0), "up", 600.0, False),
    ("Zephras Isle, the top of it", 2991, (3020.0, 490.0), (3092.0, 571.0, 784.0), "up", 800.0, False),
]

# Ironforge (lua_tram.py's places), from its gate
GATE = (-5017.0, -830.0)
IRONFORGE = [("The Forlorn Cavern", (-4626.0, -1135.0)), ("The Mystic Ward", (-4686.0, -921.0)),
             ("the Hall of Explorers", (-4669.0, -1272.0)), ("The Great Forge", (-4820.0, -1153.0)),
             ("Tinker Town", (-4815.0, -1249.0)), ("The Commons", (-4903.0, -937.0)),
             ("The Military Ward", (-4964.0, -1217.0)), ("The Military Ward's hall", (-5048.0, -1268.0))]


class World:
    def __init__(self, map_id, folder="world"):
        self.map = map_id
        self.ground = Ground(os.path.join(folder, "map_%d.bin" % map_id))
        self.coarse = Coarse.open(os.path.join(folder, "nav_%d_linked.bin" % map_id))
        self.joins = set()
        for (ax, ay), la, (bx, by), lb, _yards in self.ground.joins:
            a, b = (ax + WIDE * la, ay), (bx + WIDE * lb, by)
            self.joins.add((a, b))
            self.joins.add((b, a))
        self.levels = sorted({tx // 64 for tx, _ty in self.ground.tiles})
        self.lifts = set()                   # the ways between levels told by hand (walls.level_links)
        if folder == "world":
            for _name, a, b, _seconds, _oneway, _told in W.level_links(map_id, self.ground):
                if a and b:
                    self.lifts.add((a, b))
                    self.lifts.add((b, a))

    def at(self, cell):
        """A cell's ground height, or None for water (only its bed is known) and for no way."""
        if self.ground.kind(*cell) != WALK:
            return None
        return height(self.ground, *cell)

    def inside(self, x, y, h, reach=REACH):
        """The cell within reach of a spot, on whatever level, whose ground is nearest a height: (cell, level,
        its height), or None."""
        cx, cy = (int(v) for v in cell_of(x, y))
        r = int(math.ceil(reach / CELL))
        best = None
        for n in self.levels:
            for dx in range(-r, r + 1):
                for dy in range(-r, r + 1):
                    cell = (cx + dx + WIDE * n, cy + dy)
                    got = self.at(cell)
                    if got is None or math.hypot(dx, dy) * CELL > reach:
                        continue
                    rank = (abs(got - h), math.hypot(dx, dy))
                    if best is None or rank < best[0]:
                        best = (rank, cell, n, got)
        return best and best[1:]

    def walk(self, start, goal):
        """(yards, the cells, the levels in turn with how many cells on each, what is wrong with it)"""
        found = route(self.ground, self.coarse, start, goal)
        if not found:
            return None
        cells = cells_of(self.ground, self.coarse, start, goal, found)
        yards, wrong, by_hand, turns = 0.0, [], 0, []
        for a, b in zip(cells, cells[1:]):
            la, lb = a[0] // WIDE, b[0] // WIDE
            if not turns or turns[-1][0] != la:
                turns.append([la, 0])
            turns[-1][1] += 1
            side = la == lb and max(abs(a[0] - b[0]), abs(a[1] - b[1])) <= 1
            if side:
                yards += math.hypot(a[0] - b[0], a[1] - b[1]) * CELL
                ha, hb = self.at(a), self.at(b)
                if ha is not None and hb is not None and abs(ha - hb) > STEEP:
                    wrong.append("a step of %.0f yards in height at world (%.0f, %.0f), level %d" % (
                        (abs(ha - hb),) + world_of(*a) + (la,)))
            elif (a, b) in self.joins:
                yards += math.hypot(a[0] % WIDE - b[0] % WIDE, a[1] - b[1]) * CELL
            else:
                by_hand += 1                                # (a link laid by hand: a lift, a tunnel, a bridge)
                if la != lb and (a, b) not in self.lifts:
                    wrong.append("a change of level that is no join at world (%.0f, %.0f)" % world_of(*a))
        last = cells[-1][0] // WIDE
        if not turns or turns[-1][0] != last:
            turns.append([last, 0])
        turns[-1][1] += 1
        return yards, cells, turns, wrong, by_hand, found["real"]


def look(map_id, x, y, reach=40.0):
    w = World(map_id)
    cx, cy = (int(v) for v in cell_of(x, y))
    r = int(math.ceil(reach / CELL))
    print("map %d, round world (%.0f, %.0f), cell (%d, %d), %d yards each way: what each level holds" % (
        map_id, x, y, cx, cy, reach))
    for n in w.levels:
        cells = {}
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                got = w.at((cx + dx + WIDE * n, cy + dy))
                if got is not None:
                    cells[(dx, dy)] = got
        if not cells:
            continue
        hs = sorted(cells.values())
        print("level %d: %d cells, heights %.0f to %.0f (middle %.0f)" % (n, len(cells), hs[0], hs[-1], hs[len(hs) // 2]))
        for dy in range(-r, r + 1):
            row = ""
            for dx in range(-r, r + 1):
                got = cells.get((dx, dy))
                kind = w.ground.kind(cx + dx + WIDE * n, cy + dy)
                row += "+" if (dx, dy) == (0, 0) and got is None else "~" if got is None and _F[kind] else \
                    " " if got is None else chr(ord("a") + max(0, min(25, int((got - hs[0]) / max(1.0, hs[-1] - hs[0]) * 25))))
            print("   " + row)
    near = [j for j in w.ground.joins if abs(j[0][0] - cx) <= r and abs(j[0][1] - cy) <= r]
    print("joins with an end here: %d" % len(near))
    for (ax, ay), la, (bx, by), lb, yards in near[:40]:
        print("   level %d world (%.0f, %.0f) height %s  to  level %d world (%.0f, %.0f) height %s, %d yards" % (
            (la,) + world_of(ax, ay) + (w.at((ax + WIDE * la, ay)), lb) + world_of(bx, by) + (w.at((bx + WIDE * lb, by)), yards)))


def main():
    worlds, failed = {}, 0

    def world(map_id, folder="world"):
        if (map_id, folder) not in worlds:
            worlds[(map_id, folder)] = World(map_id, folder)
        return worlds[(map_id, folder)]

    for name, map_id, outside, inside, where, most, lift in TRIPS:
        w = world(map_id)
        a = nearest_passable(w.ground, *cell_of(*outside), reach=6)
        spot = w.inside(*inside)
        said = []
        if not a:
            said.append("the spot outside is on no ground")
        if not spot:
            said.append("no ground within %.0f yards of the spot inside" % REACH)
        if a and spot:
            cell, level, h = spot
            if abs(h - inside[2]) > 4.0:
                said.append("the nearest floor there is at %.0f, not %.0f" % (h, inside[2]))
            if (where == "up") != (level > 0):
                said.append("the spot is on level %d" % level)
            for start, goal, way in ((a, cell, "in"), (cell, a, "out")):
                got = w.walk(start, goal)
                if not got:
                    said.append("no route %s" % way)
                    continue
                yards, _cells, turns, wrong, by_hand, real = got
                print("%-44s %-3s %5.0f yards, %4.0f s; levels %s%s" % (
                    name, way, yards, real, " > ".join("%d x%d" % (n, c) for n, c in turns),
                    "; links laid by hand: %d" % by_hand if by_hand else ""))
                if yards > most:
                    said.append("%s: %.0f yards, more than %.0f" % (way, yards, most))
                if lift and not by_hand:
                    said.append("%s: takes no lift" % way)
                said.extend("%s: %s" % (way, text) for text in wrong[:3])
        for text in said:
            print("   WRONG: %s: %s" % (name, text))
        failed += bool(said)

    # Ironforge: ground, and none of it lost
    new, old = world(0), None
    if os.path.exists(os.path.join(BEFORE, "map_0.bin")):
        old = world(0, BEFORE)
    for name, spot in IRONFORGE:
        costs = []
        for w in (new, old):
            if not w:
                continue
            a = nearest_passable(w.ground, *cell_of(*GATE), reach=6)
            b = nearest_passable(w.ground, *cell_of(*spot), reach=6)
            found = a and b and route(w.ground, w.coarse, a, b)
            costs.append(found["real"] if found else None)
        print("%-44s from the gate %s s%s" % ("Ironforge: " + name, "no route" if costs[0] is None else "%.0f" % costs[0],
                                             "" if len(costs) < 2 else " (before levels: %s)" % (
                                                 "no route" if costs[1] is None else "%.0f" % costs[1])))
        if costs[0] is None or (len(costs) > 1 and costs[1] is not None and costs[0] > costs[1] * 1.05 + 5):
            print("   WRONG: Ironforge: %s" % name)
            failed += 1
    print("trips: %d; wrong: %d" % (len(TRIPS) + len(IRONFORGE), failed))
    return 1 if failed else 0


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "look":
        look(int(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5]) if len(sys.argv) > 5 else 40.0)
        raise SystemExit
    raise SystemExit(main())
