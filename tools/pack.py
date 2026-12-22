"""Pack the maps for the game: the data addons of Patchwerk Forever: Routes (Thread).

    python pack.py              packs maps 0, 1 and 2991, and the boats, zeppelins and the tram
    python pack.py crossings    only the boats, zeppelins and the tram (Crossings.lua, in the addon's own folder)

For each map, a folder beside the addon (loaded only when the character is on that map):

    PatchwerkForever_Thread_Routes_<Name>/Cells<n>.lua    what each ground cell is, a tile a string
    PatchwerkForever_Thread_Routes_<Name>/Graph<n>.lua    each block's gates and the walks between them, a block a string
    PatchwerkForever_Thread_Routes_<Name>/Roads<n>.lua    the roads: where they are (and Roadgraph<n>.lua: what each block's walks cost with them)
    PatchwerkForever_Thread_Routes_<Name>/Extra.lua       the links (tunnels, bridges, lifts) and the flight paths

Everything large is text of 64 different characters ('>' to '}', a number 0 to 63 each), inside Lua
long brackets [=[ ... ]=], which the game reads fast and keeps as it is until a search needs it.

A tile's cells: runs of one kind (0 no way, 1 walk, 2 wade, 3 swim), row after row.
    one character  kind + 4 * length            for a run of 1 to 15
    three          kind, then length - 1 in two characters (low six bits first)   for a run up to 4096

A block's graph:
    1 character    how many gates
    2 a gate       row + 32 * column + 1024 * kind (low six bits first)
    2 characters   how many walks
    4 a walk       gate, gate, seconds * 20 in two characters

A gate on a block's edge joins the gate on the cell across the edge; that is not stored.

The roads (roads.py; with the search option `roads` a cell off them costs M.road.off times as much):
    M.roads[tile]      a tile's road marks: runs off the road and on it by turns, starting off it; a run is one
                       character (0 to 62), or the character for 63 and then the length in two
    M.roadgraph[block] for each of the block's walks, in the same order: its cost with roads (three characters)
                       and the seconds the way it then takes really takes (two). A block with no road has none:
                       its walks cost `off` times as much and take their plain seconds.
    a flight point's ninth field: { gate, cost with roads, seconds, ... } for the walks to its block's gates
A link (a tunnel, a bridge, a lift) is kept with the links even when both its ends are in one block.

Levels (levels.py; INTERIORS-BLUEPRINT.md): the floors over and under the ground are tiles of their own, 64 tiles
east of the level under them (a tile's number is y * 256 + x, x from 0 to 255; a block's y * 1024 + x), and the
joins between levels are links like any other. M.row, M.gates, M.trow, M.wide and M.levels tell the planner the
numbering; data packed before levels has none of them, and the planner then reads it as it was (256, 32, 64).
    M.spots[tile]      Spots<n>.lua: a ground tile's cells that have more than one level, each with its levels
                       from the lowest floor to the highest and which of them is the lowest walked one
                       (pack_spots): for telling which level a spot on the map is on, which the character is
                       likely on, and which level is over or under which
A flight point's cell is the ground's, with the level it stands on as a tenth field where that is not the ground.
"""
import math
import os
import sys

import flights as flight_data
from nav import (Ground, Coarse, BLOCK, STEP, _F, _spread, _spread_roads, flight_spot, cell_of,
                 BOARD, LAND, AIR_SPEED, SPEED, FACTOR, OFF_ROAD, WIDE)
from terrain import CELL, TILE
from world import NONE, WALK, STEEP, WADE, SWIM

# the repository's addons/ folder; the game's Interface/AddOns holds junctions to the folders in it
ADDONS = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "addons"))
NAMES = {0: "EasternKingdoms", 1: "Kalimdor", 2991: "ZephrasIsle"}
TITLES = {0: "Eastern Kingdoms", 1: "Kalimdor", 2991: "Zephras Isle"}
KIND = {NONE: 0, STEEP: 0, WALK: 1, WADE: 2, SWIM: 3}
TICK = 0.05                      # seconds a unit of a walk's cost
FILE_BYTES = 1500000             # about this much a file
# How things are numbered (the addon's planner reads these from the data: M.row, M.gates, M.trow, M.wide):
ROW = 1024                       # a block's number is y * ROW + x (a level is 256 blocks across, and there are four)
GATES = 64                       # a gate's is block * GATES + its place in the block (so 63 gates a block at most)
TROW = 256                       # a tile's is y * TROW + x


def c1(v):
    return chr(62 + v)


def c2(v):
    return chr(62 + (v & 63)) + chr(62 + (v >> 6))


