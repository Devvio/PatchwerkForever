"""Boats, zeppelins and the tram, from the game's own tables.

    python crossings.py         writes world/crossings.bin and prints what it found
    python crossings.py hand    only the ways told by hand (BY_HAND: the Deeprun Tram) are made again in
                                world/crossings.bin, the boats and zeppelins left as they are; then:
                                python pack.py crossings
    python crossings.py names   names the stops of world/crossings.bin again (from world/flights.bin and
                                NAMES below), without reading the game; then: python pack.py crossings

A boat or a zeppelin follows a line kept in TaxiPathNode like a flight's, round and round. The points
where it stops are flagged (2) and say how long it waits. A line can change map on the way: that is the
crossing to another continent.

What the tables do not say, and is guessed here:
  how fast it goes       SPEED yards a second
  when it comes          taken as half its round trip, the wait on average
  which side may use it  the side of the flight point nearest each stop
  what a stop is called  the town of the flight point nearest it ("Ratchet"), "near" a town a little
                         further off ("near Gadgetzan"), or else the continent ("Zephras Isle"); a name
                         seen in the game goes in NAMES and comes first
  where you board        the nearest walkable ground to the stop (a dock and a tower are buildings, which
                         the planner does not walk on), with the walk along the dock or the climb up the
                         tower allowed for
  whether it runs        the tables hold lines the game no longer uses; the ones left out are in LEFT_OUT

A way through a map of its own (the Deeprun Tram, under the ground between Stormwind and Ironforge) is in
no line of that table: you walk in at a door, and the door is one of the game's area triggers. Which
trigger leads where is the server's to know, so those are told by hand in BY_HAND; where each trigger
is comes from the game's table. (The map table agrees for one end: the tram map's own "way back in" is
at its Stormwind door.) Guessed for them: how long the ride and the wait are, and the walk from the door
to where the car stops. Each is boarded from the ground nearest its door: both doors stand in a city whose
floors are the planner's ground (walls.py; Ironforge's since 2026-12-12, until when its tram was hung on
the city's gate and a straight line drawn from there to the door, right through the city).

world/crossings.bin (a pickle): [{"id", "kind", "sides", "wait",
    "stops": [{"map", "x", "y", "z", "name", "cell", "board"}],
    "rides": {(from stop, to stop): {"seconds", "line": [(map, x, y), ...]}}}]
"""
import math
import os
import pickle
import struct
import sys

from nav import BLOCK, CELL, CLIMB_RUN, SPEED as RUN, WIDE, Coarse, Ground, _spread, cell_of
from world import WALK

POINTS = 1000437                 # TaxiPathNode
TRIGGERS = 1354401               # AreaTrigger
SPEED = 30.0                     # yards a second, a guess
LOADING = 15.0                   # seconds for the loading screen between continents
REACH = 60                       # cells searched for ground to board from: 250 yards
TOWER = 12.0                     # a stop this far above the ground is up a tower
FLOOR_OFF, FLOOR_REACH = 8.0, 15 # yards, cells: a walked floor this near a stop's height and place is the stop's own
NEAR, NAMED = 1500.0, 700.0      # yards to a flight point for its side to count, and for its name
BESIDE = 300.0                   # flight points this much further than the nearest count with it (one a side)
JUMP = 1000.0                    # yards between two points of a line that it does not sail: it is moved
# lines left out: 295 is the old Menethil to Auberdine line (11167 runs there now, by way of Southshore),
# 436 is Naxxramas, 312 and 314 the flights into Alterac Valley
LEFT_OUT = {295, 436, 312, 314}
MAPS = (0, 1, 2991)
MAP_NAMES = {0: "Eastern Kingdoms", 1: "Kalimdor", 2991: "Zephras Isle"}
# stops named by hand, once their real names have been seen in the game: {(line id, stop index): "name"}
NAMES = {}
# Ways the taxi table does not hold, each through a map of its own (its id here is that map's number).
#   trigger   the game's area trigger that is the way in at that end
#   ground    (optional) where on the planner's ground the walk to it begins; else the nearest there is
#             (none has one now: Ironforge's was the city's gate while the planner's ground there was the
#             mountain over the city. A door further than DOOR from its ground is said in the report)
#   wait, seconds   guesses: a car comes about once a minute, the ride takes about a minute, and there is
#             a loading screen at each end
BY_HAND = [
    {"id": 369, "kind": "tram", "sides": {"alliance"}, "wait": 30.0, "seconds": 60.0 + 2 * LOADING,
     "stops": [{"map": 0, "name": "Stormwind", "trigger": 2173},
               {"map": 0, "name": "Ironforge", "trigger": 2175}]},
]
HAND_REACH = 120                 # cells searched for the planner's ground from a door inside a city: 500 yards
DOOR = 40.0                      # yards: a door further than this from where it is boarded is drawn as a long straight
                                 # line through whatever lies between (said in the report: look at it)
