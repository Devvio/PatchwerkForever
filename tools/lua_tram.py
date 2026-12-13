"""Check the Deeprun Tram's two ends, and Ironforge's inside, on the packed data with the addon's own planner.

    python lua_tram.py

Ironforge's halls lie inside a mountain. Until Routes 1.5.2 the planner's ground there was the mountain over them
(walls.py took Ironforge for no city), so the tram was hung on the city's gate by hand: a route from inside the city
ran over the mountain to the gate, and from there a straight line was drawn across the whole city to the tram's door.
This asks, of the data as the game gets it (Planner.lua, Crossings.lua, Journey.lua, the Eastern Kingdoms' map data):

  * each end of the tram is boarded at its door: the cell walked to is within NEAR yards of it, so what is drawn from
    the one to the other is a few yards, not a line through the city;
  * from the Forlorn Cavern the way to Stormwind takes the tram, walks through Ironforge to it (no further than a
    walk through the city is, and never out by the gate), and every yard of that walk is on ground the data has;
  * the same the other way, from Stormwind's Trade District into Ironforge;
  * places in every part of Ironforge can be walked to from its gate, and its flight master can be walked to; a
    place in a hall the cells cannot enter (NOT_ENTERED below: none now) is routed to the ground outside it.

Returns 1 (and says what) where any of that is not so.
"""
import math
import sys

from lua_journeys import runtime

MAP = 0
NEAR = 40.0                      # yards from a tram's door to where the walk to it ends
# yards: a walk through the city to the tram is no longer (Ironforge is 550 across; Stormwind's Trade District
# is 600 from its tram as the crow flies)
WALK = {"Ironforge": 700.0, "Stormwind": 1100.0}
GATE = (-5017.0, -830.0)         # Ironforge's gate (world x, y), and
GATE_NEAR = 150.0                # how near it a walk from inside the city to the tram may come
# world x, y (read off the game's map of Ironforge)
FORLORN = (-4626.0, -1135.0)
TRADE = (-8830.0, 630.0)         # Stormwind's Trade District
INSIDE = [("The Forlorn Cavern", FORLORN), ("The Mystic Ward", (-4686.0, -921.0)),
          ("the Hall of Explorers", (-4669.0, -1272.0)), ("the Hall of Explorers' library", (-4618.0, -1297.0)),
          ("The Great Forge", (-4820.0, -1153.0)), ("Tinker Town", (-4815.0, -1249.0)),
          ("The Commons", (-4903.0, -937.0)), ("The Military Ward", (-4964.0, -1217.0)),
          # (the large hall at the south end of The Military Ward: its doorway, three yards wide, runs slantwise
          # through the corners of its four-yard cells. Not entered in 1.5.2; walls.py's narrow-way rule opens it
          # since 1.5.3, with heights: see PLAN.md)
          ("The Military Ward's hall", (-5048.0, -1268.0))]
# Not entered: a hall whose doorway the cells do not get through. walls.py makes such a room wall (ROOM), so a
# place in it is routed to the nearest ground outside it, as for any building: asked here, since as ground of its
# own (an island) a place in it would have no route at all. None now (the Military Ward's hall was, in 1.5.2).
NOT_ENTERED = []
OUTSIDE = 60.0                   # yards from such a place to the ground it is routed to