def c3(v):
    return chr(62 + (v & 63)) + chr(62 + ((v >> 6) & 63)) + chr(62 + (v >> 12))


def pack_roads(marks):
    """A tile's road marks (16384 bytes, 1 a road) as runs off and on by turns, starting off the road."""
    out, i, on, n = [], 0, 0, len(marks)
    while i < n:
        j = i
        while j < n and (marks[j] != 0) == on:
            j += 1
        length = j - i
        while length > 4095:                   # (longer than two characters hold: split by an empty run)
            out.append(c1(63) + c2(4095) + c1(0))
            length -= 4095
        out.append(c1(length) if length < 63 else c1(63) + c2(length))
        i, on = j, 1 - on
    return "".join(out)


def pack_spots(ground, tx, ty, levels):
    """A ground tile's spots with more than one level (levels.py), or None where it has none. For each such cell
    a number: its levels from the lowest floor to the highest, as digits to the base 5 (level + 1, the lowest
    first), plus 625 times how many of them lie under the lowest that is walked (water under a deck does not
    count as a floor to be on). Runs, row after row: the cells skipped before the run (two characters; 4095
    with an empty run where more), its length (one, up to 63) and its cells' number (two)."""
    tiles = [(n, ground.tiles.get((tx + 64 * n, ty)), ground.heights.get((tx + 64 * n, ty))) for n in range(levels)]
    tiles = [t for t in tiles if t[1] is not None and t[2] is not None]
    if len(tiles) < 2:
        return None
    codes = [0] * 16384                        # (0: one level or none)
    for i in range(16384):
        here = sorted((heights[i], n, KIND[cells[i]]) for n, cells, heights in tiles if KIND[cells[i]])
        if len(here) > 1:
            walked = [k for k, h in enumerate(here) if h[2] == 1]
            codes[i] = sum((h[1] + 1) * 5 ** k for k, h in enumerate(here)) + 625 * (walked[0] if walked else 0)
    if not any(codes):
        return None
    out, i, gap = [], 0, 0
    while i < 16384:
        if not codes[i]:
            gap += 1
            i += 1
            continue
        j = i
        while j < 16384 and codes[j] == codes[i] and j - i < 63:
            j += 1
        while gap > 4095:
            out.append(c2(4095) + c1(0) + c2(0))
            gap -= 4095
        out.append(c2(gap) + c1(j - i) + c2(codes[i]))
        i, gap = j, 0
    return "".join(out)


def pack_cells(cells):
    """A tile's 16384 cells as runs."""
    kinds = bytes(KIND[k] for k in cells)
    out, i, n = [], 0, len(kinds)
    while i < n:
        k = kinds[i]
        j = i + 1
        while j < n and kinds[j] == k and j - i < 4096:
            j += 1
        length = j - i
        out.append(c1(k + 4 * length) if length <= 15 else c1(k) + c2(length - 1))
        i = j
    return "".join(out)