STREETS = 1.3                    # a walk through a city is this much longer than straight there
PLATFORM = 10.0                  # seconds from the door to where the car stops
PIECE = 400.0                    # a straight way is given a point this often, so no stretch of it reads as a jump


def _f(v):
    return struct.unpack("<f", struct.pack("<I", v & 0xffffffff))[0]


def lines(store):
    """Every line that stops at least twice: {id: [(map, x, y, z, stops here, seconds it waits)]}."""
    from db2 import Table
    points = {}
    for _rid, f in Table(store.read_fdid(POINTS)).rows():
        x, y, z = (_f(v) for v in f[0])
        points.setdefault(f[2], []).append((f[3], f[4], x, y, z, bool(f[5] & 2), f[6]))
    out = {}
    for pid, line in points.items():
        line.sort()
        if pid not in LEFT_OUT and sum(1 for p in line if p[5]) >= 2:
            out[pid] = [p[1:] for p in line]
    return out


def nearest_walk(ground, gx, gy, part, reach=REACH):
    """The walkable cell to board from: on the largest joined-up part of the map there is within reach (so
    not a beach under a cliff when the town above is in reach), and the nearest such."""
    gx, gy = int(gx), int(gy)
    best = None
    for dx in range(-reach, reach + 1):
        for dy in range(-reach, reach + 1):
            d = dx * dx + dy * dy
            if d <= reach * reach and ground.kind(gx + dx, gy + dy) == WALK:
                rank = part(gx + dx, gy + dy)
                if rank is not None and (best is None or (rank, d) < best[:2]):
                    best = (rank, d, gx + dx, gy + dy)
    return best and (best[2], best[3])


