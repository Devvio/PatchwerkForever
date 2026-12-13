"""Walls and floors: what a building does to the ground under it.

world.py knows the terrain only. To the planner a town is then open ground, and a route runs straight
through its houses; and a city that is one great model (its streets are the model's floor, the terrain
far below it flat and empty) is an open plain. This lays the building models on the ground's cells.

    python walls.py 1                                     a whole map
    python walls.py 1 graph                               only world/nav_1_linked.bin again (after roads.py)
    python walls.py 1 again                               decided again on the walk the last whole run kept
                                                          (world/walk_1.bin): after a change to decide or levels.py
    python walls.py 1 check                               only the splits: ways the one-yard grid has that the cells cut
                                                          (world/splits_1.txt; nothing else written)
    python walls.py 1 1300 2000 -4800 -4100 look.png      only this part (world X from, to; world Y from, to),
                                                          and a picture of it; nothing is written

For every structure (links.py's: the models whose boxes touch), on its one-yard grid:

  * a walk is made from the open ground round it: over the terrain, where no wall, post or low roof
    stands between knee and head and no floor lies just over it; onto the model's floors where one
    meets the ground; and over the floors, up their stairs and ramps (links.py's CLIMB). It starts
    as well from all ground that lies against terrain that is no way (a cliff, water's edge, a hole):
    ground the terrain itself shuts in, a bluff's top reached only by a lift, is ground as before
    (not in a city's box, where the terrain is not the land's own);
  * a yard of passable terrain the walk does not reach is shut: a wall stands on it, or it lies inside
    walls with no door. Under a city no terrain the model covers is ground. A city is a model larger
    than links.py's BIG whose streets are its own floor, the terrain under them left flat and empty:
    a good part of the dry terrain under it is dead flat (no land the game's makers shaped is), and
    a good part of its floor is walked well above that terrain. Orgrimmar and Stormwind are, and
    Razorfen, Stratholme's and Dire Maul's grounds; Darnassus, Ironforge and Timbermaw Hold are not;
  * a city under the ground (UNDER, told by hand: Ironforge, whose halls lie inside a mountain) is the
    other way up: its halls are the ground, and the land over them is not. There no terrain is ground
    that lies DEEP over a floor of the city, or DEEP over the highest floor the walk reaches in it: the
    mountain's top, which the terrain has as open ground though nobody can get there. Without this a
    place in the city was taken for the mountain over it, a route "through the city" ran over the
    mountain to the city's gate, and nothing inside (the Deeprun Tram's door) could be walked to;
  * a yard the walk reaches over a floor is floor: ground where the terrain under it is no way or is
    not reached (a city's streets), and ground over water (a pier, a bridge's deck).

Then, by the ground cell (four yards by four):

  * a cell holds one level: where a floor lies far over or under a cell's open land (a plank jutting
    from a bluff's top over the ground at its foot, a cave under a hillside), the level of the wider
    stretch of ground is the cell's (Reach, below), of two of the same stretch the one with more
    yards, and the other is not counted;
  * a cell is a way where its largest open piece is half of it or more. Small pieces cut off by a wall
    are not counted, so a doorway or a gate leaves its cell whole and a wall through the middle shuts it;
  * a cell less than half open is a way all the same where one piece of its open yards leads through
    it: it meets open ground, at about the same height, on two sides a quarter turn apart or more (a
    passage, a stair, a doorway running slantwise through its cells' corners);
  * where a wall runs along the edge between two open cells and nothing leads across, the one with
    more open ground becomes wall (a narrow way keeps its cells, the wide place beside it loses a strip);
  * a cell whose ground is a floor alone and a cell of land beside it that do not meet in height (more
    than STEP between the floor and the land's yards beside it) are not left side by side: the planner
    knows no heights, and would step from the one to the other, up a cliff. The one of the lesser
    stretch of ground becomes wall (Reach: the terrain that hangs together, the floors walked from it,
    the links; a mountain's top that no slope leads to is less than the tunnel under it), and of two of
    the same stretch the one that can be spared: the floor's, unless that would cut a way one cell wide
    in two, then the land's;
  * a small patch left with no way out becomes wall too, so that nothing is ever routed into it, and a
    patch that is floor (nine cells in ten) whatever its size (a room the cells do not get into: a
    cave whose passage runs under land that can itself be walked ends at that land, since the cells
    hold one level; a place in it is routed to the nearest ground outside);
  * the ground at the two ends of every link (links.py: a bridge's, a tunnel's, a lift's) is left as
    it is, so a railing never shuts a bridge and a tunnel too narrow for a cell keeps its mouths.
    Not under a city: the terrain it covers is wall there too. Heights are asked there as well (the
    tops of Thunder Bluff's lifts stand at its rim), but only a cell that can be spared becomes wall,
    and never the one the link ends in.

A cell whose ground is a floor is given the floor's height (a flight master in a city is then on the
ground, not a tower's height above the terrain under the city).

A wall is written as ground too steep to walk (STEEP) and a floor as ground (WALK): the planner and
the packed data need nothing new. One layer only: where two floors lie one over the other (a walkway
over a street, a street over a cave), the cell is the wider one's, the one with more floor at its
height round the cell; and of two cells side by side whose floors are too far apart in height to be
joined, the narrower one's becomes wall. So a street runs on under a walkway, and the walkway is cut.

With levels (LEVELS; levels.py): what a cell does not hold is not lost. The other floors are sorted onto levels
1 to 3, each a grid of cells like the ground's, decided by these same rules, and joined to the ground and to each
other where the walk steps from one to the other; world/levels_<id>.bin holds them, world.load lays a level's
cells WIDE cells east of the level under it, and the graph gets the joins as links. On level 0 a floor that does
not meet the land beside it then always gives way to the land.

Reads world/map_<id>.bin (the terrain, left as it is) and world/links_<id>.bin (links.py); writes
world/walls_<id>.bin (the cells changed, which world.load lays on the terrain for every other tool),
world/walls_<id>.txt (what was done, to read), and world/nav_<id>_linked.bin again: the graph of the
ground with its walls and floors, and the links.

Scenery models (M2: a tent, a cart, a fence, a wagon, a rock; not a post, a lamp or a tree's trunk, narrower than
SCENERY) are laid on after the buildings: their collision triangles steeper than a floor (sides, not tops) and
starting within FOOT of the model's foot, of models no taller than TALL (not trees or spires), on the
one-yard grid, each with the heights it holds at each yard; a yard of terrain where one stands between knee and head is shut, as a building's wall shuts it, and a floor
so blocked is taken away. They are not walked onto: a scenery model's top is never ground (an M2 bridge's deck is
not read as one; such a bridge is still missing, as before).
"""
import array
import collections
import os
import pickle
import sys
import time
import zlib

from casc import Storage
from links import BIG, CLIMB, FINE, FLOOR, HEAD, KNEE, ONTO, TOUCH, Labels, chains, ground_height, height, shapes
from nav import SPEED, WIDE, Coarse, Ground, _F, cell_of, world_of
from terrain import CELL, TILE
from wmo import placements, scenery_placements, scenery_shape, turned
from world import NONE, STEEP, SWIM, WADE, WALK, map_files

MARGIN = 3                # ground cells round a structure's boxes that the walk starts from
ENOUGH = FINE * FINE // 2  # a ground cell is a way where its largest open piece has this many yards
SLIVER = 4                # an open piece of a cell this small at most, cut off from the largest, is not counted
NARROW = 3                # yards: a cell less than half open is still a way where its open piece, this large at least,
                          # leads through it (see decide)
GAP = 2.5                 # yards of height with no floor in them, in and round a cell: two floors, not one
STEP = 6.5                # yards: two cells side by side whose floors differ by more are not joined; nor a floor's
                          # cell and a cell of land (see decide's `cliff`)
REACH = 2                 # ground cells round two cells side by side in which a way between them at yard level is looked for
POCKET = 150              # ground cells: a patch left with no way out is wall if it is no larger (50 yards square)
ROOM = 20000              # the same inside a city under the ground, and for a patch of floor alone anywhere: a hall or
                          # a cave the cells cannot get into, whatever its size (a city with the land outside its
                          # gate is larger than this, and is left)
SCENERY = 2.5             # yards: a scenery model whose collision is this wide or wider is laid on the ground (a post,
                          # a lamp or a tree's trunk is not: it shuts too little of a cell to matter)
TALL = 20.0               # yards: a scenery model whose collision is taller is left out (a tree, a rock spire: their
                          # feet are real, but at four-yard cells the gaps between trunks close and a forest floor
                          # falls into shut pockets; Kalimdor went from 92,000 wall cells to 246,000)
FOOT = 4.0                # yards: of a scenery model only what starts this low over its lowest point is laid (a tree's
                          # trunk and roots, not its canopy, which met sloping ground in rings)
KEEP = 3                  # ground cells round a link's end that are never wall
ABOVE = 6.0               # yards over dry terrain: floor walked this high is a city's street, and a great model
CITY = 0.3                # with this share of its floor walked so high is a city, where
FLAT = 0.3                # this share of the dry terrain cells under its floor is dead flat (placeholder terrain)
DEEP = 15.0               # yards: terrain this far over a floor of a city under the ground, or over the highest floor
                          # walked in it, is the land over the city, not ground (a hall's roof and the rock over it)
# Cities under the ground, by their model's file number: the halls are the ground, the land over them is not (see
# the words at the head). Told by hand, as lifts are: the files show that a great model's floor lies deep under
# terrain that can be walked (walls_<id>.txt gives each one's share), not whether anybody can get onto that
# terrain. Over Ironforge nobody can. Others with most of their floor so deep are mines, crypts and temples under
# land that is walked (Karazhan's crypts, the Sunken Temple, Blackrock's halls) and the Undercity (7675285), whose
# ways down are lifts the walk does not take: left as they were, not looked at.
UNDER = {7801267}         # Ironforge
# With levels (levels.py, INTERIORS-BLUEPRINT.md): the floors a cell does not hold are walked on levels of their own,
# joined to the ground where the walk steps onto them. Level 0 then wants the plain rules: of a floor's cell and land
# beside it that do not meet in height the floor's always gives way (it is not lost: it goes up a level), and no
# stretch of ground is weighed against another (Reach), nor land walled for a floor's sake.
LEVELS = True
ALL = (1 << FINE * FINE) - 1
F = CELL / FINE
SQ2 = 2.0 ** 0.5
_AROUND = ((1, 0, 1.0), (-1, 0, 1.0), (0, 1, 1.0), (0, -1, 1.0), (1, 1, SQ2), (1, -1, SQ2), (-1, 1, SQ2), (-1, -1, SQ2))
_parts = {}
EDGES = {}                # (for looking: each cell walled by the edge rule, and the pair that did it)
CLIFFS = set()            # (and each floor's cell taken away because it met the land beside it at another height)


def stopped(zs, h):
    for n in range(0, len(zs), 2):
        if zs[n + 1] > h + KNEE and zs[n] < h + HEAD:
            return True
    return False


