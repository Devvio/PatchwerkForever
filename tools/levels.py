"""Levels: the floors a ground cell does not hold, sorted onto levels of their own, and the joins between levels.

walls.py walks every structure on a one-yard grid and knows every floor a character can get onto, with its
height. A ground cell holds one level of that (walls.decide): where a mine runs under a hill, a room lies over a
room, or a walkway crosses a street, the cell is the land's (or, where there is no land, the floor's that lies on
it or is the widest), and a room whose doorway is narrower than a cell is wall. This sorts every other floor onto
levels 1 to LEVELS - 1, each a grid of cells like the ground's (level 0), decided by the same rules (walls.decide,
on a ground with no land), and finds the joins: the places where the walk steps from a cell of one level to a cell
of another (a cave's mouth, a stair's head, a doorway too narrow for a cell). See INTERIORS-BLUEPRINT.md.

walls.py calls it (walls.LEVELS) and writes what it finds:

    find(ground, shut, over, walls, floors, heights)     -> (levels, joins, count)
    save(map_id, levels, joins)                          world/levels_<id>.bin, which world.load lays beside the ground
    lines(count)                                         the report, for world/walls_<id>.txt
    picture(path, ...)                                   a panel a level, the joins as dots

  ground, shut, over      as walls.walk leaves them (the terrain alone; the yards not reached; the floors reached)
  walls, floors, heights  level 0, as walls.decide, walls.pockets and walls.islands leave it
  levels                  {level: (floors: the cells that are a way on it, heights: {cell: its floor's height})}
  joins                   [(cell, level, cell, level, yards walked between them)], each to be a link both ways
  count                   numbers for the report

How a floor gets its level:

  * a cell's floors are sorted by height into runs (no gap of GAP in one). On level 0 the cell holds the run of
    its own height (and, a cell of land, the runs within GAP of its open land); every other run is a piece;
    in a cell that is no way on level 0 every run is one, but for the few yards along a wall's foot that are of
    the height of the ground beside the cell (what a wall leaves of the ground's own floor);
  * pieces the walk joins yard to yard (a step of CLIMB at most) are one place: a mine, an upper floor;
  * a place is laid on the lowest level that is free, cell by cell from its widest cell outwards in the order of
    the climb from there (a floor is laid whole before the stair off it is followed to the next): a cell of it
    keeps the level of the cell it was reached from where that is free there, and takes the lowest free one where
    it is not (a place that passes over itself: a room over a room, a winding stair). A piece with no level left
    is dropped;
  * each level is then decided as the ground is: half a cell open or a way through it, no wall along an edge,
    two floors side by side at heights too far apart not joined;
  * a join is the shortest walk, yard by yard, from the yards of a cell that is a way on one level to the yards of
    a cell that is a way on another, through at most HOP yards that belong to no way (a doorway, a stair's turn).
    Two parts of one level are joined so too, the ground's with them: where a floor the ground does not hold lies
    across a way (a walkway over a ramp), the ground on both sides of it is joined through the yards between.
    Of joins close together between the same two rooms one is kept (a room: the cells of a level that hang
    together; on the ground, the cells that hang together within a few cells of the join's end), and none
    between two cells of the ground that hang together round there anyway;
  * a room of fewer than SMALL cells that leads nowhere is dropped; a block of a level keeps MOST ends of joins
    at most (the planner numbers a block's gates: the joins of the smallest rooms go, and the rooms with them);
    and what no join leads to, on any level, is dropped.

`far` is the check on all of it (in the report, and there should be none): two cells side by side on one level,
both a way, whose grounds are more than twice STEP apart in height.

To try a change here: `python walls.py <map> again` decides the map again on the walk it kept, in a few minutes;
`python walls.py <map> <window> look.png` draws a part of it (look_levels.png: a panel a level).
"""
import collections
import heapq
import pickle
import time
import zlib

