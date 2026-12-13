"""Check Routes (Thread)'s levels in the game (Levels.lua) on a stand-in for the game (wowstub.lua).

    python lua_inside.py

INTERIORS-BLUEPRINT.md, milestone 4. The base and Routes are loaded as the game loads them, on the map data as
the game gets it, and a character is walked along the trips of levels_trips.py (an inn's upper floor and cellar,
a mine under a hill, the Undercity, caves), a look a second as the addon looks, on foot and riding:

  * the level it is taken to be on is the level the route is on there (the game gives no height: the addon
    follows it from place to place), and it is never sure of a wrong one for long;
  * a destination inside is routed to on the level the rule gives (the ground's floor where something lies
    over it, not the cellar under it), /thread level moves it to the level above and round again, the choice
    is kept for the spot, and the route's end is on the level asked for;
  * it arrives on the spot's level, and not over or under it;
  * /thread level here, /thread where and the key's function run;
  * a route's words say where it ends ("to an upper level", "to a lower level"), and its pieces on another level
    than yours are drawn fainter (a setting).

What this proves: the addon's own code does that on the stand-in's answers. What it cannot prove: what the game
answers (whether IsIndoors is true in a cave on this client), or how it feels.

Returns 1 (and says what) where any of that is not so.
"""
import math
import os
import sys

from levels_trips import TRIPS, World
from nav import WIDE, cell_of, nearest_passable
from pack import ADDONS, NAMES

try:
    from lupa.lua51 import LuaRuntime
except ImportError:
    from lupa import LuaRuntime

BASE = "PatchwerkForever"
ADDON = "PatchwerkForever_Thread_Routes"
PACES = (("on foot", 7.0), ("riding", 14.0))        # yards between two looks, a second apart
SETTLE = 4                                          # looks after a change of level within which it may still be the old one


def toc_files(folder, name):
    for line in open(os.path.join(folder, name + ".toc"), encoding="utf-8"):
        line = line.strip()
        if line.endswith(".lua"):
            yield os.path.join(folder, line)


def session():
    """The base and Routes on the stand-in, logged in: (lua, the stand-in, Routes' own table)."""
    lua = LuaRuntime(unpack_returned_tuples=True)
    here = os.path.dirname(os.path.abspath(__file__))
    lua.execute(open(os.path.join(here, "wowstub.lua"), encoding="utf-8").read())
    # (more of the game than the shared stand-in has, as lua_shell.py gives it)
    lua.execute("""
        local made = CreateFrame
        function CreateFrame(kind, name, parent, template)
            local frame = made(kind, name, parent, template)
            frame.kind = kind
            function frame:SetShown(on) if on then self:Show() else self:Hide() end end
            function frame:RegisterForClicks(...) self.clicks = { ... } end
            function frame:SetScale(s) assert(s > 0) self.ownScale = s end
            function frame:GetScale() return self.ownScale or 1 end
            return frame
        end
        WorldMapFrame.BorderFrame = CreateFrame('Frame', nil, WorldMapFrame)
        WorldMapFrame.ScrollContainer = CreateFrame('ScrollFrame', nil, WorldMapFrame)
        function geterrorhandler()
            return function(problem) STUB.messages[#STUB.messages + 1] = 'a problem in a listener: ' .. tostring(problem) end
        end
        STUB.modifiers = {}
        Menu = { ModifyMenu = function(tag, fn) STUB.modifiers[tag] = fn end }
        function hooksecurefunc(a, b, c)
            local into, name, fn = _G, a, b
            if type(a) == 'table' then into, name, fn = a, b, c end
            local old = into[name]
            into[name] = function(...)
                local out = { old(...) }
                fn(...)
                return unpack(out)
            end
        end
        function print(...)
            local out = {}
            for i = 1, select('#', ...) do out[#out + 1] = tostring((select(i, ...))) end
            STUB.messages[#STUB.messages + 1] = table.concat(out, ' ')
        end
        tinsert = table.insert
        STUB.indoors = false
        function IsIndoors() return STUB.indoors end
    """)
    loaded = []

    def load_addon(name):
        for map_id, short in NAMES.items():
            if name == ADDON + "_" + short and map_id not in loaded:
                loaded.append(map_id)
                for path in toc_files(os.path.join(ADDONS, name), name):
                    lua.execute(open(path, encoding="ascii").read())
        return True

    lua.globals().C_AddOns.LoadAddOn = load_addon
    meta = {}
    for addon in (BASE, ADDON):
        meta[addon] = {}
        for line in open(os.path.join(ADDONS, addon, addon + ".toc"), encoding="utf-8"):
            if line.startswith("## ") and ":" in line:
                key, value = line[3:].split(":", 1)
                meta[addon][key.strip()] = value.strip()
    lua.globals().C_AddOns.GetAddOnMetadata = lambda name, field: meta.get(name, {}).get(field)
    load = lua.eval("function(code, name, addon, ns) return assert(loadstring(code, name))(addon, ns) end")
    stub = lua.globals().STUB
    tables = {}
    for addon in (BASE, ADDON):
        tables[addon] = lua.table()
        for path in toc_files(os.path.join(ADDONS, addon), addon):
            load(open(path, encoding="utf-8").read(), "@" + addon + "/" + os.path.basename(path), addon, tables[addon])
        stub.Fire("ADDON_LOADED", addon)
    ns = tables[ADDON]
    assert ns.linked, "Routes did not join the base"
    stub.player.x, stub.player.y, stub.player.map, stub.player.side = -9462.0, 62.0, 0, "Alliance"
    stub.Fire("PLAYER_LOGIN")
    stub.Fire("PLAYER_ENTERING_WORLD", True, False)
    return lua, stub, ns