def walk(ground, pieces, floors, obstacles, shut, over, city=None, buried=None, under=None):
    """The walk over one structure from the open ground round it. Into shut ({ground cell: a bit a yard}):
    the yards of passable terrain it does not reach; into over ({ground cell: for each of its 16 yards, the
    heights of the floors it reaches there, or None}). city: a city's own (floors, obstacles), where the
    structure is one: no terrain they cover is ground, and the ground cells so covered go into buried.
    under: for a city under the ground, (its own floors, the highest floor walked in it, a set): no terrain
    DEEP over either is ground, and the ground cells so covered go into buried too; those over a floor of the
    city, its rooms, into the set."""
    u0 = (int(min(p[1] for p in pieces) / CELL) - MARGIN) * FINE
    v0 = (int(min(p[2] for p in pieces) / CELL) - MARGIN) * FINE
    u1 = (int(max(p[3] for p in pieces) / CELL) + MARGIN + 1) * FINE
    v1 = (int(max(p[4] for p in pieces) / CELL) + MARGIN + 1) * FINE
    u0, v0 = max(0, u0), max(0, v0)
    w, h = u1 - u0, v1 - v0
    # the terrain a yard: 0 no way, 1 can be stood on, 2 reached; and its height
    state = bytearray(w * h)
    high = array.array("f", bytes(4 * w * h))
    for v in range(v0, v1):
        row = (v - v0) * w
        gy = v // FINE
        for u in range(u0, u1):
            if not _F[ground.kind(u // FINE, gy)]:
                continue
            th = ground_height(ground, u, v)
            at = row + u - u0
            high[at] = th
            key = (u << 16) | v
            zs = obstacles.get(key)
            hs = floors.get(key)
            if city:                                    # (nothing the city covers is ground)
                czs, chs = city[1].get(key), city[0].get(key)
                if (czs and max(czs) > th + KNEE) or (chs and max(chs) > th + ONTO):
                    buried[(u // FINE, gy)] = buried.get((u // FINE, gy), 0) + 1
                    continue
            if under:                                   # (the land over a city under the ground is not ground)
                chs = under[0].get(key)
                if th > under[1] + DEEP or (chs and min(chs) < th - DEEP):
                    buried[(u // FINE, gy)] = buried.get((u // FINE, gy), 0) + 1
                    if chs:
                        under[2].add((u // FINE, gy))       # (over a floor of the city: one of its rooms)
                    continue
            if zs and stopped(zs, th):
                continue
            if hs:
                for fh in hs:
                    if th < fh <= th + HEAD:            # (a floor just over it: that is stood on, not this)
                        break
                else:
                    state[at] = 1
            else:
                state[at] = 1
    # from the terrain along the edge, and from the terrain against terrain that is no way (what the land shuts
    # in is none of the models' doing). A node is a yard of terrain (level 0) or of floor (its place in the list + 1)
    reached = set()
    queue = collections.deque()
    # (not under a city: the terrain in its box is not the land's own, and would lead onto its roofs)
    for gy in range(v0 // FINE, v1 // FINE) if not city else ():
        for gx in range(u0 // FINE, u1 // FINE):
            if _F[ground.kind(gx, gy)]:
                continue
            # (the yards of the passable cells beside this one, along the side they share)
            for ox, oy in ((gx - 1, gy), (gx + 1, gy), (gx, gy - 1), (gx, gy + 1)):
                if not _F[ground.kind(ox, oy)] or ox * FINE < u0 or oy * FINE < v0 or ox * FINE >= u1 or oy * FINE >= v1:
                    continue
                for i in range(FINE):
                    if ox != gx:
                        u, v = (ox * FINE + FINE - 1 if ox < gx else ox * FINE), oy * FINE + i
                    else:
                        u, v = ox * FINE + i, (oy * FINE + FINE - 1 if oy < gy else oy * FINE)
                    at = (v - v0) * w + u - u0
                    if state[at] == 1:
                        state[at] = 2
                        queue.append((at, 0))
    for u in range(w):
        for at in (u, (h - 1) * w + u):
            if state[at] == 1:
                state[at] = 2
                queue.append((at, 0))
    for v in range(h):
        for at in (v * w, v * w + w - 1):
            if state[at] == 1:
                state[at] = 2
                queue.append((at, 0))
    while queue:
        at, level = queue.popleft()
        v, u = divmod(at, w)
        key = ((u + u0) << 16) | (v + v0)
        if level:
            here = floors[key][level - 1]
            if state[at] == 1 and abs(high[at] - here) <= ONTO:      # (off the floor onto the terrain it lies on)
                state[at] = 2
                queue.append((at, 0))
        else:
            here = high[at]
            hs = floors.get(key)
            if hs:
                for i, fh in enumerate(hs):
                    if abs(fh - here) <= ONTO and (at, i + 1) not in reached:
                        reached.add((at, i + 1))
                        queue.append((at, i + 1))
        for du, dv, run in _AROUND:
            uu, vv = u + du, v + dv
            if uu < 0 or vv < 0 or uu >= w or vv >= h:
                continue
            to = vv * w + uu
            if state[to] == 1 and (not level or abs(high[to] - here) <= ONTO * run):
                state[to] = 2
                queue.append((to, 0))
            hs = floors.get(((uu + u0) << 16) | (vv + v0))
            if hs:
                reach = (CLIMB if level else ONTO) * run
                for i, fh in enumerate(hs):
                    if abs(fh - here) <= reach and (to, i + 1) not in reached:
                        reached.add((to, i + 1))
                        queue.append((to, i + 1))
    for at in range(w * h):
        if state[at] == 2:
            continue
        v, u = divmod(at, w)
        u, v = u + u0, v + v0
        if _F[ground.kind(u // FINE, v // FINE)]:
            cell = (u // FINE, v // FINE)
            shut[cell] = shut.get(cell, 0) | 1 << ((v % FINE) * FINE + u % FINE)
    for at, level in reached:
        v, u = divmod(at, w)
        u, v = u + u0, v + v0
        fh = floors[(u << 16) | v][level - 1]
        heights = over.get((u // FINE, v // FINE))
        if heights is None:
            heights = over[(u // FINE, v // FINE)] = [None] * (FINE * FINE)
        i = (v % FINE) * FINE + u % FINE
        if heights[i] is None:
            heights[i] = [fh]
        else:
            heights[i].append(fh)
    return len(reached)


def raised(ground, pieces, floors, obstacles):
    """Whether a great model is a city with ground of its own: (yes or no, the share of its floor over dry
    terrain that the walk reaches more than ABOVE yards over that terrain, the share of the dry terrain cells
    under its floor that are dead flat). Timbermaw Hold is as large, but its tunnels run under the terrain;
    Darnassus has high walks, but stands on land that was shaped."""
    dry = (WALK, STEEP)
    under = set(((key >> 16) // FINE, (key & 65535) // FINE) for key in floors)
    under = [cell for cell in under if ground.kind(*cell) in dry]
    flat = sum(1 for gx, gy in under if all(height(ground, gx + dx, gy + dy) == height(ground, gx, gy)
                                            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))))
    level = flat / len(under) if under else 0.0
    if level < FLAT:
        return False, 0.0, level
    over = {}
    walk(ground, pieces, floors, obstacles, {}, over)
    high = 0
    for (gx, gy), heights in over.items():
        if ground.kind(gx, gy) in dry:
            for i, hs in enumerate(heights):
                if hs and max(hs) > ground_height(ground, gx * FINE + i % FINE, gy * FINE + i // FINE) + ABOVE:
                    high += 1
    total = sum(1 for key in floors if ground.kind((key >> 16) // FINE, (key & 65535) // FINE) in dry)
    share = high / total if total else 0.0
    return share >= CITY, share, level


def sunk(ground, floors):
    """How much of a great model's floor lies DEEP or more under terrain that can be walked: its share of the
    floor (a hall inside a mountain, a mine, a crypt; for walls_<id>.txt, and for telling UNDER by hand)."""
    deep = 0
    for key, hs in floors.items():
        u, v = key >> 16, key & 65535
        if _F[ground.kind(u // FINE, v // FINE)] and min(hs) < ground_height(ground, u, v) - DEEP:
            deep += 1
    return deep / len(floors) if floors else 0.0


def highest(ground, pieces, floors, obstacles):
    """The highest floor the walk reaches in a city under the ground, with the land as the terrain has it (the
    walk goes in at the city's gates; nothing in a mountain's side leads onto the roofs of its halls)."""
    over = {}
    walk(ground, pieces, floors, obstacles, {}, over)
    return max((h for heights in over.values() for hs in heights if hs for h in hs), default=None)


def parts(mask):
    """Of a ground cell's yards, those shut given: (the largest open piece as bits, its size). An open piece of
    SLIVER yards at most, cut off from the largest, is not counted as open at all."""
    found = _parts.get(mask)
    if found:
        return found
    seen, best, size = 0, 0, 0
    for start in range(FINE * FINE):
        bit = 1 << start
        if mask & bit or seen & bit:
            continue
        piece, stack = bit, [start]
        while stack:
            at = stack.pop()
            r, c = divmod(at, FINE)
            for rr, cc in ((r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)):
                if 0 <= rr < FINE and 0 <= cc < FINE:
                    to = 1 << (rr * FINE + cc)
                    if not (mask & to or piece & to):
                        piece |= to
                        stack.append(rr * FINE + cc)
        seen |= piece
        n = bin(piece).count("1")
        if n > size:
            if size > SLIVER:
                best, size = 0, -1                          # (two pieces of some size: a wall cuts the cell)
                break
            best, size = piece, n
        elif n > SLIVER:
            best, size = 0, -1
            break
    _parts[mask] = (best, max(size, 0))
    return _parts[mask]


def crosses(a, b, across):
    """Whether the open pieces of two ground cells side by side meet: b is right of a, or under it."""
    for i in range(FINE):
        if across:
            if a >> (i * FINE + FINE - 1) & 1 and b >> (i * FINE) & 1:
                return True
        elif a >> ((FINE - 1) * FINE + i) & 1 and b >> i & 1:
            return True
    return False


class Reach:
    """Which stretch of ground the land of a cell and the floors over it belong to, and how wide that stretch is.

    A stretch: the terrain that hangs together cell by cell (the islands of the terrain's own graph,
    world/nav_<id>.bin: a mountain's top no slope leads to is one of its own), the floors the walk reached,
    joined yard to yard as it walks them (a step of CLIMB at most) and to the land they are stepped onto from
    (or the water they stand in), and the links. Its width: the gates of the terrain's graph in it (a floor
    alone, reached from nowhere, has none).

    decide asks it where a floor and the land beside it, or over or under it, do not meet in height: the one of
    the lesser stretch gives way. A tunnel through a mountain is of the land at its mouths, and the mountain's
    top over it, which the terrain has as open ground though no slope leads there, is not (without this the top
    took the tunnel's cells: Routes 1.5.3's first try lost every such tunnel, and the regions behind them)."""

    def __init__(self, ground, shut, over, links=()):
        self.labels = labels = Labels(ground, Coarse.open("world/nav_%d.bin" % ground.map))
        sizes = labels.sizes
        self.parent, self.width = parent, width = {}, {}        # (an island: its rank, 0 up; a piece of floor: -1 down)
        self.piece = piece = {}                                   # cell -> per yard, per floor there: its piece

        def root(a):
            top = a
            while top in parent:
                top = parent[top]
            while a in parent:
                parent[a], a = top, parent[a]
            return top

        def union(a, b):
            a, b = root(a), root(b)
            if a != b:
                parent[b] = a
                width[a] = width.get(a, sizes[a] if a >= 0 else 0) + width.get(b, sizes[b] if b >= 0 else 0)
        self.root = root
        of, kind_of = labels.of, ground.kind
        made = 0
        for start, per in over.items():
            for i0, hs0 in enumerate(per):
                if not hs0:
                    continue
                for k0 in range(len(hs0)):
                    mine = piece.get(start)
                    if mine and mine[i0] and mine[i0][k0]:
                        continue
                    made -= 1
                    if not mine:
                        mine = piece[start] = [None] * (FINE * FINE)
                    if not mine[i0]:
                        mine[i0] = [0] * len(hs0)
                    mine[i0][k0] = made
                    stack = [(start, i0, k0)]
                    while stack:
                        cell, i, k = stack.pop()
                        h = over[cell][i][k]
                        u, v = cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE
                        for uu, vv, same in ((u, v, True), (u + 1, v, False), (u - 1, v, False), (u, v + 1, False), (u, v - 1, False)):
                            other = (uu // FINE, vv // FINE)
                            j = (vv % FINE) * FINE + uu % FINE
                            kind = kind_of(*other)
                            if _F[kind] and not shut.get(other, 0) >> j & 1:
                                # (the land there: stepped onto, or water the floor stands in or lies over)
                                bed = ground_height(ground, uu, vv)
                                if abs(bed - h) <= CLIMB or (same and kind in (WADE, SWIM) and h >= bed - STEP):
                                    island = of(*other)
                                    if island >= 0:
                                        union(made, island)
                            if same:
                                continue
                            theirs = over.get(other)
                            if theirs and theirs[j]:
                                got = piece.get(other)
                                for kk, hh in enumerate(theirs[j]):
                                    if abs(hh - h) <= CLIMB and not (got and got[j] and got[j][kk]):
                                        if not got:
                                            got = piece[other] = [None] * (FINE * FINE)
                                        if not got[j]:
                                            got[j] = [0] * len(theirs[j])
                                        got[j][kk] = made
                                        stack.append((other, j, kk))
        for a, b, _seconds, _oneway in links:
            ids = []
            for end in (tuple(a), tuple(b)):
                if _F[kind_of(*end)] and of(*end) >= 0:
                    ids.append([of(*end)])
                else:
                    ids.append([p for per in piece.get(end) or () if per for p in per])
            for x in ids[0]:
                for y in ids[1]:
                    union(x, y)
        self.sizes = sizes

    def wide(self, node):
        node = self.root(node)
        return self.width.get(node, self.sizes[node] if node >= 0 else 0)

    def land(self, cell):
        """how wide the stretch a cell's land (or water) is of"""
        island = self.labels.of(*cell)
        return self.wide(island) if island >= 0 else 0

    def floor(self, cell, heights, low, high, yards=None):
        """how wide the widest stretch is that a cell's floors between two heights are of (on these yards)"""
        best, mine = 0, self.piece.get(cell)
        if mine:
            for i, hs in enumerate(heights):
                if hs and mine[i] and (yards is None or i in yards):
                    for k, h in enumerate(hs):
                        if low <= h <= high:
                            best = max(best, self.wide(mine[i][k]))
        return best


def decide(ground, shut, over, keep, buried, reach=None):
    """What each ground cell touched becomes: (walls: {cell: why}, floors: the cells made ground, heights:
    {cell: its floor's height} for every cell left a way whose ground is a floor)."""
    floor_bits, level, weight, span = {}, {}, {}, {}
    ends = getattr(keep, "ends", keep)                      # (the cells the links end in: see kept)
    for cell, heights in over.items():
        # the floors in and round the cell, by height: each run of heights with no gap in it is one floor (a
        # ramp is one, a walkway over a street two). The cell's is the one with the most yards of it round here.
        mine = sorted(h for hs in heights if hs for h in hs)
        near = []
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for hs in over.get((cell[0] + dx, cell[1] + dy)) or ():
                    if hs:
                        near.extend(hs)
        near.sort()
        # (first by how many of the cell's own yards are on it, then by how many round it: a cell full of a floor of
        # its own beside a larger one at another height keeps its own, and so stays ground; 2026-11-28)
        # With levels, before both: the floor that lies on the land. Under a house the land is there, though the
        # walk does not reach it; the floor laid on it (within GAP of it, else within STEP) is the ground, and the
        # room over it and the cellar under it are walked on other levels. Where the land is far off (a hall inside
        # a mountain, a city under a ruin's field) or there is none, the floors are ranked as before.
        # (the land's height is known under a hole in it too, and where it is too steep to walk: a house with a
        # cellar stands in a hole. Not under water: only the bed's is known)
        # Not the cell a link ends in: the link was laid on the floor the cell had.
        under = None
        if LEVELS and cell not in ends and getattr(ground, "heights", None) and ground.kind(*cell) not in (WADE, SWIM):
            under = [ground_height(ground, cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE)
                     for i in range(FINE * FINE)]
            under = (min(under), max(under))
        best, start, rank = None, 0, None
        for n in range(1, len(near) + 1):
            if n == len(near) or near[n] - near[n - 1] > GAP:
                low, high = near[start], near[n - 1]
                on_it = [h for hs in heights if hs for h in hs if low <= h <= high]
                own_yards = sum(1 for hs in heights if hs and any(low <= h <= high for h in hs))
                # (and before both, the floor of the wider stretch of ground: see Reach)
                wide = reach.floor(cell, heights, low, high) if reach and own_yards else 0
                if under and on_it:
                    # (laid on it only where the cell is half the floor's or more: a strip of the ground floor
                    # under a platform's edge is not the cell's before the platform)
                    off = max(0.0, min(on_it) - under[1], under[0] - max(on_it))
                    wide = 2 if off <= GAP and own_yards >= ENOUGH else 1 if off <= STEP else 0
                if own_yards and (rank is None or (wide, own_yards, n - start) > rank):
                    best, rank = (n - start, low, high), (wide, own_yards, n - start)
                start = n
        bits, own = 0, []
        for i, hs in enumerate(heights):
            for h in hs or ():
                if best[1] <= h <= best[2]:
                    bits |= 1 << i
                    own.append(h)
        own.sort()
        floor_bits[cell], level[cell], weight[cell] = bits, own[len(own) // 2], best[0]
        span[cell] = (best[1], best[2])

    ring = ((1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1))

    def meets(a, b):
        """whether two ways side by side meet in height, as `apart` and `cliff` ask it"""
        one, two = floor_alone(a), floor_alone(b)
        if one and two:
            return not (abs(level[a] - level[b]) > STEP and not holds(a, level[b]) and not holds(b, level[a]))
        if one:
            return not differ(a, b)
        if two:
            return not differ(b, a)
        return True

    def needed(cell, same):
        """Whether the cells round a cell that are of its level (same) hang together only through it: taking it
        away would cut a way of that level in two (a tunnel, a deck or a ledge one cell wide). A cell at a corner
        counts only beside a cell at a side: no step is taken through a corner between two cells that are no way.
        And two of them side by side hang together only where they meet each other in height (meets): a ramp's
        cell is of the level of the ramp's next cell above it and of the land at its foot, which are not of each
        other's. (Without that a ramp was taken away cell by cell from its foot up to where it stood STEP over the
        land, and a cave from its mouth inward: the first full run shut 113 caves off so.)"""
        round_it = [(cell[0] + dx, cell[1] + dy) for dx, dy in ring]
        marks = [same(q) for q in round_it]
        return sum(1 for k in (0, 2, 4, 6) if marks[k] and not (
            marks[k - 1] and marks[k - 2] and meets(round_it[k], round_it[k - 1])
            and meets(round_it[k - 1], round_it[k - 2]))) >= 2

    # One level a cell. A cell of dry land with open yards of its own and a floor far over or under them (a plank
    # jutting from a bluff's top over the ground at its foot, a cave's floor under a hillside) holds two levels, and
    # as one cell it would join them: entered on the floor from the cell beside it, left over the land a hundred
    # yards below. Its yards are sorted by height (yards side by side, or a floor and the land on one yard, are one
    # level where they are within STEP), the level with the most yards is the cell's, the land's where they are
    # even (but the level of the wider stretch of ground before either, see Reach), and what stands more than STEP
    # over or under that level is not the cell's: its land shut (closed), its floor forgotten. A floor laid on the land, a ramp, a porch a few yards up are one level, and nothing
    # changes for them. (2026-12-12; see `cliff` below, and PLAN.md, "Heights where floor meets land".)
    # Not the cell a link ends in: a lift's foot is a platform a few yards over the ground, and the link's cell is
    # both. (The cells round it are sorted like any other: left as they were, the ones round the tops of Thunder
    # Bluff's lifts joined its top to its foot.)
    closed = {}
    for cell in list(floor_bits):
        if ground.kind(*cell) != WALK or shut.get(cell, 0) == ALL or cell in ends:
            continue
        s, heights, (low, high) = shut.get(cell, 0), over[cell], span[cell]
        land = {i: ground_height(ground, cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE)
                for i in range(FINE * FINE) if not s >> i & 1}
        floor = {i: [h for h in heights[i] if low <= h <= high] for i in range(FINE * FINE) if floor_bits[cell] >> i & 1}
        every = list(land.values()) + [h for hs in floor.values() for h in hs]
        if max(every) - min(every) <= STEP:
            continue
        seen, groups = set(), []
        for node in [(0, i) for i in land] + [(1, i) for i in floor]:
            if node in seen:
                continue
            seen.add(node)
            group, stack = [], [node]
            while stack:
                what, i = stack.pop()
                group.append((what, i))
                hs = (land[i],) if what == 0 else floor[i]
                r, c = divmod(i, FINE)
                for j in (i, i - FINE, i + FINE, i - 1 if c else -1, i + 1 if c < FINE - 1 else -1):
                    if j < 0 or j >= FINE * FINE:
                        continue
                    for other in (0, 1):
                        if (other, j) in seen or j not in (floor if other else land):
                            continue
                        theirs = floor[j] if other else (land[j],)
                        if (what == 0 and other == 0) or any(abs(a - b) <= STEP for a in hs for b in theirs):
                            seen.add((other, j))
                            stack.append((other, j))
            groups.append(group)
        if len(groups) < 2:
            continue

        def spread(group):
            hs = [h for what, i in group for h in ((land[i],) if what == 0 else floor[i])]
            return min(hs), max(hs)

        def wide(group):
            if not reach:
                return 0
            on = {i for what, i in group if what == 1}
            return max(reach.land(cell) if any(what == 0 for what, _ in group) else 0,
                       reach.floor(cell, heights, low, high, on) if on else 0)

        # (the level of the wider stretch of ground before all: a tunnel's floor under a mountain's top that no
        # slope leads to, see Reach)
        if LEVELS:
            # (with levels the land's before all: the floor far over or under it is walked a level up)
            best = max(groups, key=lambda g: (any(what == 0 for what, _ in g), len({i for _, i in g})))
        else:
            best = max(groups, key=lambda g: (wide(g), len({i for _, i in g}), any(what == 0 for what, _ in g)))
        bottom, top = spread(best)
        # (A cave under land that can itself be walked, both of the same stretch: the land keeps the cell, as the
        # level with more yards, and the cave ends there. Giving the cave the cell where the land round it hangs
        # together without it was tried, 2026-12-12, and kept no cave whole: its passages are narrower than a cell
        # and wind under the hill. It wants a planner with more than one level.)
        for group in groups:
            if group is best:
                continue
            g0, g1 = spread(group)
            if g0 > top + STEP or g1 < bottom - STEP:
                for what, i in group:
                    if what == 0:
                        closed[cell] = closed.get(cell, 0) | 1 << i
                    else:
                        floor_bits[cell] &= ~(1 << i)
        if not floor_bits[cell]:
            del floor_bits[cell], level[cell], weight[cell], span[cell]
        else:
            own = sorted(h for i, hs in floor.items() if floor_bits[cell] >> i & 1 for h in hs)
            level[cell] = own[len(own) // 2]

    def gone(cell):
        # (the cell's yards of land that are no ground: not reached by the walk, or of another level than the cell's)
        return shut.get(cell, 0) | closed.get(cell, 0)

    def mask(cell):
        # (the yards not open: neither terrain the walk reached nor floor)
        if _F[ground.kind(*cell)]:
            return gone(cell) & ~floor_bits.get(cell, 0)
        return ALL & ~floor_bits.get(cell, 0)

    def on_floor_only(cell):
        return cell in level and (not _F[ground.kind(*cell)] or gone(cell) == ALL)

    WET = (None,)                                       # (a yard of water: its height is the bed's, and tells nothing)
    stood = {}

    def stand(cell):
        """The heights one stands at on each of the cell's yards: for each, None (not open) or a tuple: the cell's
        floor there, the land there where the walk reached it (None for water)."""
        got = stood.get(cell)
        if got is None:
            kind = ground.kind(*cell)
            s = gone(cell) if _F[kind] else ALL
            bits = floor_bits.get(cell, 0)
            if bits:
                heights, (low, high) = over[cell], span[cell]
            got = []
            for i in range(FINE * FINE):
                here = tuple(h for h in heights[i] if low <= h <= high) if bits >> i & 1 else ()
                if not s >> i & 1:
                    here += WET if kind in (WADE, SWIM) else \
                        (ground_height(ground, cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE),)
                got.append(here or None)
            stood[cell] = got
        return got

    def near(xs, ys, by):
        for x in xs:
            for y in ys:
                if x is None or y is None or abs(x - y) <= by:
                    return True
        return False

    def mine_of(cell):
        # (the floor heights a cell whose ground is floor alone is taken to hold: every floor in it, and with
        # levels only the floor that is its ground: the others are walked on other levels)
        every = sorted(h for hs in over.get(cell) or () if hs for h in hs)
        if not (LEVELS and cell in level):
            return every
        # (the run of the cell's own heights, with no GAP in it, that its level is of: as levels.py takes it)
        at = min(range(len(every)), key=lambda n: abs(every[n] - level[cell]))
        low = high = at
        while low and every[low] - every[low - 1] <= GAP:
            low -= 1
        while high + 1 < len(every) and every[high + 1] - every[high] <= GAP:
            high += 1
        return every[low: high + 1]

    def holds(cell, h):
        return any(abs(x - h) <= GAP for x in mine_of(cell))

    def apart(a, b):
        """Of two cells whose ground is floor alone, the floors too far apart in height to be joined: the one
        with less of its floor round it (the narrower way)."""
        # (with levels two floors over water too: a pier and the deck over it, two tiers of a town on piles; the
        # one that goes is water again, and its floor is walked a level up)
        def alone(cell):
            return on_floor_only(cell) or (LEVELS and floor_alone(cell))

        if alone(a) and alone(b) and abs(level[a] - level[b]) > STEP \
                and not holds(a, level[b]) and not holds(b, level[a]):
            # (not where either holds floor at the other's height too: they meet there, and only the height each was
            # given differs; a passage under an arch was cut so, 2026-11-28)
            return a if (weight[a], -level[a]) < (weight[b], -level[b]) else b
        return None

    def floor_alone(cell):
        # (a floor over water that was taken away, by `cliff` or as the loser at an edge, is water again, whatever
        # the walk reached of its bed)
        return cell in level and (cell in floors or (ground.kind(*cell) == WALK and gone(cell) == ALL))

    def differ(f, t):
        """Whether a cell whose ground is floor alone (f) and a cell of land or water beside it (t) do not meet in
        height: the land's open yards along the side they share (all its open yards, where none is open along that
        side or the two touch at a corner: the planner steps between two cells whichever of their yards are open)
        are all more than STEP over or under every floor f holds, and t has no floor of its own level within STEP
        of one (a ramp's foot). Water's height is not known, only its bed's: a floor meets water (a pier, a
        bridge's deck: joined to the water under them, as before) unless it lies more than STEP under the bed (a
        tunnel under a lake)."""
        s = gone(t)
        side = range(FINE * FINE)
        if t[1] == f[1]:
            side = [r * FINE + (0 if t[0] > f[0] else FINE - 1) for r in range(FINE)]
        elif t[0] == f[0]:
            side = [(0 if t[1] > f[1] else FINE - 1) * FINE + c for c in range(FINE)]
        theirs = [ground_height(ground, t[0] * FINE + i % FINE, t[1] * FINE + i // FINE) for i in side if not s >> i & 1] \
            or [ground_height(ground, t[0] * FINE + i % FINE, t[1] * FINE + i // FINE)
                for i in range(FINE * FINE) if not s >> i & 1]
        if not theirs:
            return False
        mine = mine_of(f)
        if ground.kind(*t) != WALK:
            return max(mine) < min(theirs) - STEP
        if floor_bits.get(t):
            low, high = span[t]
            theirs += [h for i, hs in enumerate(over[t]) if hs and floor_bits[t] >> i & 1 for h in hs if low <= h <= high]
        return not any(abs(x - y) <= STEP for x in theirs for y in mine)

    def cliff(a, b):
        """Of a cell whose ground is floor alone and a cell of land or water beside it that do not meet in height
        (differ): the one that gives way. The planner knows no heights and steps between any two cells side by
        side: a plank on Thunder Bluff's top, over the cliff, was so joined to the ground at the bluff's foot
        (world (-1317, -121), height 164 to 51; in the data since floors were made ground, 2026-11-22), the rope
        bridges between its rises to the ground under them, and a cave's floor to the hillside over it. One of the
        two must go. The floor's cell, where it can be spared: the end of a plank, the rim of a wide floor (its
        level hangs together without it). Where it cannot (a tunnel, a bridge's deck or a stair one cell wide
        would be cut in two) the land's cell goes, if that can be spared and is not at a link's end: wide land
        loses a strip beside a narrow way, as with a wall along an edge. Where neither can be spared, the floor's:
        the land is the land's own. Before all that, where the two are of different stretches of ground (Reach), the
        one of the lesser: the mountain's top, not the tunnel under it. Round a link's end (keep) only a cell that can be spared is taken, the floor's
        before the land's, and never the cell the link ends in (a lift's platform, a bridge's mouth); else neither.
        (2026-12-12.)"""
        for f, t in ((a, b), (b, a)):
            if not floor_alone(f) or not _F[ground.kind(*t)] or floor_alone(t) or not differ(f, t):
                continue

            def of_floor(q):
                if not way(q):
                    return False
                if floor_alone(q):
                    return not (abs(level[f] - level[q]) > STEP and not holds(f, level[q]) and not holds(q, level[f]))
                return not differ(f, q)

            def of_land(q):
                return way(q) and not (floor_alone(q) and differ(q, t))

            if reach:
                # (the one of the lesser stretch of ground, see Reach: a mountain's top beside a tunnel's mouth,
                # a floor nothing leads onto beside the land)
                mine, theirs = reach.floor(f, over[f], *span[f]), reach.land(t)
                if mine != theirs:
                    low = f if mine < theirs else t
                    if low not in ends:
                        return low
            if f in keep or t in keep:
                # (round a link's end only a cell that can be spared goes, and never the link's own; else the two
                # stay as they are, and `leaks` counts them apart)
                if f not in ends and not needed(f, of_floor):
                    return f
                if t not in ends and not needed(t, of_land):
                    return t
                continue
            if not LEVELS and needed(f, of_floor) and not needed(t, of_land):
                return t
            return f                                        # (with levels always: it is walked a level up)
        return None

    walls, floors = {}, set()
    for cell in set(shut) | set(over):
        kind = ground.kind(*cell)
        on_floor = parts(ALL & ~floor_bits.get(cell, 0))[1] >= ENOUGH
        if not _F[kind] or kind in (WADE, SWIM):
            if on_floor:
                floors.add(cell)                            # (a floor over no ground, or over water)
                continue
            if not _F[kind]:
                continue
        # (a cell at a link's end is left as it is: a railing does not shut a bridge's mouth, and the yard
        # between two tunnels stays one. Not under a city: its terrain is not opened again)
        if parts(mask(cell))[1] < ENOUGH and (cell not in keep or buried.get(cell, 0) > ENOUGH):
            walls[cell] = "shut"

    def way(cell):
        return cell in floors or (cell not in walls and _F[ground.kind(*cell)])

    # a narrow way: a cell with less than half of it open (a passage, a stair or a deck two or three yards wide
    # crossing it) is a way after all where its one open piece, NARROW yards or more, meets the open ground of cells
    # on two sides of it that face away from each other, yard to yard; again and again, so a passage may run on over
    # several cells. A wall through the middle of a cell (two pieces) still shuts it. (The cave on Zephras Isle at
    # (4073, 2190), and others found by `splits`, 2026-11-28.)
    # Or on two sides a quarter turn apart: a doorway running slantwise through its cells' corners, as the one into
    # the Military Ward's hall in Ironforge, or a passage that turns in the cell. For that the rule knows heights
    # (2026-12-12; without them it joined a cell at Thunder Bluff's foot, (-1346, 0), to one on its top): two yards
    # meet only where one stands at about the same height on both (within GAP; water meets anything), and the two
    # sides must be met by one piece of the cell's open yards that is itself joined yard to yard within GAP. So a
    # cell holding a few yards of a bluff's foot and a few of a plank on its top is two pieces, each met on one side.
    narrow = {}
    for cell in set(shut) | set(over):
        kind = ground.kind(*cell)
        if way(cell) or (_F[kind] and walls.get(cell) != "shut") or cell in keep:
            continue
        bits, size = parts(mask(cell))
        if size >= NARROW:
            narrow[cell] = bits
    last = FINE - 1

    facing = []                                             # for each way round: the yards that touch, (ours, theirs)
    for dx, dy in ring:
        if dx and dy:
            facing.append([((last if dy > 0 else 0) * FINE + (last if dx > 0 else 0),
                            (0 if dy > 0 else last) * FINE + (0 if dx > 0 else last))])
        elif dx:
            facing.append([(i * FINE + (last if dx > 0 else 0), i * FINE + (0 if dx > 0 else last)) for i in range(FINE)])
        else:
            facing.append([((last if dy > 0 else 0) * FINE + i, (0 if dy > 0 else last) * FINE + i) for i in range(FINE)])
    pieces = {}

    def piece_of(cell):
        """{(yard, which of its heights): piece} for a narrow cell's open yards: the pieces joined yard to yard
        (and on one yard) within GAP of height."""
        got = pieces.get(cell)
        if got is None:
            got, bits, heights = {}, narrow[cell], stand(cell)
            nodes = [(i, k) for i in range(FINE * FINE) if bits >> i & 1 for k in range(len(heights[i] or ()))]
            for n, node in enumerate(nodes):
                if node in got:
                    continue
                got[node] = n
                stack = [node]
                while stack:
                    i, k = stack.pop()
                    here = (heights[i][k],)
                    c = i % FINE
                    for j in (i, i - FINE, i + FINE, i - 1 if c else -1, i + 1 if c < last else -1):
                        if j < 0 or j >= FINE * FINE or not bits >> j & 1:
                            continue
                        for kk, h in enumerate(heights[j] or ()):
                            if (j, kk) not in got and near(here, (h,), GAP):
                                got[(j, kk)] = n
                                stack.append((j, kk))
            pieces[cell] = got
        return got

    def met(cell):
        """whether one piece of a narrow cell's open yards meets open ground on two sides a quarter turn apart or more"""
        bits, heights, piece = narrow[cell], stand(cell), piece_of(cell)
        sides = {}
        for k, (dx, dy) in enumerate(ring):
            other = (cell[0] + dx, cell[1] + dy)
            if other in opened:
                theirs = narrow[other]
            elif way(other):
                theirs = parts(mask(other))[0] if (other in shut or other in over) else ALL
            else:
                continue
            there = stand(other)
            for ya, yb in facing[k]:
                if bits >> ya & 1 and theirs >> yb & 1 and there[yb]:
                    for ka, h in enumerate(heights[ya]):
                        if near((h,), there[yb], GAP):
                            sides.setdefault(piece[(ya, ka)], set()).add(k)
        return any(min((p - q) % 8, (q - p) % 8) >= 2 for on in sides.values() for p in on for q in on)

    # (each cell once, then again only those beside a cell just opened: opening only ever adds sides)
    opened, queue = set(), collections.deque(narrow)
    while queue:
        cell = queue.popleft()
        if cell in opened or not met(cell):
            continue
        opened.add(cell)
        for dx, dy in ring:
            other = (cell[0] + dx, cell[1] + dy)
            if other in narrow and other not in opened:
                queue.append(other)
    for cell in opened:
        if _F[ground.kind(*cell)]:
            del walls[cell]
        else:
            floors.add(cell)

    def linked(a, b):
        """Whether the open pieces of two cells side by side meet by a short way through the cells round them, yard by
        yard, within REACH cells of them: a narrow bridge or street running slantwise, its railings on the cells'
        edges, meets its next cell only through the ones beside both. (Without this, Stormwind's slanting canal bridges were walled, 2026-11-28.)"""
        x0, y0 = min(a[0], b[0]) - REACH, min(a[1], b[1]) - REACH
        x1, y1 = max(a[0], b[0]) + REACH, max(a[1], b[1]) + REACH
        open_ = set()
        for cx in range(x0, x1 + 1):
            for cy in range(y0, y1 + 1):
                if not way((cx, cy)):
                    continue
                shut_ = mask((cx, cy))
                for i in range(FINE * FINE):
                    if not shut_ >> i & 1:
                        open_.add(((cx - x0) * FINE + i % FINE, (cy - y0) * FINE + i // FINE))

        def yards(cell):
            shut_ = mask(cell)
            return {((cell[0] - x0) * FINE + i % FINE, (cell[1] - y0) * FINE + i // FINE)
                    for i in range(FINE * FINE) if not shut_ >> i & 1}
        goal = yards(b)
        if not goal:
            return False
        seen = yards(a)
        stack = list(seen)
        while stack:
            u, v = stack.pop()
            if (u, v) in goal:
                return True
            for q in ((u + 1, v), (u - 1, v), (u, v + 1), (u, v - 1)):
                if q in open_ and q not in seen:
                    seen.add(q)
                    stack.append(q)
        return False

    wet = collections.deque()                               # (floors over water taken away: water again)

    def fall(cell, other):
        """`cliff`'s verdict on two ways side by side carried out: whether there was one."""
        off = cliff(cell, other)
        if not off:
            return False
        EDGES[off] = (cell, other, off)
        if floor_alone(off):
            CLIFFS.add(off)
        if off in floors:
            floors.discard(off)
            # (a floor under its own water's bed, a tunnel under a lake: as water again it would be a way at
            # the lake's height beside the tunnel's next cell. It is neither)
            if _F[ground.kind(*off)] and max(h for hs in over[off] if hs for h in hs) < height(ground, *off) - STEP:
                walls[off] = "cliff"
            elif LEVELS and _F[ground.kind(*off)] and gone(off) == ALL:
                # (a floor over water none of which the walk reached, a canal's bed under its bridge: without its
                # place among the floors it would still be ground at its floor's height, as on_floor_only has it)
                walls[off] = "cliff"
            elif _F[ground.kind(*off)]:
                wet.append(off)
        else:
            walls[off] = "cliff"
        return True

    # a wall along the edge between two open cells, with nothing leading across: the one with more open ground
    # becomes wall (so a narrow way keeps its cells)
    for cell in sorted(set(shut) | set(over)):
        if not way(cell):
            continue
        gx, gy = cell
        for other, across, first in (((gx + 1, gy), True, True), ((gx, gy + 1), False, True),
                                     ((gx - 1, gy), True, False), ((gx, gy - 1), False, False)):
            if not way(other) or not way(cell):
                continue
            if not first and (other in shut or other in over):
                continue                                    # (that pair is looked at from the other cell)
            if fall(cell, other):                           # (a floor that does not meet the land beside it in height)
                continue
            mine, theirs = parts(mask(cell)), parts(mask(other))
            lower = apart(cell, other)
            if not lower and (crosses(mine[0], theirs[0], across) if first else crosses(theirs[0], mine[0], across)):
                continue
            if not lower and linked(cell, other):
                continue
            loser = lower or (cell if mine[1] >= theirs[1] else other)
            # (round a link's end the cells are left as they are; with levels two floors apart in height are not
            # left joined there either, only the cell the link ends in is never the one to go)
            spared = ends if LEVELS and lower else keep
            if loser in spared:
                loser = other if loser == cell else cell
            if loser in spared:
                continue
            EDGES[loser] = (cell, other, lower)
            if loser in floors:
                floors.discard(loser)
                if LEVELS and _F[ground.kind(*loser)] and gone(loser) == ALL:
                    walls[loser] = "edge"                   # (no water of its own is open under it: see `fall`)
                elif _F[ground.kind(*loser)]:
                    wet.append(loser)
            else:
                walls[loser] = "edge"
    # (a floor over water that was taken away is water now, and was a floor when the floors beside it were looked
    # at: a sunken floor under the bed of the water beside it is asked again)
    while wet:
        cell = wet.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            other = (cell[0] + dx, cell[1] + dy)
            if way(cell) and way(other):
                fall(other, cell)
    heights = {cell: level[cell] for cell in level if cell in floors or on_floor_only(cell)}

    def held(cell):
        """Whether a cell's ground is floor alone, and its ground's heights in runs with no GAP in them: ((low,
        high), ...). A cell whose ground is floor alone: every floor it holds (as `apart` and `cliff` take it); a
        cell of land: its open yards and the floor that is of their level; water: from its bed up (how deep it
        is is not known)."""
        kind = ground.kind(*cell)
        s = gone(cell)
        land = [ground_height(ground, cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE)
                for i in range(FINE * FINE) if not s >> i & 1] if _F[kind] else []
        if floor_alone(cell):
            hs = mine_of(cell)
        elif kind != WALK:
            return False, (((min(land), float("inf")),) if land else ())
        else:
            hs = land
            if floor_bits.get(cell):
                low, high = span[cell]
                hs += [h for i, per in enumerate(over[cell]) if per and floor_bits[cell] >> i & 1 for h in per if low <= h <= high]
        hs.sort()
        runs = []
        for h in hs:
            if runs and h - runs[-1][1] <= GAP:
                runs[-1][1] = h
            else:
                runs.append([h, h])
        return floor_alone(cell), tuple((a, b) for a, b in runs)

    # (for `leaks`: the cells with a floor, and the cells beside them the buildings touch)
    levels = {}
    for cell in over:
        levels[cell] = held(cell)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            other = (cell[0] + dx, cell[1] + dy)
            if other in shut and other not in over and other not in levels:
                levels[other] = held(other)
    return walls, floors, heights, levels


def pockets(ground, walls, floors, keep, inside=(), alone=()):
    """Patches of ground beside the walls with no way out, POCKET cells at most: the cells of each. inside: the
    cells over the floors of a city under the ground, where such a patch may be as large as ROOM: a hall whose doorway the cells
    do not get through (the large hall of Ironforge's Military Ward was one in 1.5.2) would
    else be ground of its own, and a place in it have no route at all; as wall, a place in it is routed to the
    nearest ground outside it, at its door, as for any building the planner cannot enter. alone: the cells whose
    ground is a floor alone. A patch that is those (nine cells in ten of it or more) may be as large as ROOM
    too: the walk came onto that floor from the land, so a floor that touches next to no land in the cells is a
    room they do not get into (a cave whose way in runs under land that is walked; before `cliff` it was joined
    to the hill over it)."""
    def way(cell):
        return cell in floors or (cell not in walls and _F[ground.kind(*cell)])

    large, found = set(), []
    starts = set()
    for wx, wy in list(walls) + list(floors):
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                starts.add((wx + dx, wy + dy))
    for start in sorted(starts):
        if start in large or not way(start):
            continue
        patch, stack, big = {start}, [start], False
        other = 0 if start in alone else 1                  # (its cells of land or water)
        while stack and not big:
            x, y = stack.pop()
            for ex in (-1, 0, 1):
                for ey in (-1, 0, 1):
                    to = (x + ex, y + ey)
                    if to in patch or not way(to):
                        continue
                    if ex and ey and not (way((x + ex, y)) and way((x, y + ey))):
                        continue
                    if to in large or len(patch) >= ROOM:
                        big = True
                        break
                    patch.add(to)
                    stack.append(to)
                    if to not in alone:
                        other += 1
                if big:
                    break
        if not big and len(patch) > POCKET and start not in inside and other * 10 > len(patch):
            big = True                                      # (land of its own: a mountain's top, an island)
        if big or patch & keep:
            large |= patch
        else:
            found.append(sorted(patch))
            for cell in patch:
                if cell in floors:
                    floors.discard(cell)
                else:
                    walls[cell] = "pocket"
    return found


def link_ends(map_id):
    path = "world/links_%d.bin" % map_id
    if not os.path.exists(path):
        return []
    with open(path, "rb") as f:
        return pickle.load(f)


LEVEL_REACH, LEVEL_OFF = 6, 4.0  # cells, yards: how far from a told place, and height, an end of a `level` link is sought


def level_links(map_id, walled, path=None):
    """The ways between levels told by hand: the lines of hand_links.txt that begin with `level` (a lift inside a
    city: the Undercity's), each end a place and a height. An end is the cell nearest the place, on whatever level
    (levels.py), that is a way and whose ground is within LEVEL_OFF yards of the height.
    Returns [(name, cell or None, cell or None, seconds, one way or not, (x, y, z, x, y, z))]."""
    out = []
    path = path or os.path.join(os.path.dirname(os.path.abspath(__file__)), "hand_links.txt")
    if not os.path.exists(path):
        return out
    levels = sorted({tx // 64 for tx, _ty in walled.tiles})

    def end(x, y, z):
        gx, gy = (int(v) for v in cell_of(x, y))
        best = None
        for level in levels:
            for dx in range(-LEVEL_REACH, LEVEL_REACH + 1):
                for dy in range(-LEVEL_REACH, LEVEL_REACH + 1):
                    at = (gx + dx + level * WIDE, gy + dy)
                    if not _F[walled.kind(*at)]:
                        continue
                    heights = walled.heights.get((at[0] >> 7, at[1] >> 7))
                    if not heights:
                        continue
                    off = abs(z - heights[(at[1] & 127) * 128 + (at[0] & 127)] / 10.0)
                    if off <= LEVEL_OFF and (best is None or (dx * dx + dy * dy, off) < best[0]):
                        best = ((dx * dx + dy * dy, off), at)
        return best and best[1]

    with open(path, encoding="utf-8") as f:
        for line in f:
            part = line.split("#")[0].split()
            if len(part) < 9 or part[0] != "level" or int(part[1]) != map_id:
                continue
            told = tuple(float(v) for v in part[2:8])
            oneway = len(part) > 9 and part[9] == "oneway"
            name = " ".join(part[10 if oneway else 9:]) or "by hand"
            out.append((name, end(*told[:3]), end(*told[3:]), float(part[8]), oneway, told))
    return out


class Kept(set):
    """the cells round the links' ends; ends: the cells the links end in; links: the links themselves"""
    ends = frozenset()
    links = ()


def kept(links):
    keep = Kept()
    keep.ends = frozenset(tuple(end) for a, b, _seconds, _oneway in links for end in (a, b))
    keep.links = list(links)
    for a, b, _seconds, _oneway in links:
        for x, y in (a, b):
            for dx in range(-KEEP, KEEP + 1):
                for dy in range(-KEEP, KEEP + 1):
                    keep.add((x + dx, y + dy))
    return keep


def scenery(store, ground, places, shut, over, window=None):
    """Scenery models' collision laid on the one-yard grid (see the words at the head): into shut, the yards of
    passable terrain they block; from over, the floor heights they block. Returns (models laid, yards shut)."""
    laid, blocked = 0, 0
    for fdid, pos, turn, scale in places:
        if window:                                  # (pos: x, y up, z in placement yards; the window: world X, Y)
            wx, wy = 32 * TILE - pos[2], 32 * TILE - pos[0]
            if not (window[0] <= wx <= window[1] and window[2] <= wy <= window[3]):
                continue
        verts, tris = scenery_shape(store, fdid)
        if not tris:
            continue
        xs, ys = [v[0] for v in verts], [v[1] for v in verts]
        if max(max(xs) - min(xs), max(ys) - min(ys)) * scale < SCENERY:
            continue
        if (max(v[2] for v in verts) - min(v[2] for v in verts)) * scale > TALL:
            continue
        to = turned(pos, turn, scale)
        pts = [(x / F, z / F, y) for x, z, y in (to(*v) for v in verts)]
        base = min(p[2] for p in pts) + FOOT
        spans = {}                                  # yard -> [low, high, low, high, ...]: what the model holds there
        for i, j, k in tris:
            a, b, c = pts[i], pts[j], pts[k]
            # a side steeper than a floor stops a character; a top (a deck, a cart's bed, a flat rock) does not, and is
            # not walked onto either: so a scenery bridge or dock never cuts the bank it stands on
            e1u, e1v, e1z = (b[0] - a[0]) * F, (b[1] - a[1]) * F, b[2] - a[2]
            e2u, e2v, e2z = (c[0] - a[0]) * F, (c[1] - a[1]) * F, c[2] - a[2]
            nx, ny, nz = e1v * e2z - e1z * e2v, e1z * e2u - e1u * e2z, e1u * e2v - e1v * e2u
            size = (nx * nx + ny * ny + nz * nz) ** 0.5
            if size < 1e-9 or abs(nz) / size >= FLOOR or min(a[2], b[2], c[2]) > base:
                continue
            # the heights the triangle holds at each yard it touches: along its edges (a wall seen edge-on covers no
            # yard's middle), and at the yards whose middles it covers, with what it climbs within a yard (so a canopy
            # rising from a trunk blocks only where it is between knee and head, not all its span over its footprint)
            here = {}

            def hold(key, low, high):
                got = here.get(key)
                if got is None:
                    here[key] = [low, high]
                else:
                    if low < got[0]:
                        got[0] = low
                    if high > got[1]:
                        got[1] = high

            for p, q in ((a, b), (b, c), (c, a)):
                steps = int(max(abs(q[0] - p[0]), abs(q[1] - p[1])) * 2) + 1
                for s in range(steps + 1):
                    f = s / steps
                    z = p[2] + (q[2] - p[2]) * f
                    hold((int(p[0] + (q[0] - p[0]) * f), int(p[1] + (q[1] - p[1]) * f)), z, z)
            area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(area) > 1e-6:
                spread = min(max(a[2], b[2], c[2]) - min(a[2], b[2], c[2]), (abs(nx) + abs(ny)) / abs(nz) * F * 0.5)                     if abs(nz) > 1e-6 else 0.0
                for u in range(int(min(a[0], b[0], c[0])), int(max(a[0], b[0], c[0])) + 1):
                    for v in range(int(min(a[1], b[1], c[1])), int(max(a[1], b[1], c[1])) + 1):
                        x, y = u + 0.5, v + 0.5
                        w1 = ((b[0] - x) * (c[1] - y) - (c[0] - x) * (b[1] - y)) / area
                        w2 = ((c[0] - x) * (a[1] - y) - (a[0] - x) * (c[1] - y)) / area
                        if w1 >= 0 and w2 >= 0 and w1 + w2 <= 1:
                            z = w1 * a[2] + w2 * b[2] + (1 - w1 - w2) * c[2]
                            hold((u, v), z - spread, z + spread)
            for key, (low, high) in here.items():
                got = spans.get(key)
                if got is None:
                    spans[key] = [low, high]
                else:
                    got.append(low)
                    got.append(high)
        laid += 1
        for (u, v), zs in spans.items():
            if u < 0 or v < 0:
                continue
            cell = (u // FINE, v // FINE)
            i = (v % FINE) * FINE + u % FINE
            if _F[ground.kind(*cell)] and stopped(zs, ground_height(ground, u, v)):
                if not shut.get(cell, 0) >> i & 1:
                    blocked += 1
                shut[cell] = shut.get(cell, 0) | 1 << i
            heights = over.get(cell)
            if heights and heights[i]:
                left = [h for h in heights[i] if not stopped(zs, h)]
                heights[i] = left or None
                if not any(heights):
                    del over[cell]
    return laid, blocked


LAST = {}                 # the last walk find() made, before anything was decided: main keeps it (world/walk_<id>.bin)


def find(store, ground, models, keep, window=None, report=None, places=(), walked=None):
    """walked: a walk kept from before (LAST, as main saves it), to decide again without walking the models."""
    shut, over, buried, inside = {}, {}, {}, set()
    count = {"structures": 0, "models": 0, "unplaced": 0, "triangles": 0, "floor": 0, "great": []}
    groups = chains(models)
    if walked is not None:
        shut, over, buried, inside = walked["shut"], walked["over"], walked["buried"], walked["inside"]
        count = {key: value for key, value in walked["count"].items() if key not in ("levels", "islands")}
        groups = []
    for n, pieces in enumerate(groups):
        if window:
            for piece in pieces:
                x0, x1, y0, y1 = 32 * TILE - piece[4], 32 * TILE - piece[2], 32 * TILE - piece[3], 32 * TILE - piece[1]
                if x0 <= window[1] and x1 >= window[0] and y0 <= window[3] and y1 >= window[2]:
                    break
            else:
                continue
        count["structures"] += 1
        floors, obstacles = shapes(store, pieces, count)
        city = great = under = None
        if floors and any(max(p[3] - p[1], p[4] - p[2]) > BIG for p in pieces):
            great = raised(ground, pieces, floors, obstacles)
            p = pieces[0]
            if not great[0] and any(piece[0] in UNDER for piece in pieces):
                top = highest(ground, pieces, floors, obstacles)
                if top is not None:
                    under = (floors, top, inside)
            count["great"].append("a great model, %d, at world (%.0f, %.0f): %.0f%% of the terrain under it dead flat, "
                                  "%.0f%% of its floor walked high, %.0f%% of its floor deep under terrain that can be "
                                  "walked: %s" % (
                                      p[0], 32 * TILE - (p[2] + p[4]) / 2, 32 * TILE - (p[1] + p[3]) / 2, great[2] * 100,
                                      great[1] * 100, sunk(ground, floors) * 100,
                                      "A CITY" if great[0] else "A CITY UNDER THE GROUND (told by hand), its highest "
                                      "floor walked at %.0f" % under[1] if under else "not a city"))
        if great and great[0]:
            # (a city stands alone in links.py; here the models at it are walked with it, so that a gatehouse
            # or a bridge that is a model of its own still leads onto the city's floor)
            city = (floors, obstacles)
            x0, z0, x1, z1 = pieces[0][1:5]
            near = [m for m in models.values() if m is not pieces[0] and max(m[3] - m[1], m[4] - m[2]) <= BIG
                    and m[1] <= x1 + TOUCH and m[3] >= x0 - TOUCH and m[2] <= z1 + TOUCH and m[4] >= z0 - TOUCH]
            if near:
                more, stops = shapes(store, near, count)
                obstacles = dict(obstacles)
                for key, zs in stops.items():
                    obstacles[key] = obstacles.get(key, []) + zs
                both = {}
                for key in set(floors) | set(more):
                    zs = obstacles.get(key)
                    hs = sorted(h for h in floors.get(key, []) + more.get(key, []) if not (zs and stopped(zs, h)))
                    if hs:
                        both[key] = hs
                floors, pieces = both, pieces + near
        count["floor"] += walk(ground, pieces, floors, obstacles, shut, over, city, buried, under)
        if report and n % 25 == 0:
            report(n, len(groups))
    if walked is None:
        count["scenery"] = scenery(store, ground, places, shut, over, window)
    LAST.clear()
    LAST.update(shut=shut, over=over, buried=buried, inside=inside, count=dict(count))
    reach = None
    if not LEVELS and os.path.exists("world/nav_%d.bin" % ground.map):
        reach = Reach(ground, shut, over, getattr(keep, "links", ()))
    walls, floors, heights, count["levels"] = decide(ground, shut, over, keep, buried, reach)
    closed = pockets(ground, walls, floors, keep, inside, set(heights))
    heights = {cell: h for cell, h in heights.items() if cell not in walls and (cell in floors or _F[ground.kind(*cell)])}
    count["islands"] = islands(ground, walls, floors, heights, count["levels"], keep) if LEVELS else (0, 0)
    return shut, over, walls, floors, heights, closed, count


def islands(ground, walls, floors, heights, levels, keep):
    """With levels: floor that is ground with no land or water beside it anywhere is no ground. The cells whose
    ground is floor alone are sorted into patches that hang together; a patch none of whose cells lies beside a
    way of land or water, and that no link ends in, is taken off level 0 (out of floors and heights; made wall
    where the terrain under it is a way): a room over a room, the far end of a cave that passes under a hill, a
    tier of a city under another. Nothing walks onto it on level 0, and levels.py lays it on a higher level whole,
    with what leads to it. Returns (patches, cells) taken."""
    ends = getattr(keep, "ends", keep)

    def way(cell):
        return cell in floors or (cell not in walls and _F[ground.kind(*cell)])

    alone = {cell for cell in heights if cell not in walls and levels.get(cell, (False,))[0]}
    seen, patches, cells = set(), 0, 0
    for start in alone:
        if start in seen:
            continue
        seen.add(start)
        patch, stack, lands = [], [start], False
        while stack:
            cell = stack.pop()
            patch.append(cell)
            if cell in ends:
                lands = True
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                other = (cell[0] + dx, cell[1] + dy)
                if dx and dy and not (way((cell[0] + dx, cell[1])) and way((cell[0], cell[1] + dy))):
                    continue
                if other in alone:
                    if other not in seen:
                        seen.add(other)
                        stack.append(other)
                elif way(other):
                    lands = True
        if lands:
            continue
        patches += 1
        cells += len(patch)
        for cell in patch:
            floors.discard(cell)
            del heights[cell]
            if ground.kind(*cell) == WALK:
                walls[cell] = "shut"
    return patches, cells



def splits(ground, shut, over, walls, floors, ring=2, least=2, want_both=False):
    """Where the cells lose a way the one-yard grid has: for each patch of cells a structure touches (and a ring of
    cells round it), the yards open on the grid (terrain the walk reached, any floor) in pieces that touch each other,
    against the cells left a way in pieces that touch each other (eight ways, no corner cut, as the planner walks).
    A piece of yards whose cells fall into two or more pieces of cells (each of `least` cells or more) is a split: a
    bridge, a gate, a dock or a walkway the cells have cut. Yards are joined as the walk joins them (a step of CLIMB at
    most), so a roof or a wall's top is not joined to the street beside it. Returns [(a cell of the smaller piece,
    sizes of the pieces)], the largest first. (Pieces joined by a way round outside the ring count as split.)"""
    touched = set(shut) | set(over)

    def way(cell):
        return cell in floors or (cell not in walls and _F[ground.kind(*cell)])

    def yards_open(cell):
        """{yard: [heights]}: the terrain the walk reached, at its height, and the floors on it"""
        out = {}
        passable = _F[ground.kind(*cell)]
        hs = over.get(cell) if cell in touched else None
        s = (shut.get(cell, 0) if cell in touched else 0) if passable else ALL
        for i in range(FINE * FINE):
            got = list(hs[i]) if hs and hs[i] else []
            if not (s >> i & 1):
                got.append(ground_height(ground, cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE))
            if got:
                out[i] = got
        return out

    found, done = [], set()
    for start in touched:
        if start in done:
            continue
        area, stack = {start}, [start]                       # a patch of touched cells
        while stack:
            x, y = stack.pop()
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    q = (x + dx, y + dy)
                    if q in touched and q not in area:
                        area.add(q)
                        stack.append(q)
        done |= area
        region = set(area)
        for x, y in area:
            for dx in range(-ring, ring + 1):
                for dy in range(-ring, ring + 1):
                    region.add((x + dx, y + dy))
        # pieces of cells
        piece_of, sizes = {}, []
        for cell in region:
            if cell in piece_of or not way(cell):
                continue
            n = len(sizes)
            piece_of[cell] = n
            stack, size = [cell], 0
            while stack:
                x, y = stack.pop()
                size += 1
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        q = (x + dx, y + dy)
                        if (dx or dy) and q in region and q not in piece_of and way(q) and \
                                (not (dx and dy) or (way((x + dx, y)) and way((x, y + dy)))):
                            piece_of[q] = n
                            stack.append(q)
            sizes.append(size)
        if len(sizes) < 2:
            continue
        # pieces of yards, and the pieces of cells each meets (a cell counts where it holds four of its yards)
        open_ = {}                                  # yard -> (its cell, the heights one can stand at there)
        for cell in region:
            for i, hs in yards_open(cell).items():
                open_[(cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE)] = (cell, hs)
        seen = set()
        for y0, (_c, hs0) in open_.items():
            for k0 in range(len(hs0)):
                if (y0, k0) in seen:
                    continue
                seen.add((y0, k0))
                stack, count = [(y0, k0)], collections.Counter()
                while stack:
                    (u, v), k = stack.pop()
                    cell, hs = open_[(u, v)]
                    count[cell] += 1
                    h = hs[k]
                    for q in ((u + 1, v), (u - 1, v), (u, v + 1), (u, v - 1)):
                        got = open_.get(q)
                        if got:
                            for kk, hh in enumerate(got[1]):
                                if abs(hh - h) <= CLIMB and (q, kk) not in seen:
                                    seen.add((q, kk))
                                    stack.append((q, kk))
                met = {}
                for cell, n in count.items():
                    if n >= 4 and cell in piece_of:
                        met.setdefault(piece_of[cell], cell)
                big = [(sizes[p], cell) for p, cell in met.items() if sizes[p] >= least]
                if len(big) >= 2:
                    big.sort(reverse=True)
                    found.append((big[-1][1], [s for s, _ in big], big[0][1]))
    found.sort(key=lambda f: -f[1][-1])
    return [(small, sizes) for small, sizes, _large in found] if not want_both else found


def leaks(ground, shut, over, walls, floors, levels, limit=STEP, way=None):
    """Ways side by side that do not meet in height: [(yards between them, a cell, the cell beside it)], the furthest
    apart first. The planner knows no heights: it steps between any two cells side by side that are a way, so a
    floor's cell beside land far under or over it is a way up a cliff (see decide's `cliff`). Looked at: every
    cell with a floor against the four beside it, where one of the two is land or water (two floors' cells are
    `apart`'s to judge, with its own allowances; over water it leaves them joined); each cell's ground as
    decide's `held` has it (levels), the land of a cell no building touches from the terrain, water from its
    bed up. Nothing should be found: this is the check on decide's rules, in walls_<id>.txt, and lua_bluff.py's.
    way: another answer to whether a cell is a way (the packed data's), to ask it of data made before."""
    if way is None:
        def way(cell):
            return cell in floors or (cell not in walls and _F[ground.kind(*cell)])

    def runs(cell):
        got = levels.get(cell)
        if got is None:
            got = (False, ())
            kind = ground.kind(*cell)
            if _F[kind]:
                s = shut.get(cell, 0)
                hs = [ground_height(ground, cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE)
                      for i in range(FINE * FINE) if not s >> i & 1]
                if hs:
                    got = (False, ((min(hs), max(hs) if kind == WALK else float("inf")),))
        return got

    found = []
    for cell in over:
        alone, mine = runs(cell)
        if not mine or not way(cell):
            continue
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            other = (cell[0] + dx, cell[1] + dy)
            if other in over and other < cell:
                continue                                    # (that pair is looked at from the other cell)
            also, theirs = runs(other)
            if not theirs or alone == also or not way(other):
                continue
            far = min(max(0.0, a0 - b1, b0 - a1) for a0, a1 in mine for b0, b1 in theirs)
            if far > limit:
                found.append((far, cell, other))
    found.sort(reverse=True)
    return found


def leak_lines(ground, shut, over, walls, floors, levels, most=20, keep=()):
    found = leaks(ground, shut, over, walls, floors, levels)
    left = [one for one in found if one[1] in keep or one[2] in keep]
    found = [one for one in found if one not in left]
    lines = ["a floor's cell and a cell of land or water side by side, both a way, that do not meet in height (leaks; "
             "there should be none): %d; and round the ends of links, where the cells are left as they are: %d"
             % (len(found), len(left))]
    for far, cell, other in left[:most]:
        lines.append("  round a link's end, at world (%.0f, %.0f): %.0f yards between the two cells' ground" % (
            world_of(cell[0] + 0.5, cell[1] + 0.5) + (far,)))
    for far, cell, other in found[:most]:
        lines.append("  leak at world (%.0f, %.0f): %.0f yards between the two cells' ground" % (
            world_of(cell[0] + 0.5, cell[1] + 0.5) + (far,)))
    return lines


def save(map_id, ground, walls, floors, heights):
    """The cells changed, by terrain tile: (the cell's place in the tile, its kind now, its height now in tenths
    of a yard or None for the terrain's own)."""
    tiles = {}
    for cell in set(walls) | floors | set(heights):
        gx, gy = cell
        kind = STEEP if cell in walls else WALK if cell in floors else ground.kind(gx, gy)
        h = heights.get(cell)
        tiles.setdefault((gx >> 7, gy >> 7), []).append(
            ((gy & 127) * 128 + (gx & 127), kind, None if h is None else max(-32000, min(32000, int(round(h * 10))))))
    with open("world/walls_%d.bin" % map_id, "wb") as f:
        f.write(zlib.compress(pickle.dumps({"map": map_id, "tiles": {k: sorted(v) for k, v in tiles.items()}}, protocol=4), 6))


def picture(path, ground, shut, over, walls, floors, window):
    from PIL import Image
    gx0, gx1 = int((32 * TILE - window[3]) / CELL), int((32 * TILE - window[2]) / CELL) + 1
    gy0, gy1 = int((32 * TILE - window[1]) / CELL), int((32 * TILE - window[0]) / CELL) + 1
    px = 2 * FINE
    img = Image.new("RGB", ((gx1 - gx0) * px, (gy1 - gy0) * px))
    at = img.load()
    colours = {WALK: (120, 120, 110), WADE: (70, 110, 150), SWIM: (40, 70, 120), STEEP: (60, 50, 44), NONE: (20, 20, 24)}
    why = {"shut": (150, 50, 45), "edge": (190, 120, 40), "pocket": (110, 60, 120), "cliff": (200, 60, 160)}
    for gy in range(gy0, gy1):
        for gx in range(gx0, gx1):
            cell = (gx, gy)
            passable = _F[ground.kind(gx, gy)]
            base = why.get(walls.get(cell)) or ((150, 160, 120) if cell in floors else
                                                (200, 60, 160) if cell in CLIFFS else colours[ground.kind(gx, gy)])
            floor = sum(1 << i for i, hs in enumerate(over.get(cell) or ()) if hs)
            mask = (shut.get(cell, 0) if passable else ALL) & ~floor
            if floor and cell not in walls and cell not in CLIFFS and shut.get(cell, 0) == ALL:
                base = (150, 160, 120)                      # (a floor over terrain that is no ground)
            for i in range(FINE * FINE):
                c = base
                if mask >> i & 1 and (passable or cell in floors or over.get(cell)):
                    c = (25, 25, 25)
                for j in range(4):
                    at[(gx - gx0) * px + (i % FINE) * 2 + j % 2, (gy - gy0) * px + (i // FINE) * 2 + j // 2] = c
    img.save(path)
    print("saved", path, img.size)


def graph(map_id, links=None):
    """world/nav_<id>_linked.bin made again: the graph of the ground with its walls and floors (walls_<id>.bin), the
    links laid on it, and the costs with roads (roads.py's marks; Coarse.add_roads). Returns lines to read."""
    started = time.time()
    links = link_ends(map_id) if links is None else links
    before = Coarse.open("world/nav_%d.bin" % map_id).islands()[1]
    walled = Ground("world/map_%d.bin" % map_id)
    coarse = Coarse.build(walled)
    plain = coarse.islands()[1]
    missed, lines = 0, []
    for a, b, seconds, oneway in links:
        if _F[walled.kind(*a)] and _F[walled.kind(*b)]:
            coarse.add_link(walled, a, b, seconds, oneway)
        else:
            missed += 1
            lines.append("LINK NOT MADE (an end is wall): world (%.0f, %.0f) to (%.0f, %.0f)" % (world_of(*a) + world_of(*b)))
    after = coarse.islands()[1]
    # the joins between levels (levels.py): links too, a level's cells lying WIDE cells east of the one under it
    joined = 0
    for (ax, ay), la, (bx, by), lb, yards in walled.joins:
        a, b = (ax + WIDE * la, ay), (bx + WIDE * lb, by)
        if _F[walled.kind(*a)] and _F[walled.kind(*b)]:
            coarse.add_link(walled, a, b, max(yards, 1) / SPEED)
            joined += 1
    # and the ways between levels told by hand (a lift inside a city)
    for name, a, b, seconds, oneway, told in level_links(map_id, walled):
        if a and b:
            coarse.add_link(walled, a, b, seconds, oneway)
            lines.append("level link laid, %.0f s: level %d at world (%.0f, %.0f) %s level %d at (%.0f, %.0f); %s" % (
                (seconds, a[0] // WIDE) + world_of(*a) + ("-->" if oneway else "<->", b[0] // WIDE) + world_of(*b) + (name,)))
        else:
            lines.append("LEVEL LINK NOT MADE (no way within %d cells of (%.0f, %.0f) at height %.0f): %s" % (
                (LEVEL_REACH,) + (told[:3] if not a else told[3:]) + (name,)))
    with_levels = coarse.islands()[1]
    added = coarse.add_roads(walled) if walled.roads else 0
    coarse.save("world/nav_%d_linked.bin" % map_id)
    road_cells = sum(sum(m) for m in walled.roads.values())
    lines += ["links laid on the ground with its walls: %d of %d" % (len(links) - missed, len(links)),
              "largest stretches of the terrain alone:   %s" % before[:8],
              "largest stretches with the walls:         %s" % plain[:8],
              "largest stretches with walls and links:   %s" % after[:8],
              "joins between levels laid as links: %d of %d; largest stretches with them: %s" % (
                  joined, len(walled.joins), with_levels[:8]),
              "roads: %d cells marked on ground that can be walked (roads.py, and the floors); %d walks added that are "
              "the cheapest with roads; graph made in %.0fs" % (road_cells, added, time.time() - started), ""]
    return lines


def split_lines(ground, shut, over, walls, floors, most=60):
    found = splits(ground, shut, over, walls, floors)
    lines = ["ways the one-yard grid has and the cells cut (splits): %d; the largest:" % len(found)]
    for cell, sizes in found[:most]:
        lines.append("  split at world (%.0f, %.0f): pieces of %s cells" % (world_of(cell[0] + 0.5, cell[1] + 0.5) + (sizes,)))
    return lines


def check(map_id):
    """walls.py's verdict made again (nothing written but world/splits_<id>.txt): the splits only."""
    store = Storage(r"G:/Games/World of Warcraft", "wowf")
    ground = Ground("world/map_%d.bin" % map_id, walls=False)
    models = placements(store, map_files(store)[map_id])
    places = scenery_placements(store, map_files(store)[map_id])
    shut, over, walls, floors, heights, closed, count = find(store, ground, models, kept(link_ends(map_id)), None, None, places)
    lines = split_lines(ground, shut, over, walls, floors, most=400)
    lines += leak_lines(ground, shut, over, walls, floors, count["levels"], most=400, keep=kept(link_ends(map_id)))
    with open("world/splits_%d.txt" % map_id, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    print("\n".join(lines[:25]))


def main(map_id, window=None, look=None, again=False):
    """again: decide again on the walk the last whole run kept (world/walk_<id>.bin), without reading the models:
    for a change to decide's rules or to levels.py, which the walk does not depend on."""
    started = time.time()
    ground = Ground("world/map_%d.bin" % map_id, walls=False)
    links = link_ends(map_id)
    keep = kept(links)

    def report(n, of):
        print("   structure %d of %d, %.0fs" % (n, of, time.time() - started), flush=True)

    if again:
        with open("world/walk_%d.bin" % map_id, "rb") as f:
            walked = pickle.load(f)
        placed, places = walked["count"].get("placed", 0), ()
        shut, over, walls, floors, heights, closed, count = find(None, ground, {}, keep, walked=walked)
    else:
        store = Storage(r"G:/Games/World of Warcraft", "wowf")
        models = placements(store, map_files(store)[map_id])
        places = scenery_placements(store, map_files(store)[map_id])
        placed = len(models)
        shut, over, walls, floors, heights, closed, count = find(store, ground, models, keep, window,
                                                                 None if window else report, places)
        if not window:
            LAST["count"]["placed"] = placed
            LAST["count"]["places"] = len(places)
            with open("world/walk_%d.bin" % map_id, "wb") as f:
                pickle.dump(LAST, f, protocol=4)
    kinds = collections.Counter(walls.values())
    lines = ["map %d: %d building models, %d structures read (%d models, %d triangles; %d models left out, their placing "
             "failed its check)%s" % (map_id, placed, count["structures"], count["models"], count["triangles"],
                                      count["unplaced"], " (decided again on the walk kept)" if again else ""),
             "ground cells with something shut in them: %d; with floor walked over them: %d" % (len(shut), len(over)),
             "made wall: %d cells (shut %d, a wall along the edge %d, in a patch with no way out %d, in %d patches)" % (
                 len(walls), kinds["shut"], kinds["edge"], kinds["pocket"], len(closed)),
             "floors that met the land beside them at another height (a plank over a cliff's foot, a cave's floor under "
             "a hillside): %d cells of floor taken away, and %d cells of land (of a lesser stretch of ground, or beside "
             "a way one cell wide) (%d of both are counted with the walls above)" % (
                 len(CLIFFS), sum(1 for c, why in walls.items() if why == "cliff" and c not in CLIFFS), kinds["cliff"]),
             "made ground (floor where the terrain is no way, or over water): %d cells; cells in all whose ground is a "
             "floor, and have its height: %d" % (len(floors), len(heights)),
             "left as they are round the ends of %d links: %d cells" % (len(links), len(keep)),
             "scenery models laid on the ground: %d of %d (the rest have no collision or are narrower than %.1f yards); "
             "yards of terrain they shut: %d" % (count["scenery"][0], count.get("places", len(places)), SCENERY,
                                                 count["scenery"][1])] + count["great"]
    higher, joins = {}, []
    if LEVELS:
        lines.append("with levels: %d patches of floor with no land or water beside them taken off the ground, %d cells "
                     "(they are walked on a higher level)" % count["islands"])
        import levels as levels_                            # (it reads this module: not at the top)
        higher, joins, told = levels_.find(ground, shut, over, walls, floors, heights)
        lines += levels_.lines(told)
    if window:
        print("\n".join(lines))
        if look:
            picture(look, ground, shut, over, walls, floors, window)
            if higher:
                levels_.picture(look[:-4] + "_levels.png", ground, walls, floors, higher, joins, window)
        return
    save(map_id, ground, walls, floors, heights)
    if LEVELS:
        levels_.save(map_id, higher, joins)
    lines += split_lines(ground, shut, over, walls, floors)
    lines += leak_lines(ground, shut, over, walls, floors, count["levels"], keep=keep)
    lines += graph(map_id, links)
    for patch in sorted(closed, key=len, reverse=True)[:40]:
        x, y = world_of(*patch[len(patch) // 2])
        lines.append("a patch with no way out, %d cells, at world (%.0f, %.0f)" % (len(patch), x, y))
    with open("world/walls_%d.txt" % map_id, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    print("\n".join(lines[:10]))
    print("%.0fs" % (time.time() - started))


if __name__ == "__main__":
    args = sys.argv[1:]
    if len(args) == 2 and args[1] == "check":                 # only the splits (see splits): world/splits_<id>.txt
        check(int(args[0]))
        raise SystemExit
    if len(args) == 2 and args[1] == "graph":                 # only the graph again (after roads.py, say)
        print("\n".join(graph(int(args[0]))))
        raise SystemExit
    if len(args) == 2 and args[1] == "again":                 # decided again on the walk kept (see main)
        main(int(args[0]), again=True)
        raise SystemExit
    main(int(args[0]), [float(a) for a in args[1:5]] if len(args) >= 5 else None, args[5] if len(args) >= 6 else None)
