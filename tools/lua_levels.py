"""Check the routes into the insides of buildings, caves and cities on the packed data, with the addon's own planner.

    python lua_levels.py

INTERIORS-BLUEPRINT.md, milestone 2. The trips of levels_trips.py (an inn's upper floor and cellar, a mine under a
hill, the Undercity's tiers, Thunder Bluff), asked of Planner.lua on the map data as the game gets it, each against
the prototype (nav.py on world/):

  * the planner finds the way in and the way out, and its seconds are the prototype's (within TOLERANCE);
  * the line it draws stays on ground: every yard of its walked stretches is over a cell that is a way on the
    level the stretch is on, and it changes level only at a link;
  * its last point is on the level the spot inside is on, and WorldOf puts a cell of a higher level at the same
    place in the world as the ground's cell under or over it;
  * the map's data says how many levels it has, and Level and OnLevel agree with the cells.

Returns 1 (and says what) where any of that is not so.
"""
import math
import sys

from levels_trips import TRIPS, World
from lua_trips import LUA, planner
from nav import WIDE, cell_of, nearest_passable, route

TOLERANCE = 0.01                 # of the prototype's seconds


def main():
    worlds, planners, failed = {}, {}, 0
    print(LUA)
    for name, map_id, outside, inside, _where, _most, _lift in TRIPS:
        if map_id not in worlds:
            worlds[map_id] = World(map_id)
            planners[map_id] = planner(map_id)
            lua, P, _loaded = planners[map_id]
            w = worlds[map_id]
            levels = P.Levels(map_id)
            print("map %d: levels in the data: %d (the prototype's: %d)" % (map_id, levels, len(w.levels)))
            if levels != len(w.levels) or P.Level(map_id, 3 * WIDE + 5) != 3 or P.OnLevel(map_id, 2 * WIDE + 7, 1) != WIDE + 7:
                print("   WRONG: the levels of map %d" % map_id)
                failed += 1
        lua, P, _loaded = planners[map_id]
        w = worlds[map_id]
        a = nearest_passable(w.ground, *cell_of(*outside), reach=6)
        spot = w.inside(*inside)
        said = []
        if not (a and spot):
            said.append("the prototype has no such spot")
        else:
            cell, level, _h = spot
            ax, ay = P.WorldOf(map_id, cell[0], cell[1])
            bx, by = P.WorldOf(map_id, cell[0] % WIDE, cell[1])
            if abs(ax - bx) > 0.01 or abs(ay - by) > 0.01 or P.Level(map_id, cell[0]) != level:
                said.append("WorldOf or Level is wrong for the cell of level %d" % level)
            if P.KindAt(map_id, cell[0], cell[1]) == 0:
                said.append("the spot's cell is no way in the packed data")
            for start, goal, way in ((a, cell, "in"), (cell, a, "out")):
                proto = route(w.ground, w.coarse, start, goal)
                found = P.Route(map_id, start[0], start[1], goal[0], goal[1], lua.table())
                if not found or not proto:
                    said.append("%s: %s" % (way, "no route in the game's planner" if proto else "no route in the prototype"))
                    continue
                if abs(found.real - proto["real"]) > TOLERANCE * proto["real"] + 0.1:
                    said.append("%s: %.1f s, the prototype's %.1f" % (way, found.real, proto["real"]))
                line = P.Line(map_id, start[0], start[1], goal[0], goal[1], found)
                pts = [(p[1], p[2], p[3]) for p in line.points.values()]
                off = total = jumps = 0
                for (px, py, _), (qx, qy, how) in zip(pts, pts[1:]):
                    la, lb = P.Level(map_id, math.floor(px + 0.5)), P.Level(map_id, math.floor(qx + 0.5))
                    if how != "walk":
                        continue
                    if la != lb:
                        jumps += 1
                        continue
                    n = max(1, int(math.hypot(qx - px, qy - py) * 4))
                    for i in range(n + 1):
                        x, y = px + (qx - px) * i / n, py + (qy - py) * i / n
                        total += 1
                        off += P.KindAt(map_id, math.floor(x + 0.5), math.floor(y + 0.5)) == 0
                last = P.Level(map_id, math.floor(pts[-1][0] + 0.5))
                want = goal[0] // WIDE
                turns = []
                for px, _py, _how in pts:
                    n = P.Level(map_id, math.floor(px + 0.5))
                    if not turns or turns[-1] != n:
                        turns.append(n)
                print("%-44s %-3s %5.0f yards, %4.0f s (the prototype's %4.0f); %d points, levels %s" % (
                    name, way, line.yards, found.real, proto["real"], len(pts), " > ".join(str(n) for n in turns)))
                if off:
                    said.append("%s: %d of %d samples of the line are off the ground" % (way, off, total))
                if jumps:
                    said.append("%s: %d walked steps of the line change level" % (way, jumps))
                if last != want:
                    said.append("%s: the line ends on level %d, not %d" % (way, last, want))
        for text in said:
            print("   WRONG: %s: %s" % (name, text))
        failed += bool(said)
    print("trips: %d; wrong: %d" % (len(TRIPS), failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