def along(points, pace):
    """The places of a look every `pace` yards along a trail of the game's (world x, y, how, level): (world x, y,
    the level the trail is on there, or None on a link of it: between two levels, or carried)."""
    out, over = [], 0.0
    for (px, py, _, la), (qx, qy, how, lb) in zip(points, points[1:]):
        length = math.hypot(qx - px, qy - py)
        level = la if how == "walk" and la == lb else None
        at = over
        while at <= length:
            t = at / length if length else 0.0
            out.append((px + (qx - px) * t, py + (qy - py) * t, level))
            at += pace
        over = at - length
    last = points[-1]
    out.append((last[0], last[1], last[3]))
    return out


def main(only=None):
    """only: (part of a trip's name, "in" or "out", a pace's name): that one walk alone, each look said."""
    lua, stub, ns = session()
    P, L = ns.Planner, ns.Levels
    route_slash = lua.globals().SlashCmdList.PATCHWERKFOREVER_THREAD
    said = [0]

    def chat():
        new = list(stub.messages.values())[said[0]:]
        said[0] += len(new)
        problems = [t for t in new if "a problem in" in t.lower() or "Route search failed" in t]
        assert not problems, problems
        return [t.replace("|cff7fd4ff", "").replace("|r", "") for t in new]

    def frames(most=20000):
        n = 0
        while n < most:
            stub.Frame()
            n += 1
            if not any(f.shown and f.scripts.OnUpdate and f.parent is None for f in stub.frames.values()):
                break
        return n

    def look(x=None, y=None, map_id=None):          # a second on, the character there, every timer once
        if x is not None:
            stub.player.x, stub.player.y = x, y
        if map_id is not None:
            stub.player.map = map_id
        stub.time += 0.95
        stub.Tick()
        frames()

    def here():
        return L.Here(stub.player.map, stub.player.x, stub.player.y)

    def level_of(w, map_id, x, y, h):              # the level whose floor at a spot is at a height, by the tools
        spot = w.inside(x, y, h)
        return spot and spot[1]

    def trail():
        return [(p[1], p[2], p[3], p[4]) for p in ns.route.points.values()]

    ns.Set("notify", True)
    chat()
    worlds, failed = {}, 0

    def wrong(text):
        nonlocal failed
        failed += 1
        print("   WRONG: " + text)

    # ---- followed along a route, in and out again ---------------------------------------------
    print("followed on a route: a look a second; of the looks: right / wrong; the longest wrong stretch")
    for name, map_id, outside, inside, _where, _most, _lift in TRIPS:
        if only and only[0] not in name:
            continue
        if map_id not in worlds:
            worlds[map_id] = World(map_id)
        w = worlds[map_id]
        want = level_of(w, map_id, *inside)
        if want is None:
            wrong("%s: the prototype has no such spot" % name)
            continue
        for pace_name, pace in PACES:
            for way in ("in", "out"):
                if only and (way, pace_name) != tuple(only[1:]):
                    continue
                # where it starts: outside, or at the spot inside, put on its level by /thread level here
                ns.Stop(False)
                stub.time += 100.0                                  # (nothing to go on: a new start)
                if way == "in":
                    stub.indoors = False
                    look(outside[0], outside[1], map_id)
                    start_level = here()[0]
                    ns.SetDestination(map_id, inside[0], inside[1], False, False, None, lua.table_from({"level": want}))
                else:
                    stub.indoors = True
                    look(inside[0], inside[1], map_id)
                    for _ in range(4):
                        if here()[0] == want:
                            break
                        route_slash("level here")
                    start_level = here()[0]
                    if start_level != want:
                        wrong("%s, out, %s: /thread level here did not reach level %d" % (name, pace_name, want))
                    ns.SetDestination(map_id, outside[0], outside[1], False, False, None)
                frames()
                look()
                if not ns.route:
                    wrong("%s, %s, %s: no route: %s" % (name, way, pace_name, chat()[-2:]))
                    continue
                points = trail()
                if way == "in" and points[-1][3] != want:
                    wrong("%s, in: the route ends on level %s, not %d" % (name, points[-1][3], want))
                if points[0][3] != start_level:
                    wrong("%s, %s: the route starts on level %s, you on %s" % (name, way, points[0][3], start_level))
                looks = along(points, pace)
                right = bad = run = worst = 0
                before, since = None, 0
                for x, y, level in looks:
                    look(x, y)
                    if not ns.dest:
                        break                                       # (arrived)
                    got = here()[0]
                    if only:
                        cx, cy = P.CellOf(map_id, x, y)
                        ways = [n for n in range(P.Levels(map_id)) if P.KindAt(map_id, cx + n * WIDE, cy)]
                        print("   cell (%d, %d): the trail on %s; taken to be on %s%s; ways here on %s%s" % (
                            cx, cy, level, got, "" if here()[1] else " (not sure)", ways,
                            "" if level is None or got == level else "   <-- wrong"))
                    if level is None:
                        since = 0
                        continue
                    if level != before:
                        since, before = 0, level
                    since += 1
                    if got == level:
                        right, run = right + 1, 0
                    else:
                        bad += 1
                        # (a look or two behind at a change of level is a place between the two, not a wrong level)
                        run = run + 1 if since > SETTLE else 0
                        worst = max(worst, run)
                text = chat()
                arrived = not ns.dest and any("You have arrived." in t for t in text)
                again = sum("No route" in t for t in text)
                print("%-44s %-3s %-8s %4d looks: %4d / %3d; %2d; levels %s; %s" % (
                    name, way, pace_name, len(looks), right, bad, worst,
                    " > ".join(str(lv) for i, (_, _, _, lv) in enumerate(points) if i == 0 or lv != points[i - 1][3]),
                    "arrived" if arrived else "NOT ARRIVED"))
                if worst > 0 or not arrived or again:
                    wrong("%s, %s, %s: %s" % (name, way, pace_name,
                                               "not arrived" if not arrived else "followed wrongly for %d looks" % worst))

    if only:
        return 1 if failed else 0

    # ---- a spot's level: the rule, Switch Level, the choice kept, arriving ----------------------
    print("a spot with several floors: Goldshire's inn")
    INN = (-9462.0, 4.0)
    OUT = (-9462.0, 62.0)
    w = worlds[0]
    cx, cy = (int(v) for v in cell_of(*INN))
    def floors_at(x, y):                             # the floors at a cell by the tools, the lowest first: (height, level)
        return sorted((w.at((x + WIDE * n, y)), n) for n in w.levels if w.at((x + WIDE * n, y)) is not None)

    floors = floors_at(cx, cy)
    order = [n for _h, n in floors]
    print("   the floors there by the tools: " + ", ".join("level %d at height %.0f" % (n, h) for h, n in floors))
    if len(order) < 2 or 0 not in order[:-1]:
        wrong("the inn's spot has no floor over the ground in the prototype")
        print("wrong: %d" % failed)
        return 1
    ground = order.index(0)

    def after(i, order=order):                       # the floor Switch Level goes to from floor i, and its words
        if i + 1 < len(order):
            return i + 1, "the level above"
        return 0, "the level below" if len(order) == 2 else "the lowest level"

    def mine():                                      # the floors where the character stands, the lowest first
        x, y = (int(v) for v in cell_of(stub.player.x, stub.player.y))
        return [n for _h, n in floors_at(x, y)]

    def go_to(level=None):                           # a destination at the inn's spot; the route found
        more = lua.table_from({"level": level}) if level is not None else None
        ns.SetDestination(0, INN[0], INN[1], False, False, None, more)
        frames()
        look()
        return ns.route and ns.route.level

    def walk_route():                                # along the trail, a look a second; what was said
        for x, y, _level in along(trail(), 7.0):
            look(x, y)
            if not ns.dest:
                break
        return chat()

    def kept():
        db = lua.globals().PatchwerkForever_Thread_RoutesDB
        of = db and db.levels and db.levels[0]
        return of and of[cy * 8192 + cx]

    ns.Stop(False)
    stub.time += 100.0
    stub.indoors = False
    look(OUT[0], OUT[1], 0)
    chat()
    # the rule: the ground's floor, not the cellar under it nor the floor over it
    if go_to() != 0:
        wrong("the inn's spot is routed to level %s, not the ground's floor" % (ns.route and ns.route.level))
    at = ground
    for n in range(len(order)):                      # Switch Level, all the way round; the choice kept each time
        at, words = after(at)
        if n == 1:
            lua.globals().PatchwerkForever_Thread_Routes_Level()        # (the key)
        else:
            route_slash("level")
        frames(); look()
        text = chat()
        want_kept = order[at] if at != ground else None
        if (not any("Routing to %s." % words in t for t in text) or not ns.route or ns.route.level != order[at]
                or kept() != want_kept):
            wrong("Switch Level, time %d: said %s; the route ends on level %s (level %d wanted); kept %s" % (
                n + 1, text, ns.route and ns.route.level, order[at], kept()))
        if n == 0:                                   # the choice is used the next time the spot is gone to
            ns.Stop(False)
            if go_to() != order[at]:
                wrong("the choice was not used the next time: level %s" % (ns.route and ns.route.level))
            chat()
    # arriving: on the spot's level, not under it
    text = walk_route()
    if ns.dest or not any("You have arrived." in t for t in text) or here() != (0, True):
        wrong("did not arrive on the ground's floor: %s; you on %s" % (text, here()))
    route_slash("where")
    text = chat()
    words = "Levels here: %d. You are on level %d, counted from the lowest." % (len(mine()), mine().index(0) + 1)
    if not any(words in t for t in text):
        wrong("/thread where in the inn said %s, not %r" % (text, words))
    up = order[ground + 1]
    if go_to(up) != up or not ns.dest or ns.route.yards < 10:
        wrong("standing under the spot counted as arriving on the floor above (route %s)" % (ns.route and ns.route.yards))
    else:
        print("   under the spot, the floor above is %d yards away by the stair: %s" % (ns.route.yards, ns.Summary(ns.route)))
        # its words say where it ends; its pieces on the floor above are drawn fainter than those on yours
        if not ns.Summary(ns.route).endswith(", to an upper level"):
            wrong("the route's words do not say it ends on an upper level: %s" % ns.Summary(ns.route))
        points = list(ns.route.points.values())
        under = [(a, b) for a, b in zip(points, points[1:]) if b[3] == "walk" and a[4] == b[4] == 0]
        over = [(a, b) for a, b in zip(points, points[1:]) if b[3] == "walk" and a[4] == b[4] == up]
        if not under or not over:
            wrong("the route to the floor above has no pieces on both floors")
        else:
            same, other = ns.TrailAlpha(0.9, 0, *under[0]), ns.TrailAlpha(0.9, 0, *over[-1])
            ns.Set("trailLevels", False)
            off = ns.TrailAlpha(0.9, 0, *over[-1])
            ns.Set("trailLevels", True)
            if not (same == 0.9 and other < 0.5 and off == 0.9):
                wrong("the trail's strength: %.2f on your level, %.2f on the other, %.2f with the setting off" % (same, other, off))
    text = walk_route()
    if ns.dest or not any("You have arrived." in t for t in text) or here()[0] != up:
        wrong("did not arrive on the upper floor: %s; you on %s" % (text, here()))
    # the level you are on, by hand
    to, words = after(mine().index(up), mine())
    route_slash("level here")
    text = chat()
    if not any("You are now on %s." % words in t for t in text) or here() != (mine()[to], True):
        wrong("/thread level here said %s; you on %s" % (text, here()))
    route_slash("level")
    text = chat()
    if not any("No route to switch." in t for t in text):
        wrong("/thread level with no destination said %s" % text)
    look(OUT[0], OUT[1], 0)
    stub.time += 100.0
    look()
    ns.SetDestination(0, OUT[0] + 30.0, OUT[1], False, False, None)
    frames(); look()
    route_slash("level")
    text = chat()
    if not any("Your destination has one level only." in t for t in text):
        wrong("/thread level at a spot with one level said %s" % text)
    route_slash("level here")
    text = chat()
    if not any("Your location has one level only." in t for t in text):
        wrong("/thread level here at a place with one level said %s" % text)
    ns.Stop(False)
    chat()
    # the cellar is a lower level
    cellar = [t for t in TRIPS if "cellar" in t[0]][0]
    look(OUT[0], OUT[1], 0)
    ns.SetDestination(0, cellar[3][0], cellar[3][1], False, False, None,
                      lua.table_from({"level": level_of(w, 0, *cellar[3])}))
    frames(); look()
    if not ns.route or not ns.Summary(ns.route).endswith(", to a lower level"):
        wrong("the route to the cellar does not say it ends on a lower level: %s" % (ns.route and ns.Summary(ns.route)))
    else:
        print("   to the cellar: %s" % ns.Summary(ns.route))
    ns.Stop(False)
    chat()
    # a flight master is on the level the game's tables put it on
    points = [p for p in lua.globals().PatchwerkForever_Thread_RoutesData[0].points.values() if "Undercity" in p[2]]
    if not points or not points[0][6] or not points[0][10]:
        wrong("the Undercity's flight master has no level in the data: %s" % (points and list(points[0].values())[:7]))
    else:
        point = points[0]
        x, y = P.WorldOf(0, point[3], point[4])
        gx, _gy, _cx, _cy = L.Cell(0, x, y, point[10], 24)
        print("   the Undercity's flight master: level %d in the data; a route to it ends on level %s" % (
            point[10], gx and P.Level(0, gx)))
        if not gx or P.Level(0, gx) != point[10]:
            wrong("a route to the Undercity's flight master does not end on its level")

    # ---- with no route: what the map alone can tell --------------------------------------------
    print("followed with no route (the map alone): of the looks: right / wrong")
    total = [0, 0]
    for name, map_id, outside, inside, _where, _most, _lift in TRIPS:
        w = worlds[map_id]
        a = nearest_passable(w.ground, *cell_of(*outside), reach=6)
        spot = w.inside(*inside)
        if not (a and spot):
            continue
        cell = spot[0]
        ns.Stop(False)
        clock, P.clock = P.clock, None                 # (asked here outside a search: nothing to give way to)
        found = P.Route(map_id, a[0], a[1], cell[0], cell[1], lua.table())
        line = found and P.Line(map_id, a[0], a[1], cell[0], cell[1], found)
        P.clock = clock
        if not line:
            wrong("%s: no route for the walk without one" % name)
            continue
        points = []
        for p in line.points.values():
            x, y = P.WorldOf(map_id, p[1], p[2])
            points.append((x, y, p[3], P.Level(map_id, math.floor(p[1] + 0.5))))
        counts = []
        for way, pts in (("in", points), ("out", [(x, y, points[min(i + 1, len(points) - 1)][2], lv)
                                                  for i, (x, y, _how, lv) in reversed(list(enumerate(points)))])):
            stub.time += 100.0
            stub.indoors = pts[0][3] != 0
            right = bad = 0
            for x, y, level in along(pts, 7.0):
                stub.player.x, stub.player.y, stub.player.map = x, y, map_id
                stub.time += 1.0
                got = here()[0]
                if level is not None:
                    right, bad = right + (got == level), bad + (got != level)
            counts.append("%s %d / %d" % (way, right, bad))
            total[0], total[1] = total[0] + right, total[1] + bad
        print("%-44s %s" % (name, "; ".join(counts)))
    print("with no route: %d of %d looks right (%.0f%%)" % (total[0], sum(total), 100.0 * total[0] / max(1, sum(total))))
    P.Forget()
    print("wrong: %d" % failed)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:4] if len(sys.argv) == 4 else None))