def pack_map(map_id, flights):
    ground = Ground("world/map_%d.bin" % map_id)
    coarse = Coarse.open("world/nav_%d_linked.bin" % map_id)
    roads = bool(ground.roads)
    if roads and not coarse.road:
        raise SystemExit("map %d has roads but its graph has no road costs: run walls.py %d graph" % (map_id, map_id))
    nodes, edges = coarse.nodes, coarse.edges
    place = {}                                         # node -> (block key, index in its block)
    graph, roadgraph, far, odd = {}, {}, [], 0
    for (bx, by), ids in coarse.of_block.items():
        for n, i in enumerate(ids):
            place[i] = (by * ROW + bx, n)
    for (bx, by), ids in coarse.of_block.items():
        assert len(ids) < GATES, "block (%d, %d) has %d gates" % (bx, by, len(ids))
        text = [c1(len(ids))]
        for i in ids:
            _, _, r, c = nodes[i]
            text.append(c2(r + 32 * c + 1024 * KIND[ground.kind(bx * BLOCK + c, by * BLOCK + r)]))
        walks, rwalks = [], []
        with_roads = roads and ground.road_block(bx, by) is not None
        for n, i in enumerate(ids):
            for j, cost in edges[i].items():
                ob = nodes[j][:2]
                back = edges[j].get(i)
                if back is None or abs(back - cost) > 0.01:
                    # one way only (a drop): kept with the links, wherever its ends are
                    far.append((place[i][0], place[i][1], place[j][0], place[j][1], cost, 1))
                    continue
                if (i, j) in coarse.linked:
                    # a link (a tunnel, a bridge, a lift), even within one block: it costs the same with roads
                    if i < j:
                        far.append((place[i][0], place[i][1], place[j][0], place[j][1], cost, 0))
                    continue
                if ob == (bx, by):
                    if i < j:
                        walks.append(c1(n) + c1(place[j][1]) + c2(min(4095, int(round(cost / TICK)))))
                        if with_roads:
                            rcost, real = coarse.road_cost(ground, i, j)
                            rwalks.append(c3(min(262143, int(round(rcost / TICK)))) + c2(min(4095, int(round(real / TICK)))))
                    continue
                # the gate on the cell across the block's edge: found again in the game, not stored
                ax, ay = bx * BLOCK + nodes[i][3], by * BLOCK + nodes[i][2]
                ox, oy = ob[0] * BLOCK + nodes[j][3], ob[1] * BLOCK + nodes[j][2]
                across = abs(ax - ox) + abs(ay - oy) == 1
                plain = STEP * (_F[ground.kind(ax, ay)] + _F[ground.kind(ox, oy)]) / 2.0
                if across and abs(cost - plain) < 0.01:
                    continue
                if across:
                    odd += 1
                if i < j:
                    far.append((place[i][0], place[i][1], place[j][0], place[j][1], cost, 0))
        text.append(c2(len(walks)))
        text.extend(walks)
        graph[by * ROW + bx] = "".join(text)
        if with_roads:
            roadgraph[by * ROW + bx] = "".join(rwalks)
    tiles, road_tiles = {}, {}
    wanted = {(bx >> 2, by >> 2) for (bx, by) in coarse.of_block}
    for (tx, ty), cells in ground.tiles.items():
        if (tx, ty) in wanted:
            tiles[ty * TROW + tx] = pack_cells(cells)
            marks = ground.roads.get((tx, ty))
            if roads and marks and any(marks):
                road_tiles[ty * TROW + tx] = pack_roads(marks)
    levels = 1 + max(tx // 64 for tx, _ty in ground.tiles)
    spot_tiles = {}
    for (tx, ty) in ground.tiles:
        if tx < 64 and levels > 1:
            spots = pack_spots(ground, tx, ty, levels)
            if spots:
                spot_tiles[ty * TROW + tx] = spots

    # flight points: where each stands, and the walk from there to its block's gates
    points, paths = [], []
    here = {i: n for i, n in flights["nodes"].items() if n["map"] == map_id}
    for i, n in sorted(here.items()):
        at, cell, why, climb, _note = flight_spot(ground, n)
        legs, rlegs = [], []
        if cell:
            block = (cell[0] // BLOCK, cell[1] // BLOCK)
            spread, _ = _spread(ground.block(*block), cell[1] % BLOCK, cell[0] % BLOCK)
            if roads:
                rspread, _, rreal = _spread_roads(ground.block(*block), ground.road_block(*block),
                                                  cell[1] % BLOCK, cell[0] % BLOCK)
            for k, g in enumerate(coarse.of_block.get(block, ())):
                at_gate = nodes[g][2] * BLOCK + nodes[g][3]
                if spread[at_gate] < float("inf"):
                    legs.append((k, spread[at_gate]))
                    if roads:
                        rlegs.append((k, rspread[at_gate], rreal[at_gate]))
        sides = ("A" if "alliance" in n["sides"] else "") + ("H" if "horde" in n["sides"] else "")
        points.append((i, n["name"], at[0], at[1], sides, bool(cell and legs), climb, legs, rlegs))
    for (a, b), path in sorted(flights["paths"].items()):
        if a in here and b in here:
            paths.append((a, b, path["seconds"]))

    folder = os.path.join(ADDONS, "PatchwerkForever_Thread_Routes_" + NAMES[map_id])
    os.makedirs(folder, exist_ok=True)
    for name in os.listdir(folder):
        if name.endswith((".lua", ".toc")):
            os.remove(os.path.join(folder, name))
    head = ("-- Made by pack.py from the game's own files. Do not edit: run pack.py again.\n"
            "PatchwerkForever_Thread_RoutesData = PatchwerkForever_Thread_RoutesData or {}\n"
            "local M = PatchwerkForever_Thread_RoutesData[%d] or { cells = {}, graph = {} }\n"
            "PatchwerkForever_Thread_RoutesData[%d] = M\n" % (map_id, map_id))
    files, total = [], 0

    def opener(kind):
        name = kind.lower()
        if kind in ("Roads", "Roadgraph", "Spots"):  # (the map's table has no such field until here)
            return "M.%s = M.%s or {}\nlocal t = M.%s\n" % (name, name, name)
        return "local t = M.%s\n" % name

    def write(name, body):
        nonlocal total
        with open(os.path.join(folder, name), "w", encoding="ascii", newline="\n") as f:
            f.write(head + body)
        files.append(name)
        total += len(head) + len(body)

    for kind, table in (("Cells", tiles), ("Graph", graph), ("Roads", road_tiles), ("Roadgraph", roadgraph),
                        ("Spots", spot_tiles)):
        part, size, count = [], 0, 0
        for key in sorted(table):
            line = "t[%d]=[=[%s]=]\n" % (key, table[key])
            assert "]=]" not in table[key] and "=" not in table[key]
            part.append(line)
            size += len(line)
            if size >= FILE_BYTES:
                count += 1
                write("%s%d.lua" % (kind, count), opener(kind) + "".join(part))
                part, size = [], 0
        if part:
            count += 1
            write("%s%d.lua" % (kind, count), opener(kind) + "".join(part))

    extra = ["M.cell, M.tile, M.speed, M.tick = %r, %r, %r, %r\n" % (CELL, TILE, SPEED, TICK),
             "-- how blocks, gates and tiles are numbered, and the levels: how many cells east of the level under\n"
             "-- it each lies, and how many there are (the ground is the first)\n"
             "M.row, M.gates, M.trow, M.wide, M.levels = %d, %d, %d, %d, %d\n" % (ROW, GATES, TROW, WIDE, levels),
             "M.factor = { %r, %r, %r }\n" % (FACTOR[WALK], FACTOR[WADE], FACTOR[SWIM]),
             "M.air = { speed = %r, board = %r, land = %r }\n" % (AIR_SPEED, BOARD, LAND),
             ("-- with roads (a search option): a cell off the road costs `off` times as much\n"
              "M.road = { off = %r }\nM.roads = M.roads or {}\nM.roadgraph = M.roadgraph or {}\n" % OFF_ROAD)
             if roads else "",
             "-- ways the ground does not show: { block, gate, block, gate, seconds }, with a 1 after them for\n"
             "-- one that only goes from the first to the second (a drop)\n", "M.links = {\n"]
    for a, an, b, bn, cost, oneway in far:
        extra.append("{%d,%d,%d,%d,%.2f%s},\n" % (a, an, b, bn, cost, ",1" if oneway else ""))
    extra.append("}\n-- flight points: { id, name, cell x, cell y, sides, walked to or not, seconds to climb to it, "
                 "{ gate, seconds, gate, seconds, ... }, with roads { gate, cost, seconds, ... } or false, "
                 "the level it stands on (not given: the ground) }\n-- (the cell is the ground's, whatever the level: "
                 "the place on the map)\nM.points = {\n")
    for i, name, gx, gy, sides, walk, climb, legs, rlegs in points:
        level = gx // WIDE
        extra.append("{%d,%s,%d,%d,\"%s\",%s,%.1f,{%s}%s%s},\n" % (
            i, '"%s"' % name.replace('"', "'"), gx % WIDE, gy, sides, "true" if walk else "false", climb,
            ",".join("%d,%.2f" % leg for leg in legs),
            ",{%s}" % ",".join("%d,%.2f,%.2f" % leg for leg in rlegs) if roads else ",false" if level else "",
            ",%d" % level if level else ""))
    extra.append("}\n-- flights: { from, to, seconds }\nM.flights = {\n")
    for a, b, seconds in paths:
        extra.append("{%d,%d,%.1f},\n" % (a, b, seconds))
    extra.append("}\n")
    write("Extra.lua", "".join(extra))

    with open(os.path.join(folder, "PatchwerkForever_Thread_Routes_%s.toc" % NAMES[map_id]), "w", encoding="utf-8", newline="\n") as f:
        f.write("## Interface: %s\n## Title: Routes Map: %s (Thread)\n"
                "## Notes: Map data for Patchwerk Forever: Routes (Thread). Loaded by it when needed.\n"
                "## Author: Tyrone\n## Version: %s\n"
                # (the game's addon list shows it under the parent; without this line it stood apart)
                "## Group: PatchwerkForever\n"
                "## IconTexture: Interface\\AddOns\\PatchwerkForever_Thread_Routes\\Media\\icon\n"
                "## X-License: MIT (code); map data made from the game's own files\n"
                "## Dependencies: PatchwerkForever_Thread_Routes\n## LoadOnDemand: 1\n\n%s\n"
                % (routes_line("Interface"), TITLES[map_id], routes_line("Version"), "\n".join(files)))
    print("map %d -> %s: %d tiles (%d with roads), %d blocks (%d with roads), %d links, %d flight points, %d flights; "
          "%d files, %.1f MB%s" % (
        map_id, os.path.basename(folder), len(tiles), len(road_tiles), len(graph), len(roadgraph), len(far),
        len(points), len(paths), len(files),
        total / 1e6, "; %d links between cells side by side" % odd if odd else ""))


def routes_line(name):
    """A line of Routes (Thread)'s own TOC (Version, Interface): its map data carries the same (release.py checks it)."""
    main = "PatchwerkForever_Thread_Routes"
    for line in open(os.path.join(ADDONS, main, main + ".toc"), encoding="utf-8"):
        if line.startswith("## %s:" % name):
            return line.split(":", 1)[1].strip()
    raise SystemExit("no %s in %s.toc" % (name, main))


def lifts(path=None):
    """The lifts of hand_links.txt, for a map to show: [(map, world x, world y, name or "")], each at the middle
    of its two ends. A lift told by marks made in the game has no name."""
    out = []
    path = path or os.path.join(os.path.dirname(os.path.abspath(__file__)), "hand_links.txt")
    with open(path, encoding="utf-8") as f:
        for line in f:
            part = line.split("#")[0].split()
            if part[:1] == ["level"]:                # (a lift between levels: map, x, y, height, x, y, height)
                part = part[1:4] + part[5:7] + part[8:]
            if len(part) < 7 or part[6] != "lift,":
                continue
            ax, ay, bx, by = (float(v) for v in part[1:5])
            name = " ".join(part[7:]).split(" (")[0]
            name = "" if name.startswith("marks ") else name[:1].upper() + name[1:]
            out.append((int(part[0]), (ax + bx) / 2, (ay + by) / 2, name))
    return out


def pack_crossings():
    """The boats, zeppelins and the tram (crossings.py) as a file of the addon itself: Crossings.lua."""
    import crossings
    found = crossings.load()
    out = ["-- Made by pack.py from the game's own files (the tools' crossings.py). Do not edit: run pack.py again.\n",
           "-- Boats, zeppelins and the tram. Each: id, kind, sides (A, H), wait (seconds, on average, before one comes),\n",
           "--   stops = { { map, name, world x, world y, cell x, cell y, seconds to board } },\n",
           "--   rides = { { from stop, to stop, seconds, { map, world x, world y, ... } } }\n",
           "-- In a ride's line a map of -1 is a jump: the next point is not sailed to.\n",
           "local ADDON, ns = ...\nns.Crossings = {\n"]
    for t in found:
        sides = ("A" if "alliance" in t["sides"] else "") + ("H" if "horde" in t["sides"] else "")
        out.append('{ id = %d, kind = "%s", sides = "%s", wait = %.0f,\n\tstops = {\n' % (t["id"], t["kind"], sides, t["wait"]))
        for st in t["stops"]:
            out.append('\t\t{ %d, "%s", %.1f, %.1f, %d, %d, %.0f },\n' % (
                st["map"], st["name"].replace('"', "'"), st["x"], st["y"], st["cell"][0], st["cell"][1], st["board"]))
        out.append("\t},\n\trides = {\n")
        for (a, b), ride in sorted(t["rides"].items()):
            flat, last = [], None
            for m, x, y in ride["line"]:
                if last and last[0] == m and math.hypot(last[1] - x, last[2] - y) > crossings.JUMP:
                    flat.append("-1,0,0")
                flat.append("%d,%.0f,%.0f" % (m, x, y))
                last = (m, x, y)
            out.append("\t\t{ %d, %d, %.0f, { %s } },\n" % (a + 1, b + 1, ride["seconds"], ", ".join(flat)))
        out.append("\t},\n},\n")
    out.append("}\n")
    # (the planner has the lifts in each map's own data, as links; this list is for a map that shows them)
    out.append("-- Lifts (the tools' hand_links.txt), for showing: { map, world x, world y, name or \"\" }\nns.Lifts = {\n")
    shown = lifts()
    for m, x, y, name in shown:
        out.append('\t{ %d, %.0f, %.0f, "%s" },\n' % (m, x, y, name.replace('"', "'")))
    out.append("}\n")
    path = os.path.join(ADDONS, "PatchwerkForever_Thread_Routes", "Crossings.lua")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("".join(out))
    print("crossings -> Crossings.lua: %d lines, %d rides, %d lifts to show, %.1f KB" % (
        len(found), sum(len(t["rides"]) for t in found), len(shown), os.path.getsize(path) / 1e3))


if __name__ == "__main__":
    flights = flight_data.load()
    for arg in (sys.argv[1:] or ["0", "1", "2991", "crossings"]):
        if arg == "crossings":
            pack_crossings()
        else:
            pack_map(int(arg), flights)