def nearest_floor(ground, gx, gy, z, part, reach=None):
    """With levels (levels.py): the walkable cell, on whatever level, of the map's main part, whose ground is at a
    stop's height (within FLOOR_OFF yards), the nearest such within FLOOR_REACH cells; or None. A zeppelin's tower
    whose top is walked on a higher level is boarded from its top, and the tram's door in Stormwind from the
    passage it stands in, not from the floor 26 yards over it."""
    gx, gy = int(gx), int(gy)
    reach = reach or FLOOR_REACH
    best = None
    for level in sorted({tx // 64 for tx, _ty in ground.tiles}):
        for dx in range(-reach, reach + 1):
            for dy in range(-reach, reach + 1):
                d = dx * dx + dy * dy
                at = (gx + dx + level * WIDE, gy + dy)
                if d > reach * reach or ground.kind(*at) != WALK or part(*at) != 0:
                    continue
                heights = ground.heights.get((at[0] >> 7, at[1] >> 7))
                if heights and abs(z - heights[(at[1] & 127) * 128 + (at[0] & 127)] / 10.0) <= FLOOR_OFF:
                    if best is None or d < best[0]:
                        best = (d, at)
    return best and best[1]


def parts(ground, coarse):
    """For a cell: which joined-up part of the map it can be walked to from (0 the largest), or None."""
    island, _sizes = coarse.islands()
    blocks = {}

    def part(x, y):
        block = (x // BLOCK, y // BLOCK)
        ranks = blocks.get(block)
        if ranks is None:
            ranks = blocks[block] = [None] * (BLOCK * BLOCK)
            rows = ground.block(*block)
            if rows is not None:
                for g in coarse.of_block.get(block, ()):
                    rank = island.get(g)
                    spread, _ = _spread(rows, coarse.nodes[g][2], coarse.nodes[g][3])
                    for i, d in enumerate(spread):
                        if d < float("inf") and (ranks[i] is None or rank < ranks[i]):
                            ranks[i] = rank
        return ranks[(y % BLOCK) * BLOCK + x % BLOCK]
    return part


def stop_name(pid, index, s, flights):
    """What a stop is called in the route summary (see the top of this file)."""
    if (pid, index) in NAMES:
        return NAMES[(pid, index)]
    near = sorted((math.hypot(n["x"] - s["x"], n["y"] - s["y"]), n["name"])
                  for n in flights["nodes"].values() if n["map"] == s["map"])
    if near and near[0][0] <= NAMED:
        return near[0][1].split(",")[0]
    if near and near[0][0] <= NEAR:
        return "near " + near[0][1].split(",")[0]
    return MAP_NAMES.get(s["map"], "a landing")


def build(all_lines, grounds, coarses, flights):
    out, notes = [], []
    part = {m: parts(grounds[m], coarses[m]) for m in grounds}
    for pid, line in sorted(all_lines.items()):
        at = [i for i, p in enumerate(line) if p[4]]
        # a line that begins and ends at the same stop names it twice
        stops, seen = [], {}
        for i in at:
            m, x, y, z = line[i][:4]
            key = (m, round(x / 20), round(y / 20))
            if key not in seen:
                seen[key] = len(stops)
                stops.append({"map": m, "x": x, "y": y, "z": z, "at": [i], "delay": line[i][5]})
            else:
                stops[seen[key]]["at"].append(i)
        if len(stops) < 2:
            continue
        sides, usable = None, True
        for index, s in enumerate(stops):
            ground = grounds.get(s["map"])
            if not ground:
                usable = False
                notes.append("line %d left out: a stop is on map %d, which the planner does not have" % (pid, s["map"]))
                break
            gx, gy = cell_of(s["x"], s["y"])
            cell = nearest_walk(ground, gx, gy, part[s["map"]])
            if not cell:
                usable = False
                notes.append("line %d left out: no ground within %d yards of its stop at (%.0f, %.0f) on map %d" % (
                    pid, REACH * CELL, s["x"], s["y"], s["map"]))
                break
            heights = ground.heights[(cell[0] >> 7, cell[1] >> 7)]
            up = s["z"] - heights[(cell[1] & 127) * 128 + (cell[0] & 127)] / 10.0
            if abs(up) > TOWER:                      # (a tower, or a floor over the stop: is its own floor walked?)
                floor = nearest_floor(ground, gx, gy, s["z"], part[s["map"]])
                if floor:
                    cell = floor
                    heights = ground.heights[(cell[0] >> 7, cell[1] >> 7)]
                    up = s["z"] - heights[(cell[1] & 127) * 128 + (cell[0] & 127)] / 10.0
            walk = math.hypot(cell[0] % WIDE - gx, cell[1] - gy) * CELL
            s["cell"] = cell
            s["board"] = walk / RUN + (up * CLIMB_RUN / RUN if up > TOWER else 0.0)
            s["up"], s["walk"] = up, walk
            near = sorted((math.hypot(n["x"] - s["x"], n["y"] - s["y"]), n["name"], n["sides"])
                          for n in flights["nodes"].values() if n["map"] == s["map"])
            if near and near[0][0] <= NEAR:
                here = set()
                for d, _name, theirs in near:
                    if d <= near[0][0] + BESIDE:
                        here |= theirs
                sides = here if sides is None else sides & here
            s["name"] = stop_name(pid, index, s, flights)
        if not usable:
            continue
        if sides is None:
            sides = {"alliance", "horde"}
        if not sides:
            notes.append("line %d left out: its stops are on different sides' land" % pid)
            continue
        # the round trip: yards between points on the same map, and the waits
        n = len(line)

        def hop(i):
            a, b = line[i], line[(i + 1) % n]
            far = math.dist(a[1:4], b[1:4])
            return far / SPEED if a[0] == b[0] and far <= JUMP else LOADING

        period = sum(hop(i) for i in range(n)) + sum(s["delay"] for s in stops)
        rides = {}
        for a, sa in enumerate(stops):
            for b, sb in enumerate(stops):
                if a == b:
                    continue
                best = None
                for i in sa["at"]:
                    # along the line from this stop until the other comes up
                    seconds, k, pts = 0.0, i, [line[i][:3]]
                    while True:
                        seconds += hop(k)
                        k = (k + 1) % n
                        pts.append(line[k][:3])
                        if k in sb["at"]:
                            break
                        if line[k][4]:
                            seconds += line[k][5]          # a stop on the way: it waits there
                        if k == i:
                            seconds = None
                            break
                    if seconds is not None and (best is None or seconds < best[0]):
                        best = (seconds, pts)
                if best:
                    rides[(a, b)] = {"seconds": best[0], "line": best[1]}
        out.append({"id": pid, "kind": "zeppelin" if max(s["z"] for s in stops) > 20 else "boat",
                    "sides": sides, "wait": period / 2.0, "period": period,
                    "stops": [{k: s[k] for k in ("map", "x", "y", "z", "name", "cell", "board", "up", "walk")} for s in stops],
                    "rides": rides})
    return out, notes


def triggers(store):
    """{id: (map, x, y, z)} of the game's area triggers."""
    from db2 import Table
    out = {}
    for rid, f in Table(store.read_fdid(TRIGGERS)).rows():
        x, y, z = (_f(v) for v in f[0])
        out[rid] = (f[2], x, y, z)
    return out


def by_hand(where, grounds, coarses):
    """The ways of BY_HAND, as build() gives a line: (found, notes)."""
    out, notes = [], []
    part = {m: parts(grounds[m], coarses[m]) for m in grounds}
    for way in BY_HAND:
        stops = []
        for spec in way["stops"]:
            m, x, y, z = where[spec["trigger"]]
            assert m == spec["map"], "trigger %d is on map %d, not %d" % (spec["trigger"], m, spec["map"])
            ground = grounds.get(m)
            if not ground:
                notes.append("%s %d left out: map %d is not one the planner has" % (way["kind"], way["id"], m))
                break
            gx, gy = cell_of(x, y)
            if "ground" in spec:
                cell = nearest_walk(ground, *cell_of(*spec["ground"]), part[m], 3)
            else:
                cell = nearest_walk(ground, gx, gy, part[m], HAND_REACH)
            if not cell or part[m](*cell) != 0:
                notes.append("%s %d left out: no ground of the map's main part near its door at %s" % (
                    way["kind"], way["id"], spec["name"]))
                break
            heights = ground.heights[(cell[0] >> 7, cell[1] >> 7)]
            if abs(z - heights[(cell[1] & 127) * 128 + (cell[0] & 127)] / 10.0) > TOWER:
                floor = nearest_floor(ground, gx, gy, z, part[m])        # (the door's own floor, on its level)
                if floor:
                    cell = floor
                    heights = ground.heights[(cell[0] >> 7, cell[1] >> 7)]
            walk = math.hypot(cell[0] % WIDE - gx, cell[1] - gy) * CELL * STREETS
            if walk > DOOR * STREETS:
                notes.append("%s %d: its door at %s is %.0f yards from where it is boarded: A STRAIGHT LINE IS DRAWN "
                             "BETWEEN THEM" % (way["kind"], way["id"], spec["name"], walk / STREETS))
            stops.append({"map": m, "x": x, "y": y, "z": z, "name": spec["name"], "cell": cell,
                          "board": walk / RUN + PLATFORM, "walk": walk,
                          "up": z - heights[(cell[1] & 127) * 128 + (cell[0] & 127)] / 10.0})
        if len(stops) < len(way["stops"]):
            continue
        rides = {}
        for a, sa in enumerate(stops):
            for b, sb in enumerate(stops):
                if a != b and sa["map"] == sb["map"]:
                    n = max(1, math.ceil(math.hypot(sb["x"] - sa["x"], sb["y"] - sa["y"]) / PIECE))
                    rides[(a, b)] = {"seconds": way["seconds"], "line": [
                        (sa["map"], sa["x"] + (sb["x"] - sa["x"]) * i / n, sa["y"] + (sb["y"] - sa["y"]) * i / n)
                        for i in range(n + 1)]}
        out.append({"id": way["id"], "kind": way["kind"], "sides": set(way["sides"]), "wait": way["wait"],
                    "period": 2 * way["wait"], "hand": True, "stops": stops, "rides": rides})
    return out, notes


def report(found, notes):
    for t in found:
        print("line %5d  %-8s %-15s round trip %3.0f s (wait %3.0f s)" % (
            t["id"], t["kind"], "+".join(sorted(t["sides"])), t["period"], t["wait"]))
        for i, s in enumerate(t["stops"]):
            print("      stop %d: map %4d (%6.0f, %6.0f, %4.0f) %-28s board from %3.0f yd off, %3.0f yd %s: %3.0f s" % (
                i, s["map"], s["x"], s["y"], s["z"], s["name"], s["walk"], abs(s["up"]), "up" if s["up"] > 0 else "down", s["board"]))
        for (a, b), ride in sorted(t["rides"].items()):
            print("      ride %d to %d: %3.0f s, %d points" % (a, b, ride["seconds"], len(ride["line"])))
    for note in notes:
        print(note)


def load(path="world/crossings.bin"):
    with open(path, "rb") as f:
        return pickle.load(f)


def rename():
    """The stops of world/crossings.bin named again, as build() names them, without the game's files."""
    import flights as flight_data
    found, flights = load(), flight_data.load()
    for t in found:
        if t.get("hand"):
            continue                                        # (named where they are told)
        for index, s in enumerate(t["stops"]):
            was, s["name"] = s["name"], stop_name(t["id"], index, s, flights)
            print("line %5d stop %d: %-28s%s" % (t["id"], index, s["name"], "" if was == s["name"] else "  (was %s)" % was))
    with open("world/crossings.bin", "wb") as f:
        pickle.dump(found, f, protocol=4)


def main():
    if sys.argv[1:] == ["names"]:
        return rename()
    from casc import Storage
    import flights as flight_data
    store = Storage(r"G:/Games/World of Warcraft", "wowf")
    grounds = {m: Ground("world/map_%d.bin" % m) for m in MAPS if os.path.exists("world/map_%d.bin" % m)}
    coarses = {m: Coarse.open("world/nav_%d_linked.bin" % m) for m in grounds}
    hand, hand_notes = by_hand(triggers(store), grounds, coarses)
    if sys.argv[1:] == ["hand"]:
        found, notes = [t for t in load() if not t.get("hand")], []
    else:
        all_lines = lines(store)
        clash = [t["id"] for t in hand if t["id"] in all_lines]
        assert not clash, "a way told by hand has the number of a line of the table: %s" % clash
        found, notes = build(all_lines, grounds, coarses, flight_data.load())
    found, notes = found + hand, notes + hand_notes
    with open("world/crossings.bin", "wb") as f:
        pickle.dump(found, f, protocol=4)
    report(hand if sys.argv[1:] == ["hand"] else found, notes)


if __name__ == "__main__":
    main()