import walls as W
from links import CLIMB, FINE, ONTO, ground_height, height
from nav import _F
from terrain import CELL, TILE
from world import NONE

LEVELS = 4                # levels in all, the ground's (0) with them
GAP, STEP = W.GAP, W.STEP
HOP = 24                  # yards of no way's floor or land a join may lead through
THIN = 4                  # ground cells: of two joins between the same two rooms with both ends this near, one is kept
MOST = 24                 # ends of joins in one block of one level, at most
SMALL = 4                 # ground cells: a room smaller than this that leads to one other room at most is dropped
LEAST = 3                 # yards: a piece smaller than this is nothing to stand on
FF = FINE * FINE
_STEPS = ((1, 0), (-1, 0), (0, 1), (0, -1))


class NoLand:
    """A ground with no land in it: what a higher level is laid on."""
    map = None

    def kind(self, gx, gy):
        return NONE


def runs_of(heights):
    """A cell's floors by height: [(low, high)], no gap of GAP inside one."""
    hs = sorted(h for per in heights if per for h in per)
    runs = []
    for h in hs:
        if runs and h - runs[-1][1] <= GAP:
            runs[-1][1] = h
        else:
            runs.append([h, h])
    return [(a, b) for a, b in runs]


def run_at(runs, h):
    for n, (low, high) in enumerate(runs):
        if low <= h <= high:
            return n
    return None