def main():
    lua, ns = runtime()
    P = ns.Planner
    wrong = []

    def cell(x, y, reach=6):
        cx, cy = P.CellOf(MAP, x, y)
        got = P.Nearest(MAP, cx, cy, reach)
        return (got[0], got[1]) if got else None

    def ground(x, y):
        return P.Nearest(MAP, x, y, 0) is not None

    def off_ground(line):
        """The yards of a walk's line that are not on ground: sampled a yard at a time between its walked points."""
        pts = [(p[1], p[2], p[3]) for p in line.points.values()]
        off = total = 0
        for (ax, ay, _), (bx, by, how) in zip(pts, pts[1:]):
            if how != "walk":
                continue
            n = max(1, int(math.hypot(bx - ax, by - ay) * 4))
            for i in range(n + 1):
                x, y = ax + (bx - ax) * i / n, ay + (by - ay) * i / n
                total += 1
                off += not ground(math.floor(x + 0.5), math.floor(y + 0.5))
        return off, total

    def nearest_to(line, spot):
        return min(math.hypot(wx - spot[0], wy - spot[1])
                   for wx, wy in (P.WorldOf(MAP, p[1], p[2]) for p in line.points.values()))

    # the tram, and where each end is boarded
    tram = [c for c in ns.Crossings.values() if c.kind == "tram"]
    if len(tram) != 1:
        print("no tram in Crossings.lua")
        return 1
    tram = tram[0]
    door = {}
    for stop in tram.stops.values():
        wx, wy = P.WorldOf(MAP, stop[5], stop[6])
        far = math.hypot(wx - stop[3], wy - stop[4])
        door[stop[2]] = (stop[3], stop[4])
        ok = far <= NEAR and ground(stop[5], stop[6])
        print("  the tram at %s: boarded %.0f yd from its door, %.0f s allowed%s" % (
            stop[2], far, stop[7], "" if ok else "   WRONG: more than %.0f yd, or not on ground" % NEAR))
        if not ok:
            wrong.append("the tram at %s is boarded %.0f yd from its door" % (stop[2], far))

    # on foot and by the tram (no flights: with them a flight from the Great Forge may be the quicker way)
    opts = lua.table_from({"rides": ns.Crossings, "side": "A", "walk": lua.eval("function() return {} end")})

    def journey(a, b):
        ca, cb = cell(*a), cell(*b)
        if not ca or not cb:
            return None
        return P.Journey(lua.table_from({"map": MAP, "x": ca[0], "y": ca[1]}),
                         lua.table_from({"map": MAP, "x": cb[0], "y": cb[1]}), opts)

    for what, a, b, first in (("The Forlorn Cavern to Stormwind's Trade District", FORLORN, TRADE, True),
                              ("Stormwind's Trade District to The Forlorn Cavern", TRADE, FORLORN, False)):
        got = journey(a, b)
        legs = list(got.legs.values()) if got else []
        if len(legs) != 3 or legs[1].kind != "ride" or legs[1].crossing.kind != "tram":
            said = ", ".join(leg.kind for leg in legs) or "no way"
            print("  %s: %s   WRONG: not a walk, the tram, a walk" % (what, said))
            wrong.append("%s does not take the tram (%s)" % (what, said))
            continue
        # the walk at each end: in Ironforge (first or last), and in Stormwind
        for leg, here, begins in ((legs[0], "Ironforge" if first else "Stormwind", False),
                                  (legs[2], "Stormwind" if first else "Ironforge", True)):
            line = P.Line(leg.map, leg.sx, leg.sy, leg.gx, leg.gy, leg.found)
            end = (leg.sx, leg.sy) if begins else (leg.gx, leg.gy)
            wx, wy = P.WorldOf(MAP, end[0], end[1])
            far = math.hypot(wx - door[here][0], wy - door[here][1])
            off, total = off_ground(line)
            bad = []
            if far > NEAR:
                bad.append("the walk %s %.0f yd from the tram's door" % ("begins" if begins else "ends", far))
            if line.yards > WALK[here]:
                bad.append("the walk is %.0f yd" % line.yards)
            if off:
                bad.append("%d of its %d yards are not on ground" % (off, total))
            gate = ""
            if here == "Ironforge":
                near = nearest_to(line, GATE)
                gate = ", nearest the city's gate %.0f yd" % near
                if near < GATE_NEAR:
                    bad.append("it goes by the city's gate (%.0f yd from it)" % near)
            print("  %s, in %s: %.0f yd on foot, %d points, %.0f yd from the door%s%s" % (
                what, here, line.yards, len(line.points), far, gate, ("   WRONG: " + "; ".join(bad)) if bad else ""))
            wrong += ["%s, in %s: %s" % (what, here, b) for b in bad]

    # every part of the city from its gate, on foot
    gate = cell(*GATE)
    for name, spot in INSIDE:
        at = cell(*spot)
        found = at and gate and P.Route(MAP, gate[0], gate[1], at[0], at[1], lua.table())
        if not found:
            print("  the gate to %s: %s   WRONG" % (name, "no way" if at else "no ground there"))
            wrong.append("no way from Ironforge's gate to %s" % name)
            continue
        line = P.Line(MAP, gate[0], gate[1], at[0], at[1], found)
        wx, wy = P.WorldOf(MAP, at[0], at[1])
        snap = math.hypot(wx - spot[0], wy - spot[1])
        off, total = off_ground(line)
        straight = math.hypot(spot[0] - GATE[0], spot[1] - GATE[1])
        bad = []
        if off:
            bad.append("%d of its %d yards are not on ground" % (off, total))
        if line.yards < straight * 1.02:
            bad.append("as straight as a line through the walls (%.0f yd, %.0f straight)" % (line.yards, straight))
        print("  the gate to %s: %.0f yd on foot (%.0f straight), ground %.0f yd from the spot%s" % (
            name, line.yards, straight, snap, ("   WRONG: " + "; ".join(bad)) if bad else ""))
        wrong += ["the gate to %s: %s" % (name, b) for b in bad]

    for name, spot in NOT_ENTERED:
        here = cell(*spot, reach=0)
        at = cell(*spot, reach=24)                       # (as Route.lua looks for ground near a destination)
        found = at and gate and P.Route(MAP, gate[0], gate[1], at[0], at[1], lua.table())
        if here and found:
            print("  the gate to %s: walked into now: move it to INSIDE" % name)
            continue
        far = at and math.hypot(*(v - w for v, w in zip(P.WorldOf(MAP, at[0], at[1]), spot)))
        if not found or far > OUTSIDE:
            said = "no route" if not found else "routed to ground %.0f yd from it" % far
            print("  the gate to %s: %s   WRONG" % (name, said))
            wrong.append("a place in %s: %s" % (name, said))
        else:
            print("  the gate to %s: not entered (its doorway is narrower than the cells); routed to the ground outside "
                  "it, %.0f yd from the spot" % (name, far))

    # the flight master in the Great Forge
    points = lua.eval("PatchwerkForever_Thread_RoutesData[0].points")
    ours = [p for p in points.values() if str(p[2]).startswith("Ironforge")]
    walked = bool(ours) and bool(ours[0][6])
    print("  Ironforge's flight master: %s" % ("walked to" if walked else "flown through only   WRONG"))
    if not walked:
        wrong.append("Ironforge's flight master cannot be walked to")

    print("wrong: %d%s" % (len(wrong), "".join("\n  " + w for w in wrong)))
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())