def find(ground, shut, over, walls, floors, heights, report=None):
    t0 = time.time()

    def say(text):
        if report:
            report("%s (%.0fs)" % (text, time.time() - t0))

    def way0(cell):
        return cell in floors or (cell not in walls and _F[ground.kind(*cell)])

    # the runs of every cell, and which of them level 0 holds
    runs, own = {}, {}
    for cell, per in over.items():
        rs = runs[cell] = runs_of(per)
        mine = set()
        if way0(cell):
            h = heights.get(cell)
            if h is not None:
                n = min(range(len(rs)), key=lambda k: 0 if rs[k][0] <= h <= rs[k][1] else min(abs(rs[k][0] - h), abs(rs[k][1] - h)))
                if rs[n][0] - GAP <= h <= rs[n][1] + GAP:
                    mine.add(n)
            if _F[ground.kind(*cell)]:
                s = shut.get(cell, 0)
                land = [ground_height(ground, cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE)
                        for i in range(FF) if not s >> i & 1]
                if land:
                    # (a floor laid on the land, a porch, a ramp's foot: within GAP of it. An upper room, a storey
                    # over the land, is not the ground's, though walls.decide counts it one level with it)
                    low, high = min(land) - GAP, max(land) + GAP
                    for n, (a, b) in enumerate(rs):
                        if a <= high and b >= low:
                            mine.add(n)
        own[cell] = mine

    # the pieces (a cell's run that level 0 does not hold), and the places the walk joins them into
    size = {}
    for cell, per in over.items():
        rs, mine = runs[cell], own[cell]
        for hs in per:
            for h in hs or ():
                n = run_at(rs, h)
                if n not in mine:
                    size[(cell, n)] = size.get((cell, n), 0) + 1
    ground0 = {}

    def at0(cell):
        """the heights of a cell's ground on level 0: (low, high), or None where it is no way"""
        if cell not in ground0:
            got = None
            if way0(cell):
                h = heights.get(cell)
                if h is not None:
                    got = (h, h)
                else:
                    # (land: its open yards, from the lowest to the highest)
                    s = shut.get(cell, 0)
                    hs = [ground_height(ground, cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE)
                          for i in range(FF) if not s >> i & 1] or [height(ground, *cell)]
                    got = (min(hs), max(hs))
                for n in own.get(cell, ()):                 # (with the floor that is the ground's there: a ramp,
                    a, b = runs[cell][n]                    # a stair in one cell is yards high)
                    got = (min(got[0], a), max(got[1], b))
            ground0[cell] = got
        return ground0[cell]

    def sliver(cell, n, yards):
        # (what is left of the ground's own floor in a cell a wall shuts: the yards along a wall's foot)
        if yards >= W.ENOUGH or way0(cell):
            return False
        low, high = runs[cell][n]
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                got = at0((cell[0] + dx, cell[1] + dy)) if dx or dy else None
                if got and got[0] - STEP <= high and got[1] + STEP >= low:
                    return True
        return False
    pieces = {node for node, yards in size.items() if yards >= LEAST and not sliver(node[0], node[1], yards)}
    beside = collections.defaultdict(set)
    for cell, n in pieces:
        per, rs = over[cell], runs[cell]
        for i, hs in enumerate(per):
            if not hs:
                continue
            u, v = cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE
            for h in hs:
                if run_at(rs, h) != n:
                    continue
                for du, dv in _STEPS:
                    uu, vv = u + du, v + dv
                    other = (uu // FINE, vv // FINE)
                    if other == cell:
                        continue
                    theirs = over.get(other)
                    if not theirs:
                        continue
                    for hh in theirs[(vv % FINE) * FINE + uu % FINE] or ():
                        if abs(hh - h) <= CLIMB:
                            m = (other, run_at(runs[other], hh))
                            if m in pieces:
                                beside[(cell, n)].add(m)
                                beside[m].add((cell, n))
    say("%d pieces" % len(pieces))

    # places, widest first; each laid on the lowest free level from its widest cell outwards
    seen, places = set(), []
    for node in pieces:
        if node in seen:
            continue
        seen.add(node)
        place, stack = [node], [node]
        while stack:
            for m in beside[stack.pop()]:
                if m not in seen:
                    seen.add(m)
                    place.append(m)
                    stack.append(m)
        places.append(place)
    places.sort(key=lambda p: (-sum(size[n] for n in p), min(p)))
    taken = collections.defaultdict(set)                    # cell -> the levels in use there
    level_of = {}
    dropped = 0
    for place in places:
        # (in the order of the climb from its widest cell: a floor is laid whole before the stair off it is
        # followed to the next, so the floor over it is one sheet on the next level, not patches of two)
        start = max(place, key=lambda n: (size[n], n))
        heap, done = [(0.0, 0, start, None)], set()
        while heap:
            climbed, hops, node, wish = heapq.heappop(heap)
            if node in done:
                continue
            done.add(node)
            cell = node[0]
            free = [n for n in range(1, LEVELS) if n not in taken[cell]]
            if not free:
                dropped += 1
                continue                                    # (and nothing is reached through it)
            n = wish if wish in free else free[0]
            level_of[node] = n
            taken[cell].add(n)
            low, high = runs[cell][node[1]]
            mid = (low + high) / 2
            for m in beside[node]:
                if m not in done:
                    a, b = runs[m[0]][m[1]]
                    heapq.heappush(heap, (climbed + abs((a + b) / 2 - mid), hops + 1, m, n))
    say("%d places, %d pieces with no level left" % (len(places), dropped))

    # each level decided as the ground is
    levels = {}
    for n in range(1, LEVELS):
        part = {}
        for (cell, r), lv in level_of.items():
            if lv != n:
                continue
            low, high = runs[cell][r]
            part[cell] = [[h for h in hs if low <= h <= high] or None if hs else None for hs in over[cell]]
        if not part:
            continue
        _walls, fl, hts, _levels = W.decide(NoLand(), {}, part, set(), {}, None)
        levels[n] = (fl, {cell: h for cell, h in hts.items() if cell in fl})
        say("level %d: %d cells of %d are a way" % (n, len(fl), len(part)))

    # whose a yard is: (level, cell) of the way that holds it, None where it belongs to no way, False where
    # nothing can stand there. A yard is (cell, i, k): k -1 the land, else which of the floors there.
    piece_level = {}
    for (cell, r), lv in level_of.items():
        if lv in levels and cell in levels[lv][0]:
            piece_level[(cell, r)] = lv
    ways0 = {}

    def is_way0(cell):
        got = ways0.get(cell)
        if got is None:
            got = ways0[cell] = way0(cell)
        return got

    def whose(cell, i, k):
        if k < 0:
            if not _F[ground.kind(*cell)] or shut.get(cell, 0) >> i & 1:
                return False
            return (0, cell) if is_way0(cell) else None
        r = run_at(runs[cell], over[cell][i][k])
        if r in own[cell]:
            return (0, cell) if is_way0(cell) else None
        lv = piece_level.get((cell, r))
        return (lv, cell) if lv else None

    def stands(cell, i):
        """the yards one can stand on at a place: [(k, height)]"""
        out = []
        if _F[ground.kind(*cell)] and not shut.get(cell, 0) >> i & 1:
            out.append((-1, ground_height(ground, cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE)))
        per = over.get(cell)
        if per and per[i]:
            out.extend(enumerate(per[i]))
        return out

    def steps(cell, i, k, h):
        """the yards one step away: (cell, i, k, height)"""
        u, v = cell[0] * FINE + i % FINE, cell[1] * FINE + i // FINE
        for kk, hh in stands(cell, i):                      # (on the same yard: off a floor onto the land it lies on)
            if kk != k and (k < 0 or kk < 0) and abs(hh - h) <= ONTO:
                yield cell, i, kk, hh
        for du, dv in _STEPS:
            uu, vv = u + du, v + dv
            other, j = (uu // FINE, vv // FINE), (vv % FINE) * FINE + uu % FINE
            for kk, hh in stands(other, j):
                if k < 0 and kk < 0:
                    yield other, j, kk, hh                  # (land to land: the terrain says it is a way)
                elif abs(hh - h) <= (ONTO if k < 0 or kk < 0 else CLIMB):
                    yield other, j, kk, hh

    # joins: from every cell of a higher level, the shortest walk to another way. And from every cell of the
    # ground with a floor in it, to ground that is not beside it: where a floor the ground does not hold lies
    # across a way (a walkway over a ramp's cell, in Ironforge), or a doorway is narrower than its cell, the
    # ground on both sides is joined through the yards between, as two rooms of a higher level are.
    found = {}
    sources = [(n, cell) for n, (fl, _hts) in levels.items() for cell in fl]
    sources += [(0, cell) for cell in over if is_way0(cell)]
    for me in sources:
        n, cell = me
        if True:
            dist, queue = {}, collections.deque()
            for i in range(FF):
                for k, h in stands(cell, i):
                    if whose(cell, i, k) == me:
                        dist[(cell, i, k)] = 0
                        queue.append((cell, i, k, h))
            while queue:
                c, i, k, h = queue.popleft()
                d = dist[(c, i, k)]
                for c2, i2, k2, h2 in steps(c, i, k, h):
                    key = (c2, i2, k2)
                    if key in dist:
                        continue
                    theirs = whose(c2, i2, k2)
                    if theirs is False or theirs == me:
                        continue
                    dist[key] = d + 1
                    if theirs is None:
                        if d < HOP:
                            queue.append((c2, i2, k2, h2))
                        continue
                    lv, other = theirs
                    if lv == n and abs(other[0] - cell[0]) <= 1 and abs(other[1] - cell[1]) <= 1:
                        continue                            # (side by side on one level: the cells join them)
                    pair = (me, theirs) if me < theirs else (theirs, me)
                    if d + 1 < found.get(pair, 1 << 30):
                        found[pair] = d + 1
    say("%d joins found" % len(found))

    # the rooms of each higher level: its cells that hang together
    room = {}
    for n, (fl, _hts) in levels.items():
        for start in fl:
            if (n, start) in room:
                continue
            room[(n, start)] = name = (n, start)
            stack = [start]
            while stack:
                x, y = stack.pop()
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        to = (x + dx, y + dy)
                        if to not in fl or (n, to) in room:
                            continue
                        if dx and dy and not ((x + dx, y) in fl and (x, y + dy) in fl):
                            continue
                        room[(n, to)] = name
                        stack.append(to)

    # and of the ground: the ends of joins on level 0 that the ground's cells join within a few cells of each other
    # are one room (two sides of a wall are two: a floor that leads from the one to the other is a way through).
    # Only so near: the two banks of a sunken street meet somewhere, a long way round, and the bridge between
    # them is still a way (Ironforge, 2026-12-13: with one room for all the ground that hangs together through
    # ends of joins, a bridge kept the join at one of its ends only).
    ends0 = {cell for pair_ in found for lv, cell in pair_ if lv == 0}
    wide = 2 * THIN + 2
    near0 = {}
    for start in ends0:
        seen, stack, got = {start}, [start], {start}
        while stack:
            x, y = stack.pop()
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    to = (x + dx, y + dy)
                    if to in seen or abs(to[0] - start[0]) > wide or abs(to[1] - start[1]) > wide or not is_way0(to):
                        continue
                    if dx and dy and not (is_way0((x + dx, y)) and is_way0((x, y + dy))):
                        continue
                    seen.add(to)
                    stack.append(to)
                    if to in ends0:
                        got.add(to)
        near0[start] = got

    def room_of(lv, cell):
        """a name for the room: two ends on the ground have one name only where the ground joins them nearby"""
        return (0, min(near0[cell])) if lv == 0 else room.get((lv, cell))

    def same(lv, cell, other):
        return other in near0[cell] if lv == 0 else room.get((lv, cell)) == room.get((lv, other))

    # of joins close together between the same two rooms, the shortest
    joins, kept = [], collections.defaultdict(list)
    for (a, b), yards in sorted(found.items(), key=lambda kv: (kv[1], kv[0])):
        (la, ca), (lb, cb) = a, b
        if la == 0 and lb == 0 and cb in near0[ca]:
            continue                                        # (ground that hangs together round there anyway)
        near = False
        for dx in range(-THIN, THIN + 1):
            for dy in range(-THIN, THIN + 1):
                oa = (ca[0] + dx, ca[1] + dy)
                for ob in kept.get((la, lb, oa), ()):
                    if abs(ob[0] - cb[0]) <= THIN and abs(ob[1] - cb[1]) <= THIN and same(la, ca, oa) and same(lb, cb, ob):
                        near = True
        if near:
            continue
        kept[(la, lb, ca)].append(cb)
        joins.append((ca, la, cb, lb, yards))

    # a room of a few cells that leads nowhere (a ledge, a stair's head with nothing behind it, a rampart's
    # corner) is not worth its join; one that two rooms are joined through is kept
    sizes = collections.Counter(room.values())
    while True:
        leads = collections.defaultdict(set)
        for ca, la, cb, lb, _yards in joins:
            ra, rb = room_of(la, ca), room_of(lb, cb)
            if ra != rb:
                leads[ra].add(rb)
                leads[rb].add(ra)
        small = {name for name, cells in sizes.items() if cells < SMALL and len(leads[name]) <= 1}
        if not small:
            break
        for key in [key for key, name in room.items() if name in small]:
            levels[key[0]][0].discard(key[1])
            del room[key]
        for name in small:
            del sizes[name]
        joins = [j for j in joins if (j[1] == 0 or (j[1], j[0]) in room) and (j[3] == 0 or (j[3], j[2]) in room)]

    # a block (32 cells by 32, on one level) holds MOST ends of joins at most: each end is a gate of the block in
    # the planner's graph, and a block's gates are numbered. Where there are more, the longest of those between
    # two rooms that have another join go first, then the joins of the smallest rooms (which are lost with them).
    def pair(j):
        ra, rb = room_of(j[1], j[0]), room_of(j[3], j[2])
        return (ra, rb) if ra < rb else (rb, ra)

    crowded = 0
    while True:
        at = collections.defaultdict(list)
        for j in joins:
            at[(j[1], j[0][0] >> 5, j[0][1] >> 5)].append(j)
            at[(j[3], j[2][0] >> 5, j[2][1] >> 5)].append(j)
        over_most = [key for key, js in at.items() if len(js) > MOST]
        if not over_most:
            break
        many = collections.Counter(pair(j) for j in joins)
        out = set()
        for key in over_most:
            spare = sorted((j for j in at[key] if many[pair(j)] > 1), key=lambda j: (-j[4], j))
            for j in spare[:len(at[key]) - MOST]:
                if j not in out and many[pair(j)] > 1:
                    many[pair(j)] -= 1
                    out.add(j)
        if not out:
            # (only last joins are left over MOST: those of the smallest rooms go, and the rooms with them)
            def small_first(j):
                ra, rb = room_of(j[1], j[0]), room_of(j[3], j[2])
                return (min(sizes.get(r, 1 << 30) for r in (ra, rb)), -j[4], j)

            for key in over_most:
                for j in sorted(at[key], key=small_first)[:len(at[key]) - MOST]:
                    out.add(j)
        crowded += len(out)
        joins = [j for j in joins if j not in out]

    # what no join leads to is dropped: from the ground, over the joins and the cells of each level
    ends = collections.defaultdict(list)
    for ca, la, cb, lb, _yards in joins:
        ends[(la, ca)].append((lb, cb))
        ends[(lb, cb)].append((la, ca))
    reached = set()
    stack = [node for node in ends if node[0] == 0]
    reached.update(stack)
    while stack:
        lv, cell = stack.pop()
        for to in ends.get((lv, cell), ()):
            if to not in reached:
                reached.add(to)
                stack.append(to)
        if lv == 0:
            continue                                        # (the ground is the ground: nothing is asked of it)
        fl = levels[lv][0]
        x, y = cell
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                to = (x + dx, y + dy)
                if to not in fl or (lv, to) in reached:
                    continue
                if dx and dy and not ((x + dx, y) in fl and (x, y + dy) in fl):
                    continue
                reached.add((lv, to))
                stack.append((lv, to))
    count = {"pieces": len(pieces), "places": len(places), "dropped": dropped, "found": len(found), "levels": {}}
    for n in list(levels):
        fl, hts = levels[n]
        keep = {cell for cell in fl if (n, cell) in reached}
        count["levels"][n] = (len(keep), len(fl))
        count.setdefault("lost", []).extend((n, cell, hts.get(cell)) for cell in sorted(fl - keep))
        levels[n] = (keep, {cell: h for cell, h in hts.items() if cell in keep})
    joins = [j for j in joins if (j[1], j[0]) in reached and (j[3], j[2]) in reached]
    count["joins"] = len(joins)
    count["crowded"] = crowded
    ends_at = collections.Counter()
    for j in joins:
        ends_at[(j[1], j[0][0] >> 5, j[0][1] >> 5)] += 1
        ends_at[(j[3], j[2][0] >> 5, j[2][1] >> 5)] += 1
    count["fullest"] = max(ends_at.values(), default=0)
    count["fullest_at"] = max(ends_at, key=ends_at.get) if ends_at else None
    count["between"] = dict(collections.Counter((min(j[1], j[3]), max(j[1], j[3])) for j in joins))

    # how much of the walked floor is known now, in yards: on the ground, on a higher level, not at all
    known = collections.Counter()
    for cell, per in over.items():
        rs, mine, on0 = runs[cell], own[cell], is_way0(cell)
        for hs in per:
            for h in hs or ():
                r = run_at(rs, h)
                if r in mine and on0:
                    known[0] += 1
                else:
                    lv = level_of.get((cell, r))
                    known[lv if lv and cell in levels.get(lv, ((),))[0] else None] += 1
    count["yards"] = dict(known)
    spans = {0: {cell: at0(cell) for cell in heights}}
    for (cell, r), lv in level_of.items():
        spans.setdefault(lv, {})[cell] = runs[cell][r]
    count["far"] = far(ground, walls, floors, heights, levels, spans, at0)
    say("done")
    return levels, joins, count


def far(ground, walls, floors, heights, levels, spans, land, limit=2 * STEP):
    """Two cells side by side on one level, both a way, one of them a floor's, whose grounds are more than limit
    apart in height: [(yards, level, cell, cell)], the furthest first. The planner steps between any two cells
    side by side, so each of these is a way up a cliff. A cell of land is taken as its open yards (land), a floor's cell as
    all of the floor it holds on that level, from its lowest to its highest (spans: {level: {cell: (low, high)}});
    water is left out (only its bed is known: a floor over water is taken to meet it, as walls.decide does, so a
    step from a floor to water, or cornerwise past water, is not counted). There should be none."""
    found = []

    def at0(cell):
        if cell in walls:
            return None
        got = spans[0].get(cell)
        if got is None and cell in heights:
            got = (heights[cell], heights[cell])
        if got is None and ground.kind(*cell) == W.WALK:
            got = land(cell)
        return got

    def gap(a, b):
        return max(0.0, a[0] - b[1], b[0] - a[1])

    def way(cell):
        return cell in floors or (cell not in walls and _F[ground.kind(*cell)])

    for cell in heights:
        mine = at0(cell)
        if mine is None:
            continue
        for dx, dy in ((1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)):
            other = (cell[0] + dx, cell[1] + dy)
            if other in heights and other < cell:
                continue
            if dx and dy and not (way((cell[0] + dx, cell[1])) and way((cell[0], cell[1] + dy))):
                continue                                    # (round a corner that is shut no step is taken)
            if dx and dy and (at0((cell[0] + dx, cell[1])) is None or at0((cell[0], cell[1] + dy)) is None):
                continue                                    # (nor counted past water: water meets every floor)
            theirs = at0(other)
            if theirs is None or gap(mine, theirs) <= limit:
                continue
            if dx and dy and any(gap(mine, c) <= limit and gap(c, theirs) <= limit
                                 for c in (at0((cell[0] + dx, cell[1])), at0((cell[0], cell[1] + dy)))):
                continue                                    # (a stair's cell at the corner leads from one to the other)
            found.append((gap(mine, theirs), 0, cell, other))
    for n, (fl, hts) in levels.items():
        of = spans.get(n, {})
        for cell in fl:
            mine = of.get(cell, (hts[cell], hts[cell]))
            for dx, dy in ((1, 0), (1, 1), (0, 1), (-1, 1)):
                other = (cell[0] + dx, cell[1] + dy)
                if other not in fl:
                    continue
                if dx and dy and ((cell[0] + dx, cell[1]) not in fl or (cell[0], cell[1] + dy) not in fl):
                    continue
                theirs = of.get(other, (hts[other], hts[other]))
                if gap(mine, theirs) <= limit:
                    continue
                if dx and dy and any(gap(mine, c) <= limit and gap(c, theirs) <= limit for c in (
                        of.get(q, (hts[q], hts[q])) for q in ((cell[0] + dx, cell[1]), (cell[0], cell[1] + dy)))):
                    continue
                found.append((gap(mine, theirs), n, cell, other))
    found.sort(reverse=True)
    return found


def lines(count):
    """What was found, for walls_<id>.txt."""
    yards = count["yards"]
    total = sum(yards.values()) or 1
    higher = sum(v for k, v in yards.items() if k)
    out = ["levels: %d pieces of floor the ground's cells do not hold, in %d places; %d with no level left" % (
        count["pieces"], count["places"], count["dropped"])]
    for n, (kept_cells, ways) in sorted(count["levels"].items()):
        out.append("  level %d: %d cells (%d before the small rooms and those no join leads to were dropped)" % (n, kept_cells, ways))
    out.append("  joins: %d (of %d found; %d taken out of crowded blocks; the most ends left in one block: %d); between "
               "levels: %s" % (count["joins"], count["found"], count["crowded"], count["fullest"], ", ".join(
                   "%d and %d: %d" % (a, b, n) for (a, b), n in sorted(count["between"].items()))))
    out.append("  yards of walked floor: on the ground %d (%.0f%%), on a higher level %d (%.0f%%), not known %d (%.0f%%)" % (
        yards.get(0, 0), 100.0 * yards.get(0, 0) / total, higher, 100.0 * higher / total,
        yards.get(None, 0), 100.0 * yards.get(None, 0) / total))
    steps = count["far"]
    out.append("  cells side by side on one level more than %.0f yards apart in height (there should be none): %d%s" % (
        2 * STEP, len(steps), "".join("; %.0f yards on level %d at cell (%d, %d)" % (d, n, a[0], a[1]) for d, n, a, _b in steps[:6])))
    return out


def save(map_id, levels, joins):
    """world/levels_<id>.bin: for each higher level, by terrain tile, (the cell's place in the tile, its floor's
    height in tenths of a yard); and the joins."""
    out = {}
    for n, (fl, hts) in levels.items():
        tiles = out[n] = {}
        for gx, gy in fl:
            tiles.setdefault((gx >> 7, gy >> 7), []).append(
                ((gy & 127) * 128 + (gx & 127), max(-32000, min(32000, int(round(hts[(gx, gy)] * 10))))))
        for cells in tiles.values():
            cells.sort()
    with open("world/levels_%d.bin" % map_id, "wb") as f:
        f.write(zlib.compress(pickle.dumps({"map": map_id, "levels": out, "joins": sorted(joins)}, protocol=4), 6))


def picture(path, ground, walls, floors, levels, joins, window):
    """The window from above, a level a panel side by side (the ground first); joins as dots."""
    from PIL import Image
    gx0, gx1 = int((32 * TILE - window[3]) / CELL), int((32 * TILE - window[2]) / CELL) + 1
    gy0, gy1 = int((32 * TILE - window[1]) / CELL), int((32 * TILE - window[0]) / CELL) + 1
    px, w, h = 3, gx1 - gx0, gy1 - gy0
    shown = [0] + sorted(levels)
    img = Image.new("RGB", ((w * px + 6) * len(shown) - 6, h * px), (0, 0, 0))
    at = img.load()
    tint = {1: (90, 170, 220), 2: (220, 170, 70), 3: (200, 110, 200)}
    for p, lv in enumerate(shown):
        ox = p * (w * px + 6)
        for gy in range(gy0, gy1):
            for gx in range(gx0, gx1):
                cell = (gx, gy)
                on0 = cell in floors or (cell not in walls and _F[ground.kind(gx, gy)])
                if lv == 0:
                    colour = (150, 160, 120) if cell in floors else (110, 110, 100) if on0 else (40, 34, 30)
                else:
                    colour = tint[lv] if cell in levels[lv][0] else (46, 46, 42) if on0 else (22, 20, 20)
                for a in range(px):
                    for b in range(px):
                        at[ox + (gx - gx0) * px + a, (gy - gy0) * px + b] = colour
        for ca, la, cb, lb, _yards in joins:
            for cell, l in ((ca, la), (cb, lb)):
                if l == lv and gx0 <= cell[0] < gx1 and gy0 <= cell[1] < gy1:
                    for a in range(px):
                        for b in range(px):
                            at[ox + (cell[0] - gx0) * px + a, (cell[1] - gy0) * px + b] = (255, 60, 60)
    img.save(path)
